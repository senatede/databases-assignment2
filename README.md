# Assignment 2

I use a music dataset containing three large tables: **users, tracks and listen_history**, which I populate with data using python and faker

- users: 1 mil rows
- tracks: 1 mil rows
- listen_history: 10 mil rows

```sql
CREATE TABLE users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100),
    age INT,
    country VARCHAR(100)
);

CREATE TABLE tracks (
    id INT AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(100),
    artist VARCHAR(50),
    duration INT
);

CREATE TABLE listen_history (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id INT,
    track_id INT,
    listen_time INT,
    listen_date DATETIME
);
```

## Query task is to:

Find the top 10 countries with the highest **average listening time per active user** in the last 90 days, along with the number of **unique artists** listened to per country.

## Unoptimized query:

```sql
USE MUSICDATASET;

DROP INDEX idx_listen_history_user_date ON listen_history;
DROP INDEX idx_listen_history_track ON listen_history;

EXPLAIN ANALYZE SELECT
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
```

### Problems:

**Multiple nested subqueries(e**ach subquery executes a full table scan per country),

**Repeated aggregations(**SUM, COUNT(DISTINCT) recalculated many times), 

**No indexes used, Joins re-executed in every subquery**

### Explain:

```sql
1,PRIMARY,<derived3>,,ALL,,,,,993800,33.33,Using where; Using filesort
3,DERIVED,u,,ALL,,,,,993800,100,Using temporary
5,DEPENDENT SUBQUERY,l,,ALL,idx_listen_history_date,,,,9735671,17.71,Using where
5,DEPENDENT SUBQUERY,uu2,,eq_ref,PRIMARY,PRIMARY,4,musicdataset.l.user_id,1,10,Using where
4,DEPENDENT SUBQUERY,ll,,ALL,idx_listen_history_date,,,,9735671,17.71,Using where
4,DEPENDENT SUBQUERY,uu,,eq_ref,PRIMARY,PRIMARY,4,musicdataset.ll.user_id,1,10,Using where
2,DEPENDENT SUBQUERY,inner_lh,,ALL,idx_listen_history_date,,,,9735671,17.71,Using where
2,DEPENDENT SUBQUERY,inner_t,,eq_ref,PRIMARY,PRIMARY,4,musicdataset.inner_lh.track_id,1,100,
2,DEPENDENT SUBQUERY,inner_u,,eq_ref,PRIMARY,PRIMARY,4,musicdataset.inner_lh.user_id,1,10,Using where

```

The query performs multiple **dependent subqueries**, each scanning listen_history for every country, causing massive row reads (~9–10M per subquery). Temporary tables and filesorts are used for intermediate aggregation, significantly increasing execution cost. Repeated scanning and aggregation in nested subqueries dominate the runtime, making the query highly inefficient.

---

## **Optimized Query:**

```sql
USE MUSICDATASET;

CREATE INDEX idx_listen_history_user_date ON listen_history (user_id, listen_date);
CREATE INDEX idx_listen_history_track ON listen_history (track_id);
CREATE INDEX idx_users_country ON users (country);
CREATE INDEX idx_tracks_artist ON tracks (artist)

EXPLAIN ANALYZE SELECT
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
```

### Whats better:

**CTE usage; All joins are done once, not per subquery; Index utilization; HAVING filter**

### Explain Analyze:

```sql
-> Limit: 10 row(s)  (actual time=8015..8015 rows=10 loops=1)
    -> Sort: avg_listen_time_per_user DESC  (actual time=8015..8015 rows=10 loops=1)
        -> Filter: (`count(distinct users.id)` > 10)  (actual time=7330..8014 rows=243 loops=1)
            -> Stream results  (actual time=7330..8014 rows=243 loops=1)
                -> Group aggregate: count(distinct users.id), count(distinct users.id), sum(listen_history.listen_time), count(distinct users.id), count(distinct tracks.artist)  (actual time=7330..8013 rows=243 loops=1)
                    -> Sort: u.country  (actual time=7325..7377 rows=820935 loops=1)
                        -> Stream results  (cost=2.69e+6 rows=1.72e+6) (actual time=3.81..6726 rows=820935 loops=1)
                            -> Nested loop inner join  (cost=2.69e+6 rows=1.72e+6) (actual time=3.8..6546 rows=820935 loops=1)
                                -> Nested loop inner join  (cost=1.96e+6 rows=1.72e+6) (actual time=3.68..4426 rows=820935 loops=1)
                                    -> Filter: ((lh.listen_date >= <cache>(('2020-12-31' - interval 90 day))) and (lh.track_id is not null) and (lh.user_id is not null))  (cost=1e+6 rows=1.72e+6) (actual time=3.57..2018 rows=820937 loops=1)
                                        -> Table scan on lh  (cost=1e+6 rows=9.74e+6) (actual time=3.56..1719 rows=10e+6 loops=1)
                                    -> Single-row index lookup on t using PRIMARY (id=lh.track_id)  (cost=0.455 rows=1) (actual time=0.00282..0.00284 rows=1 loops=820937)
                                -> Single-row index lookup on u using PRIMARY (id=lh.user_id)  (cost=0.327 rows=1) (actual time=0.00247..0.00249 rows=1 loops=820935)

```

The query scans listen_history for the last 90 days and joins users and tracks via indexed lookups. Aggregation and filtering reduce rows before sorting by average listen time. LIMIT 10 efficiently returns only the top countries.

## **MySQL optimizer hints**

```sql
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
```

**Positive:** Forces MySQL to use the specified index (idx_listen_history_user_date) when scanning listen_history. This avoids a full table scan on a large table (~10M rows) and speeds up filtering by listen_date and joining by user_id.