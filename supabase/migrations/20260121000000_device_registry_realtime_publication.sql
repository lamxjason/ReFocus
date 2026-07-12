-- Device registry realtime publication
-- DeviceRegistryManager subscribes to devices so paired Mac/iPhone policy proof
-- updates as soon as another signed-in device checks in.

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_publication_tables
        WHERE pubname = 'supabase_realtime'
        AND schemaname = 'public'
        AND tablename = 'devices'
    ) THEN
        ALTER PUBLICATION supabase_realtime ADD TABLE devices;
    END IF;
END $$;
