-- ============================================================================
-- Social RPC hardening (cross-vendor pre-ship review findings, 2026-07-12)
-- ============================================================================
-- 1. Rate-limit the two SECURITY DEFINER lookup RPCs from migration 20260123.
--    Without a limit, an authenticated attacker can brute-force the invite-code
--    space and enumerate usernames at API speed.
-- 2. Serialize the family 5-member cap. The BEFORE INSERT trigger from
--    20260113 counts members without a lock, so two concurrent joins that both
--    see 4 members race the cap to 6.
-- Standalone migration: no client changes required (rate-limit rejections
-- surface through the existing error paths).
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1a. Per-user fixed-window rate limiting for definer RPC lookups.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS rpc_rate_limits (
    user_id UUID NOT NULL,
    bucket TEXT NOT NULL,
    window_start TIMESTAMPTZ NOT NULL DEFAULT now(),
    call_count INTEGER NOT NULL DEFAULT 0,
    PRIMARY KEY (user_id, bucket)
);

ALTER TABLE rpc_rate_limits ENABLE ROW LEVEL SECURITY;
-- No policies on purpose: only SECURITY DEFINER helpers touch this table.

CREATE OR REPLACE FUNCTION public.check_rpc_rate_limit(
    p_bucket TEXT,
    p_max_calls INTEGER,
    p_window INTERVAL
) RETURNS VOID AS $$
DECLARE
    v_user UUID := auth.uid();
    v_count INTEGER;
BEGIN
    IF v_user IS NULL THEN
        RAISE EXCEPTION 'rate limit: authentication required';
    END IF;

    INSERT INTO rpc_rate_limits (user_id, bucket, window_start, call_count)
    VALUES (v_user, p_bucket, now(), 1)
    ON CONFLICT (user_id, bucket) DO UPDATE
    SET call_count = CASE
            WHEN rpc_rate_limits.window_start < now() - p_window THEN 1
            ELSE rpc_rate_limits.call_count + 1
        END,
        window_start = CASE
            WHEN rpc_rate_limits.window_start < now() - p_window THEN now()
            ELSE rpc_rate_limits.window_start
        END
    RETURNING call_count INTO v_count;

    IF v_count > p_max_calls THEN
        RAISE EXCEPTION 'rate limit exceeded for %', p_bucket
            USING ERRCODE = 'P0001';
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- ----------------------------------------------------------------------------
-- 1b. Wrap the two lookups with generous human limits (30 calls / 10 minutes —
--     no legitimate join or friend-add flow comes close; brute force dies).
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.find_family_group_by_code(p_code TEXT)
RETURNS TABLE (id UUID, name TEXT, member_count INTEGER, max_members INTEGER)
AS $$
BEGIN
    PERFORM public.check_rpc_rate_limit('find_family_group_by_code', 30, INTERVAL '10 minutes');

    RETURN QUERY
    SELECT g.id,
           g.name,
           (SELECT COUNT(*)::INTEGER FROM family_members m WHERE m.family_group_id = g.id),
           5 AS max_members
    FROM family_groups g
    WHERE g.invite_code = upper(replace(p_code, '-', ''))
    LIMIT 1;
END;
-- VOLATILE (not STABLE): the rate-limit counter write is disallowed inside
-- non-volatile functions.
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

CREATE OR REPLACE FUNCTION public.find_user_by_username(p_username TEXT)
RETURNS TABLE (user_id UUID, username TEXT)
AS $$
BEGIN
    PERFORM public.check_rpc_rate_limit('find_user_by_username', 30, INTERVAL '10 minutes');

    RETURN QUERY
    SELECT s.user_id, s.username
    FROM user_stats s
    WHERE lower(s.username) = lower(p_username)
    LIMIT 1;
END;
-- VOLATILE for the same reason as above.
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- ----------------------------------------------------------------------------
-- 2. Serialize the family member cap: take a per-group advisory lock before
--    counting so concurrent joins queue instead of racing past 5.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION check_family_member_limit()
RETURNS TRIGGER AS $$
DECLARE
    member_count INTEGER;
BEGIN
    PERFORM pg_advisory_xact_lock(hashtext('family_member_cap:' || NEW.family_group_id::text));

    SELECT COUNT(*) INTO member_count
    FROM family_members
    WHERE family_group_id = NEW.family_group_id;

    IF member_count >= 5 THEN
        RAISE EXCEPTION 'Family group cannot have more than 5 members';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;
