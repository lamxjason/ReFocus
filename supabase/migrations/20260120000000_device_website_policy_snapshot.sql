-- Track a privacy-preserving website policy checkpoint per registered device.
-- This lets the app prove that a recent paired device has seen the same
-- blocklist without storing domain names in the device registry.

ALTER TABLE devices
    ADD COLUMN IF NOT EXISTS website_policy_domain_count INTEGER,
    ADD COLUMN IF NOT EXISTS website_policy_fingerprint TEXT,
    ADD COLUMN IF NOT EXISTS website_policy_updated_at TIMESTAMPTZ;

CREATE INDEX IF NOT EXISTS idx_devices_user_policy_updated_at
    ON devices(user_id, website_policy_updated_at DESC);
