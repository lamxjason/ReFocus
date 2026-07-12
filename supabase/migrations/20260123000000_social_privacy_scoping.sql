-- ============================================================================
-- Social privacy scoping (APP-COUPLED — apply together with client changes)
-- ============================================================================
-- This migration removes three "USING (true)" / owner-privilege exposures. Each
-- one is replaced by a narrow SECURITY DEFINER RPC that the client calls, so the
-- app keeps working ONLY when the paired Swift changes ship with it:
--
--   * FamilyManager.joinFamilyByCode  -> rpc find_family_group_by_code
--   * SocialManager.addFriendByUsername -> rpc find_user_by_username
--
-- STATUS: the paired Swift changes are IN THIS BRANCH (FamilyManager.joinFamilyByCode
-- and SocialManager.sendFriendRequestByUsername now call the RPCs). Apply this
-- migration and ship that client build together — the DB half must land first or
-- simultaneously, since the old client's direct table reads stop working the
-- moment the policies are dropped, while the new client's RPCs fail politely
-- until the functions exist. Live verification (two-user RLS isolation smoke)
-- requires REFOCUS_SUPABASE_SERVICE_ROLE_KEY and is an external blocker.
--
-- Call-site audit (2026-07-12): every remaining direct read is in-scope —
--   family_groups: insert-returning by owner (owner_id policy), owner delete
--   user_stats: own row (sync + username fetch), accepted-friends profile fetch
--   challenge_participants: zero Swift call sites (retired surface)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. family_groups: stop exposing every group row (incl. invite_code).
-- ----------------------------------------------------------------------------
-- Before: "Anyone can view by invite code" USING (true) let any authenticated
-- user enumerate all groups and their invite codes. After: membership/ownership
-- is the only broad read path; joining is done through a definer RPC that
-- returns just the fields the join screen needs for the ONE matching code.
DROP POLICY IF EXISTS "Anyone can view by invite code" ON family_groups;

CREATE OR REPLACE FUNCTION public.find_family_group_by_code(p_code TEXT)
RETURNS TABLE (id UUID, name TEXT, member_count INTEGER, max_members INTEGER)
AS $$
    SELECT g.id,
           g.name,
           (SELECT COUNT(*)::INTEGER FROM family_members m WHERE m.family_group_id = g.id),
           5 AS max_members
    FROM family_groups g
    WHERE g.invite_code = upper(replace(p_code, '-', ''))
    LIMIT 1;
$$ LANGUAGE SQL STABLE SECURITY DEFINER SET search_path = public;

GRANT EXECUTE ON FUNCTION public.find_family_group_by_code(TEXT) TO authenticated;

-- ----------------------------------------------------------------------------
-- 2. user_stats: scope reads to self + confirmed friends + family.
-- ----------------------------------------------------------------------------
-- Before: "Authenticated users can view social stats" USING (true) exposed every
-- user's username, avatar, streak, XP and session counts to all signed-in users.
-- After: a user may read their own row, the rows of accepted friends (either
-- direction), and the rows of people in a family group they belong to. Username
-- search (which must see users you are NOT yet connected to) moves to the narrow
-- RPC below, which returns only user_id + username for an exact match.
DROP POLICY IF EXISTS "Authenticated users can view social stats" ON user_stats;

CREATE POLICY "Users can view connected social stats"
    ON user_stats FOR SELECT
    TO authenticated
    USING (
        auth.uid() = user_id
        OR EXISTS (
            SELECT 1 FROM friends f
            WHERE f.status = 'accepted'
              AND (
                    (f.user_id = auth.uid() AND f.friend_user_id = user_stats.user_id)
                 OR (f.friend_user_id = auth.uid() AND f.user_id = user_stats.user_id)
              )
        )
        OR EXISTS (
            SELECT 1 FROM family_members me
            JOIN family_members them ON them.family_group_id = me.family_group_id
            WHERE me.user_id = auth.uid()
              AND them.user_id = user_stats.user_id
        )
    );

CREATE OR REPLACE FUNCTION public.find_user_by_username(p_username TEXT)
RETURNS TABLE (user_id UUID, username TEXT)
AS $$
    SELECT s.user_id, s.username
    FROM user_stats s
    WHERE lower(s.username) = lower(p_username)
    LIMIT 1;
$$ LANGUAGE SQL STABLE SECURITY DEFINER SET search_path = public;

GRANT EXECUTE ON FUNCTION public.find_user_by_username(TEXT) TO authenticated;

-- ----------------------------------------------------------------------------
-- 3. challenge_participants: remove the USING (true) read.
-- ----------------------------------------------------------------------------
-- Competitive challenges are a retired surface; the blanket read policy is
-- dropped. If challenge features return, add a membership-scoped policy then.
DROP POLICY IF EXISTS "Participants can view" ON challenge_participants;
