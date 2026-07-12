-- ============================================================================
-- Security hardening, part 1 (self-contained, safe to apply anytime)
-- ============================================================================
-- These two fixes need no coordinated app change and preserve every current
-- caller. The app-coupled scoping (family_groups invite-code exposure, bulk
-- user_stats reads, check-streaks auth) ships in the paired migration
-- 20260123000000_social_privacy_scoping.sql, which must land together with its
-- client changes.
--
-- Live application + two-user RLS smoke require REFOCUS_SUPABASE_SERVICE_ROLE_KEY
-- (see supabase/README.md); that verification is an external blocker.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. use_streak_freeze: restrict cross-user invocation.
-- ----------------------------------------------------------------------------
-- Before: SECURITY DEFINER + GRANT to authenticated with no caller check, so any
-- signed-in user could burn ANOTHER user's freezes (or fraudulently extend their
-- own streak) by passing an arbitrary p_user_id.
--
-- After: a caller that presents a JWT (auth.uid() IS NOT NULL) may only act on
-- its own row. The nightly check-streaks Edge Function calls this via the
-- service role, where auth.uid() IS NULL, so that path is unaffected.
CREATE OR REPLACE FUNCTION use_streak_freeze(p_user_id UUID)
RETURNS BOOLEAN AS $$
DECLARE
    v_freezes_available INTEGER;
    v_already_used_today BOOLEAN;
BEGIN
    -- Authenticated callers may only spend their own freezes. Service-role
    -- callers (auth.uid() IS NULL) retain full access for the cron job.
    IF auth.uid() IS NOT NULL AND auth.uid() IS DISTINCT FROM p_user_id THEN
        RAISE EXCEPTION 'use_streak_freeze: callers may only act on their own account';
    END IF;

    SELECT streak_freezes_available, streak_freeze_used_today
    INTO v_freezes_available, v_already_used_today
    FROM user_stats
    WHERE user_id = p_user_id;

    IF v_freezes_available > 0 AND NOT v_already_used_today THEN
        UPDATE user_stats
        SET streak_freezes_available = streak_freezes_available - 1,
            streak_freeze_used_today = true,
            streak_freeze_last_used = CURRENT_DATE,
            last_session_date = CURRENT_DATE  -- Extend streak
        WHERE user_id = p_user_id;
        RETURN true;
    END IF;

    RETURN false;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

GRANT EXECUTE ON FUNCTION use_streak_freeze(UUID) TO authenticated;

-- ----------------------------------------------------------------------------
-- 2. Drop the RLS-bypassing weekly_leaderboard view.
-- ----------------------------------------------------------------------------
-- The view ran with owner privileges (no security_invoker), exposing every
-- user's stats to anyone with SELECT on the view. Competitive leaderboards are
-- a retired product surface (see PRODUCT_PRINCIPLES.md "Accountability Stance"),
-- and no client code references it, so it is removed rather than patched.
DROP VIEW IF EXISTS weekly_leaderboard;
