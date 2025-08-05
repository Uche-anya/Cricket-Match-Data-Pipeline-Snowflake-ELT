-- Set the environment
USE ROLE sysadmin;
USE WAREHOUSE cricket_wh;
USE SCHEMA cricket_db.clean;

-- 1. Explore meta
SELECT 
    meta['data_version']::text AS data_version,
    meta['created']::date AS created,
    meta['revision']::number AS revision
FROM cricket_db.raw.match_raw_tbl;

-- 2. Explore match info
SELECT 
    info:match_type_number::int AS match_type_number,
    info:match_type::text AS match_type,
    info:season::text AS season,
    info:team_type::text AS team_type,
    info:overs::text AS overs,
    info:city::text AS city,
    info:venue::text AS venue
FROM cricket_db.raw.match_raw_tbl;

-- 3. Create match_detail_cleaned table
CREATE OR REPLACE TRANSIENT TABLE cricket_db.clean.match_detail_cleaned AS
SELECT
    info:match_type_number::int AS match_type_number,
    info:event.name::text AS event_name,
    CASE
        WHEN info:event.match_number::text IS NOT NULL THEN info:event.match_number::text
        WHEN info:event.stage::text IS NOT NULL THEN info:event.stage::text
        ELSE 'NA'
    END AS match_stage,
    info:dates[0]::date AS event_date,
    DATE_PART('year', info:dates[0]::date) AS event_year,
    DATE_PART('month', info:dates[0]::date) AS event_month,
    DATE_PART('day', info:dates[0]::date) AS event_day,
    info:match_type::text AS match_type,
    info:season::text AS season,
    info:team_type::text AS team_type,
    info:overs::text AS overs,
    info:city::text AS city,
    info:venue::text AS venue,
    info:gender::text AS gender,
    info:teams[0]::text AS first_team,
    info:teams[1]::text AS second_team,
    CASE 
        WHEN info:outcome.winner IS NOT NULL THEN 'Result Declared'
        WHEN info:outcome.result = 'tie' THEN 'Tie'
        WHEN info:outcome.result = 'no result' THEN 'No Result'
        ELSE info:outcome.result
    END AS match_result,
    CASE 
        WHEN info:outcome.winner IS NOT NULL THEN info:outcome.winner
        ELSE 'NA'
    END AS winner,
    info:toss.winner::text AS toss_winner,
    INITCAP(info:toss.decision::text) AS toss_decision,
    stage_file_name,
    stage_file_row_number,
    stage_file_hashkey,
    stage_modified_ts
FROM cricket_db.raw.match_raw_tbl;

-- 4. Create player_clean_tbl
CREATE OR REPLACE TABLE cricket_db.clean.player_clean_tbl AS
SELECT 
    rcm.info:match_type_number::int AS match_type_number,
    p.path::text AS country,
    team.value::text AS player_name,
    stage_file_name,
    stage_file_row_number,
    stage_file_hashkey,
    stage_modified_ts
FROM cricket_db.raw.match_raw_tbl rcm,
LATERAL FLATTEN(input => rcm.info:players) p,
LATERAL FLATTEN(input => p.value) team;

-- 5. Clean up country column
UPDATE cricket_db.clean.player_clean_tbl
SET country = REGEXP_REPLACE(country, '[\\[\\]''"]', '')
WHERE country LIKE '%[%' OR country LIKE '%]%' OR country LIKE '%''%' OR country LIKE '%"%';

-- 6. Add constraints
ALTER TABLE cricket_db.clean.player_clean_tbl
MODIFY COLUMN match_type_number SET NOT NULL;

ALTER TABLE cricket_db.clean.player_clean_tbl
MODIFY COLUMN country SET NOT NULL;

ALTER TABLE cricket_db.clean.match_detail_cleaned
ADD CONSTRAINT pk_match_type_number PRIMARY KEY (match_type_number);

ALTER TABLE cricket_db.clean.player_clean_tbl
ADD CONSTRAINT fk_match_id
FOREIGN KEY (match_type_number)
REFERENCES cricket_db.clean.match_detail_cleaned(match_type_number);

-- 7. Check DDL
SELECT GET_DDL('table', 'cricket_db.clean.player_clean_tbl');

-- 8. Explore nested innings
SELECT 
    m.info:match_type_number::int AS match_type_number,
    m.innings
FROM cricket_db.raw.match_raw_tbl m
WHERE m.info:match_type_number::int = 4667;

-- 9. Create delivery_clean_tbl
CREATE OR REPLACE TABLE cricket_db.clean.delivery_clean_tbl AS
SELECT 
    m.info:match_type_number::int AS match_type_number,
    i.value:team::text AS country,
    o.value:over::int + 1 AS over,
    d.value:bowler::text AS bowler,
    d.value:batter::text AS batter,
    d.value:non_striker::text AS non_striker,
    d.value:runs.batter::text AS runs,
    d.value:runs.extras::text AS extras,
    d.value:runs.total::text AS total,
    e.key::text AS extra_type,
    e.value::number AS extra_runs,
    w.value:player_out::text AS player_out,
    w.value:kind::text AS player_out_kind,
    w.value:fielders::variant AS player_out_fielders,
    m.stage_file_name,
    m.stage_file_row_number,
    m.stage_file_hashkey,
    m.stage_modified_ts
FROM cricket_db.raw.match_raw_tbl m,
LATERAL FLATTEN(input => m.innings) i,
LATERAL FLATTEN(input => i.value:overs) o,
LATERAL FLATTEN(input => o.value:deliveries) d,
LATERAL FLATTEN(input => d.value:extras, OUTER => TRUE) e,
LATERAL FLATTEN(input => d.value:wickets, OUTER => TRUE) w;

-- 10. Add constraints to delivery table
ALTER TABLE cricket_db.clean.delivery_clean_tbl
MODIFY COLUMN match_type_number SET NOT NULL;

ALTER TABLE cricket_db.clean.delivery_clean_tbl
MODIFY COLUMN over SET NOT NULL;

ALTER TABLE cricket_db.clean.delivery_clean_tbl
MODIFY COLUMN bowler SET NOT NULL;

ALTER TABLE cricket_db.clean.delivery_clean_tbl
MODIFY COLUMN batter SET NOT NULL;

ALTER TABLE cricket_db.clean.delivery_clean_tbl
MODIFY COLUMN non_striker SET NOT NULL;

ALTER TABLE cricket_db.clean.delivery_clean_tbl
ADD CONSTRAINT fk_delivery_match_id
FOREIGN KEY (match_type_number)
REFERENCES cricket_db.clean.match_detail_cleaned(match_type_number);

-- 11. Final check
SELECT * FROM cricket_db.clean.delivery_clean_tbl;
