USE MUSICDATASET;

DROP INDEX idx_listen_history_user_date ON listen_history;
DROP INDEX idx_listen_history_track ON listen_history;
DROP INDEX idx_users_country ON users;
DROP INDEX idx_tracks_artist ON tracks;

EXPLAIN SELECT
    outer_q.country,
    outer_q.active_users,
    outer_q.avg_listen_time_per_user,
    (
        SELECT COUNT(DISTINCT inner_t.artist)
        FROM listen_history inner_lh
        JOIN tracks inner_t ON inner_lh.track_id = inner_t.id
        JOIN users inner_u ON inner_lh.user_id = inner_u.id
        WHERE inner_u.country = outer_q.country
          AND inner_lh.listen_date >= '2020-12-31' - INTERVAL 90 DAY
    ) AS unique_artists
FROM (
    SELECT
        u.country,
        (
            SELECT COUNT(DISTINCT uu.id)
            FROM users uu
            JOIN listen_history ll ON uu.id = ll.user_id
            WHERE uu.country = u.country
              AND ll.listen_date >= '2020-12-31' - INTERVAL 90 DAY
        ) AS active_users,
        (
            SELECT SUM(l.listen_time) / COUNT(DISTINCT uu2.id)
            FROM listen_history l
            JOIN users uu2 ON l.user_id = uu2.id
            WHERE uu2.country = u.country
              AND l.listen_date >= '2020-12-31' - INTERVAL 90 DAY
        ) AS avg_listen_time_per_user
    FROM users u
    GROUP BY u.country
) AS outer_q
WHERE outer_q.active_users > 10
ORDER BY outer_q.avg_listen_time_per_user DESC
LIMIT 10;