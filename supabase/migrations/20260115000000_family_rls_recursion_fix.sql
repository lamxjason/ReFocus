-- Family RLS recursion fix
-- The original family_members SELECT policy queried family_members again, which
-- causes Postgres to recurse while evaluating RLS. Use SECURITY DEFINER helper
-- functions for membership/ownership checks so policies do not self-query under
-- the caller's RLS context.

CREATE OR REPLACE FUNCTION public.is_family_member(
    p_family_group_id UUID,
    p_user_id UUID
) RETURNS BOOLEAN AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.family_members
        WHERE family_group_id = p_family_group_id
        AND user_id = p_user_id
    );
$$ LANGUAGE SQL STABLE SECURITY DEFINER SET search_path = public;

CREATE OR REPLACE FUNCTION public.is_family_owner(
    p_family_group_id UUID,
    p_user_id UUID
) RETURNS BOOLEAN AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.family_groups
        WHERE id = p_family_group_id
        AND owner_id = p_user_id
    );
$$ LANGUAGE SQL STABLE SECURITY DEFINER SET search_path = public;

DROP POLICY IF EXISTS "Members can view their family group" ON family_groups;
CREATE POLICY "Members can view their family group" ON family_groups
    FOR SELECT USING (
        owner_id = auth.uid()
        OR public.is_family_member(id, auth.uid())
    );

DROP POLICY IF EXISTS "Members can view family members" ON family_members;
CREATE POLICY "Members can view family members" ON family_members
    FOR SELECT USING (
        user_id = auth.uid()
        OR public.is_family_member(family_group_id, auth.uid())
    );

DROP POLICY IF EXISTS "Users can leave or be removed" ON family_members;
CREATE POLICY "Users can leave or be removed" ON family_members
    FOR DELETE USING (
        user_id = auth.uid()
        OR public.is_family_owner(family_group_id, auth.uid())
    );

DROP POLICY IF EXISTS "Family members can view locks" ON accountability_locks;
CREATE POLICY "Family members can view locks" ON accountability_locks
    FOR SELECT USING (
        public.is_family_member(family_group_id, auth.uid())
    );

DROP POLICY IF EXISTS "Family members can create locks" ON accountability_locks;
CREATE POLICY "Family members can create locks" ON accountability_locks
    FOR INSERT WITH CHECK (
        requester_id = auth.uid()
        AND public.is_family_member(family_group_id, auth.uid())
    );

DROP POLICY IF EXISTS "Members can view activities" ON family_activities;
CREATE POLICY "Members can view activities" ON family_activities
    FOR SELECT USING (
        public.is_family_member(family_group_id, auth.uid())
    );

DROP POLICY IF EXISTS "Members can post activities" ON family_activities;
CREATE POLICY "Members can post activities" ON family_activities
    FOR INSERT WITH CHECK (
        user_id = auth.uid()
        AND public.is_family_member(family_group_id, auth.uid())
    );
