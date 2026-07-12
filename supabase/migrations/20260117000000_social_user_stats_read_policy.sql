-- Social profile and leaderboard reads
-- The app reads user_stats for leaderboards, friend profile cards, and username
-- lookup. Writes remain restricted to each user's own stats row.

CREATE POLICY "Authenticated users can view social stats"
    ON user_stats FOR SELECT
    TO authenticated
    USING (true);
