-- Active timer policy snapshot
-- Lets a timer started on one device carry the active website policy to another
-- device while app/category selections remain device-local Screen Time tokens.

ALTER TABLE public.timer_states
    ADD COLUMN IF NOT EXISTS mode_id UUID,
    ADD COLUMN IF NOT EXISTS mode_name TEXT,
    ADD COLUMN IF NOT EXISTS mode_icon TEXT,
    ADD COLUMN IF NOT EXISTS active_website_domains TEXT[] NOT NULL DEFAULT '{}';
