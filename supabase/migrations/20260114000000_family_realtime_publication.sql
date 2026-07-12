-- Family realtime publication hardening
-- FamilyManager subscribes to these tables for live lock/member/activity updates.

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_publication_tables
        WHERE pubname = 'supabase_realtime'
        AND schemaname = 'public'
        AND tablename = 'family_members'
    ) THEN
        ALTER PUBLICATION supabase_realtime ADD TABLE family_members;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_publication_tables
        WHERE pubname = 'supabase_realtime'
        AND schemaname = 'public'
        AND tablename = 'accountability_locks'
    ) THEN
        ALTER PUBLICATION supabase_realtime ADD TABLE accountability_locks;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_publication_tables
        WHERE pubname = 'supabase_realtime'
        AND schemaname = 'public'
        AND tablename = 'family_activities'
    ) THEN
        ALTER PUBLICATION supabase_realtime ADD TABLE family_activities;
    END IF;
END $$;
