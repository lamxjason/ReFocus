-- ReFocus focus session metadata and hard mode rewards
-- Aligns the hosted focus_sessions schema with the app's FocusSession payload
-- and makes strict/hard-mode XP and achievement math real on the server.

ALTER TABLE focus_sessions
    ADD COLUMN IF NOT EXISTS device_id TEXT,
    ADD COLUMN IF NOT EXISTS blocked_website_count INTEGER NOT NULL DEFAULT 0 CHECK (blocked_website_count >= 0),
    ADD COLUMN IF NOT EXISTS blocked_app_count INTEGER NOT NULL DEFAULT 0 CHECK (blocked_app_count >= 0),
    ADD COLUMN IF NOT EXISTS blocked_websites TEXT[] NOT NULL DEFAULT '{}',
    ADD COLUMN IF NOT EXISTS mode_name TEXT,
    ADD COLUMN IF NOT EXISTS is_hard_mode BOOLEAN NOT NULL DEFAULT false;

CREATE INDEX IF NOT EXISTS idx_focus_sessions_user_device
    ON focus_sessions(user_id, device_id);

CREATE INDEX IF NOT EXISTS idx_focus_sessions_user_hard_mode
    ON focus_sessions(user_id, is_hard_mode)
    WHERE is_hard_mode = true;

CREATE OR REPLACE FUNCTION check_and_award_achievements(
    p_user_id UUID,
    p_total_sessions INTEGER,
    p_completed_sessions INTEGER,
    p_total_focus_seconds BIGINT,
    p_current_streak INTEGER,
    p_completed_hard_mode_sessions INTEGER DEFAULT 0
) RETURNS void AS $$
DECLARE
    v_total_hours NUMERIC;
BEGIN
    v_total_hours := p_total_focus_seconds / 3600.0;

    -- First Session Achievement
    IF p_total_sessions = 1 THEN
        INSERT INTO achievements_earned (user_id, achievement_type, achievement_name, achievement_description, xp_reward)
        VALUES (p_user_id, 'first_session', 'First Session', 'Completed your first focus session', 100)
        ON CONFLICT (user_id, achievement_type) DO NOTHING;
    END IF;

    -- Session Count Achievements
    IF p_completed_sessions >= 10 THEN
        INSERT INTO achievements_earned (user_id, achievement_type, achievement_name, achievement_description, xp_reward)
        VALUES (p_user_id, 'sessions_10', '10 Sessions', 'Completed 10 focus sessions', 300)
        ON CONFLICT (user_id, achievement_type) DO NOTHING;
    END IF;

    IF p_completed_sessions >= 50 THEN
        INSERT INTO achievements_earned (user_id, achievement_type, achievement_name, achievement_description, xp_reward)
        VALUES (p_user_id, 'sessions_50', '50 Sessions', 'Completed 50 focus sessions', 1000)
        ON CONFLICT (user_id, achievement_type) DO NOTHING;
    END IF;

    IF p_completed_sessions >= 100 THEN
        INSERT INTO achievements_earned (user_id, achievement_type, achievement_name, achievement_description, xp_reward)
        VALUES (p_user_id, 'sessions_100', 'Century', 'Completed 100 focus sessions', 3000)
        ON CONFLICT (user_id, achievement_type) DO NOTHING;
    END IF;

    -- Streak Achievements
    IF p_current_streak >= 3 THEN
        INSERT INTO achievements_earned (user_id, achievement_type, achievement_name, achievement_description, xp_reward)
        VALUES (p_user_id, 'streak_3', '3 Day Streak', 'Focused for 3 consecutive days', 200)
        ON CONFLICT (user_id, achievement_type) DO NOTHING;
    END IF;

    IF p_current_streak >= 7 THEN
        INSERT INTO achievements_earned (user_id, achievement_type, achievement_name, achievement_description, xp_reward)
        VALUES (p_user_id, 'streak_7', 'Week Warrior', 'Focused for 7 consecutive days', 500)
        ON CONFLICT (user_id, achievement_type) DO NOTHING;
    END IF;

    IF p_current_streak >= 14 THEN
        INSERT INTO achievements_earned (user_id, achievement_type, achievement_name, achievement_description, xp_reward)
        VALUES (p_user_id, 'streak_14', 'Fortnight Focus', 'Focused for 14 consecutive days', 1000)
        ON CONFLICT (user_id, achievement_type) DO NOTHING;
    END IF;

    IF p_current_streak >= 30 THEN
        INSERT INTO achievements_earned (user_id, achievement_type, achievement_name, achievement_description, xp_reward)
        VALUES (p_user_id, 'streak_30', 'Monthly Master', 'Focused for 30 consecutive days', 2000)
        ON CONFLICT (user_id, achievement_type) DO NOTHING;
    END IF;

    IF p_current_streak >= 100 THEN
        INSERT INTO achievements_earned (user_id, achievement_type, achievement_name, achievement_description, xp_reward)
        VALUES (p_user_id, 'streak_100', 'Centurion', 'Focused for 100 consecutive days', 10000)
        ON CONFLICT (user_id, achievement_type) DO NOTHING;
    END IF;

    -- Time Achievements
    IF v_total_hours >= 1 THEN
        INSERT INTO achievements_earned (user_id, achievement_type, achievement_name, achievement_description, xp_reward)
        VALUES (p_user_id, 'hours_1', 'First Hour', 'Accumulated 1 hour of focus time', 100)
        ON CONFLICT (user_id, achievement_type) DO NOTHING;
    END IF;

    IF v_total_hours >= 10 THEN
        INSERT INTO achievements_earned (user_id, achievement_type, achievement_name, achievement_description, xp_reward)
        VALUES (p_user_id, 'hours_10', '10 Hours', 'Accumulated 10 hours of focus time', 500)
        ON CONFLICT (user_id, achievement_type) DO NOTHING;
    END IF;

    IF v_total_hours >= 50 THEN
        INSERT INTO achievements_earned (user_id, achievement_type, achievement_name, achievement_description, xp_reward)
        VALUES (p_user_id, 'hours_50', '50 Hours', 'Accumulated 50 hours of focus time', 1500)
        ON CONFLICT (user_id, achievement_type) DO NOTHING;
    END IF;

    IF v_total_hours >= 100 THEN
        INSERT INTO achievements_earned (user_id, achievement_type, achievement_name, achievement_description, xp_reward)
        VALUES (p_user_id, 'hours_100', 'Time Master', 'Accumulated 100 hours of focus time', 3000)
        ON CONFLICT (user_id, achievement_type) DO NOTHING;
    END IF;

    -- Strict/hard-mode achievement. The app already exposes this milestone locally;
    -- server stats must honor the same paid commitment path.
    IF p_completed_hard_mode_sessions >= 10 THEN
        INSERT INTO achievements_earned (user_id, achievement_type, achievement_name, achievement_description, xp_reward)
        VALUES (p_user_id, 'hard_mode_hero', 'Hard Mode Hero', 'Completed 10 hard mode focus sessions', 1000)
        ON CONFLICT (user_id, achievement_type) DO NOTHING;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE OR REPLACE FUNCTION update_user_stats_after_session()
RETURNS TRIGGER AS $$
DECLARE
    v_session_xp INTEGER;
    v_new_streak INTEGER;
    v_last_date DATE;
    v_current_streak INTEGER;
    v_is_hard_mode BOOLEAN := COALESCE(NEW.is_hard_mode, false);
    v_total_sessions INTEGER;
    v_completed_sessions INTEGER;
    v_total_focus_seconds BIGINT;
    v_completed_hard_mode_sessions INTEGER;
BEGIN
    -- Get current stats
    SELECT current_streak, last_session_date, total_sessions, completed_sessions, total_focus_seconds
    INTO v_current_streak, v_last_date, v_total_sessions, v_completed_sessions, v_total_focus_seconds
    FROM user_stats WHERE user_id = NEW.user_id;

    -- Handle case where user_stats doesn't exist yet
    IF NOT FOUND THEN
        INSERT INTO user_stats (user_id, total_xp, current_level, current_streak, longest_streak, last_session_date, total_focus_seconds, total_sessions, completed_sessions)
        VALUES (NEW.user_id, 0, 1, 0, 0, NULL, 0, 0, 0)
        ON CONFLICT (user_id) DO NOTHING;

        v_current_streak := 0;
        v_last_date := NULL;
        v_total_sessions := 0;
        v_completed_sessions := 0;
        v_total_focus_seconds := 0;
    END IF;

    -- Calculate streak
    IF v_last_date IS NULL OR v_last_date < CURRENT_DATE - INTERVAL '1 day' THEN
        v_new_streak := 1;
    ELSIF v_last_date = CURRENT_DATE - INTERVAL '1 day' THEN
        v_new_streak := v_current_streak + 1;
    ELSIF v_last_date = CURRENT_DATE THEN
        v_new_streak := v_current_streak;
    ELSE
        v_new_streak := 1;
    END IF;

    -- Calculate XP with multipliers, including strict/hard mode.
    v_session_xp := calculate_session_xp(
        COALESCE(NEW.actual_duration_seconds, 0),
        NEW.was_completed,
        v_new_streak,
        v_is_hard_mode
    );

    -- Update new totals for achievement checking
    v_total_sessions := v_total_sessions + 1;
    IF NEW.was_completed THEN
        v_completed_sessions := v_completed_sessions + 1;
    END IF;
    v_total_focus_seconds := v_total_focus_seconds + COALESCE(NEW.actual_duration_seconds, 0);

    SELECT COUNT(*)
    INTO v_completed_hard_mode_sessions
    FROM focus_sessions
    WHERE user_id = NEW.user_id
      AND was_completed = true
      AND is_hard_mode = true;

    -- Update stats
    UPDATE user_stats SET
        total_xp = total_xp + v_session_xp,
        current_level = 1 + (total_xp + v_session_xp) / 1000,
        current_streak = v_new_streak,
        longest_streak = GREATEST(longest_streak, v_new_streak),
        last_session_date = CURRENT_DATE,
        total_focus_seconds = v_total_focus_seconds,
        total_sessions = v_total_sessions,
        completed_sessions = v_completed_sessions,
        updated_at = NOW()
    WHERE user_id = NEW.user_id;

    -- Check and award achievements
    PERFORM check_and_award_achievements(
        NEW.user_id,
        v_total_sessions,
        v_completed_sessions,
        v_total_focus_seconds,
        v_new_streak,
        v_completed_hard_mode_sessions
    );

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
