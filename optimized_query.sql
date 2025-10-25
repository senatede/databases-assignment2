USE MUSICDATASET;

CREATE INDEX idx_listen_history_user_date ON listen_history (user_id, listen_date);
CREATE INDEX idx_listen_history_track ON listen_history (track_id);
CREATE INDEX idx_users_country ON users (country);
CREATE INDEX idx_tracks_artist ON tracks (artist);

SELECT /*+ USE_INDEX(lh idx_listen_history_user_date) SUBQUERY(MATERIALIZATION) */
    u.country,
    COUNT(DISTINCT u.id) AS active_users,
    SUM(lh.listen_time) / COUNT(DISTINCT u.id) AS avg_listen_time_per_user,
    COUNT(DISTINCT t.artist) AS unique_artists
FROM
    listen_history lh
    JOIN users u ON lh.user_id = u.id
    JOIN tracks t ON lh.track_id = t.id
WHERE
    lh.listen_date >= '2020-12-31' - INTERVAL 90 DAY
GROUP BY
    u.country
HAVING
    COUNT(DISTINCT u.id) > 10
ORDER BY
    avg_listen_time_per_user DESC
LIMIT 10;