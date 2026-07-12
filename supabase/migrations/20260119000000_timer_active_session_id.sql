-- Track the per-session focus history id separately from the one-row-per-user timer state id.

ALTER TABLE public.timer_states
    ADD COLUMN IF NOT EXISTS active_session_id UUID;
