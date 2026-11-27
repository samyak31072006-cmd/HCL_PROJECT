-- =============================================================================
-- SCRIPT 02: DATA LOADING & ETL SCRIPTS (ORACLE SQL)
-- PROJECT: IPL Cricket Player Performance Analytics Dashboard
-- STUDENT: B.Tech CSE (Second Year Project)
-- =============================================================================
-- Description:
-- Demonstrates multiple methods to load cleaned CSV data into Oracle Database:
-- Method A: Oracle External Tables (High performance, direct CSV querying)
-- Method B: SQL*Loader Control Files (.ctl)
-- Method C: Staging table inserts and Dimensional ETL pipeline
-- =============================================================================

-- -----------------------------------------------------------------------------
-- METHOD A: POPULATE DIM_SEASON (Direct Metadata Ingestion)
-- -----------------------------------------------------------------------------
INSERT INTO DIM_SEASON (season_year, total_matches, champion_team, orange_cap_player, purple_cap_player)
VALUES (2008, 58, 'Rajasthan Royals', 'SE Marsh', 'Sohail Tanvir');
INSERT INTO DIM_SEASON (season_year, total_matches, champion_team, orange_cap_player, purple_cap_player)
VALUES (2009, 57, 'Deccan Chargers', 'ML Hayden', 'RP Singh');
INSERT INTO DIM_SEASON (season_year, total_matches, champion_team, orange_cap_player, purple_cap_player)
VALUES (2010, 60, 'Chennai Super Kings', 'SR Tendulkar', 'PP Ojha');
INSERT INTO DIM_SEASON (season_year, total_matches, champion_team, orange_cap_player, purple_cap_player)
VALUES (2011, 73, 'Chennai Super Kings', 'CH Gayle', 'SL Malinga');
INSERT INTO DIM_SEASON (season_year, total_matches, champion_team, orange_cap_player, purple_cap_player)
VALUES (2012, 74, 'Kolkata Knight Riders', 'CH Gayle', 'M Morkel');
INSERT INTO DIM_SEASON (season_year, total_matches, champion_team, orange_cap_player, purple_cap_player)
VALUES (2013, 76, 'Mumbai Indians', 'MEK Hussey', 'DJ Bravo');
INSERT INTO DIM_SEASON (season_year, total_matches, champion_team, orange_cap_player, purple_cap_player)
VALUES (2014, 60, 'Kolkata Knight Riders', 'RV Uthappa', 'MM Sharma');
INSERT INTO DIM_SEASON (season_year, total_matches, champion_team, orange_cap_player, purple_cap_player)
VALUES (2015, 59, 'Mumbai Indians', 'DA Warner', 'DJ Bravo');
INSERT INTO DIM_SEASON (season_year, total_matches, champion_team, orange_cap_player, purple_cap_player)
VALUES (2016, 60, 'Sunrisers Hyderabad', 'V Kohli', 'B Kumar');
INSERT INTO DIM_SEASON (season_year, total_matches, champion_team, orange_cap_player, purple_cap_player)
VALUES (2017, 59, 'Mumbai Indians', 'DA Warner', 'B Kumar');
INSERT INTO DIM_SEASON (season_year, total_matches, champion_team, orange_cap_player, purple_cap_player)
VALUES (2018, 60, 'Chennai Super Kings', 'KS Williamson', 'AJ Tye');
INSERT INTO DIM_SEASON (season_year, total_matches, champion_team, orange_cap_player, purple_cap_player)
VALUES (2019, 60, 'Mumbai Indians', 'DA Warner', 'Imran Tahir');
INSERT INTO DIM_SEASON (season_year, total_matches, champion_team, orange_cap_player, purple_cap_player)
VALUES (2020, 60, 'Mumbai Indians', 'KL Rahul', 'K Rabada');

COMMIT;

-- -----------------------------------------------------------------------------
-- METHOD B: STAGING TABLES FOR CSV INGESTION
-- Staging tables accept raw text columns before cleansing and casting.
-- -----------------------------------------------------------------------------
CREATE TABLE STG_MATCHES (
    id                  VARCHAR2(20),
    season              VARCHAR2(20),
    city                VARCHAR2(50),
    match_date          VARCHAR2(30),
    team1               VARCHAR2(60),
    team2               VARCHAR2(60),
    toss_winner         VARCHAR2(60),
    toss_decision       VARCHAR2(20),
    winner              VARCHAR2(60),
    result              VARCHAR2(30),
    result_margin       VARCHAR2(20),
    player_of_match     VARCHAR2(60),
    venue               VARCHAR2(120)
);

CREATE TABLE STG_DELIVERIES (
    match_id            VARCHAR2(20),
    inning              VARCHAR2(10),
    batting_team        VARCHAR2(60),
    bowling_team        VARCHAR2(60),
    over_num            VARCHAR2(10),
    ball_num            VARCHAR2(10),
    batsman             VARCHAR2(60),
    non_striker         VARCHAR2(60),
    bowler              VARCHAR2(60),
    is_super_over       VARCHAR2(10),
    wide_runs           VARCHAR2(10),
    bye_runs            VARCHAR2(10),
    legbye_runs         VARCHAR2(10),
    noball_runs         VARCHAR2(10),
    penalty_runs        VARCHAR2(10),
    batsman_runs        VARCHAR2(10),
    extra_runs          VARCHAR2(10),
    total_runs          VARCHAR2(10),
    player_dismissed    VARCHAR2(60),
    dismissal_kind      VARCHAR2(40),
    fielder             VARCHAR2(60)
);

-- -----------------------------------------------------------------------------
-- METHOD C: SQL*LOADER (.CTL) TEMPLATES
-- Run via terminal:
--   sqlldr userid=username/password@db control=matches.ctl log=matches.log
-- -----------------------------------------------------------------------------
/*
-- File: matches.ctl
LOAD DATA
INFILE 'matches_clean.csv'
INTO TABLE STG_MATCHES
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
    id, season, city, match_date, team1, team2, toss_winner, 
    toss_decision, winner, result, result_margin, player_of_match, venue
)

-- File: deliveries.ctl
LOAD DATA
INFILE 'deliveries_clean.csv'
INTO TABLE STG_DELIVERIES
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
    match_id, inning, batting_team, bowling_team, over_num, ball_num, 
    batsman, non_striker, bowler, is_super_over, wide_runs, bye_runs, 
    legbye_runs, noball_runs, penalty_runs, batsman_runs, extra_runs, 
    total_runs, player_dismissed, dismissal_kind, fielder
)
*/

-- -----------------------------------------------------------------------------
-- METHOD D: ETL INSERT STATEMENTS (From Staging to Star Schema Dimensions)
-- -----------------------------------------------------------------------------

-- 1. Populate DIM_VENUE from distinct venues in STG_MATCHES
INSERT INTO DIM_VENUE (venue_id, venue_name, city, country)
SELECT 
    SEQ_VENUE_ID.NEXTVAL,
    venue,
    NVL(city, 'Unknown'),
    'India'
FROM (
    SELECT DISTINCT venue, city FROM STG_MATCHES WHERE venue IS NOT NULL
);

-- 2. Populate DIM_PLAYER from distinct batters and bowlers in STG_DELIVERIES
INSERT INTO DIM_PLAYER (player_id, player_name, primary_role)
SELECT 
    SEQ_PLAYER_ID.NEXTVAL,
    player_name,
    'Player'
FROM (
    SELECT DISTINCT batsman AS player_name FROM STG_DELIVERIES WHERE batsman IS NOT NULL
    UNION
    SELECT DISTINCT bowler AS player_name FROM STG_DELIVERIES WHERE bowler IS NOT NULL
);

-- 3. Populate DIM_MATCH from STG_MATCHES with data type casting
INSERT INTO DIM_MATCH (
    match_id, season_year, match_date, venue_name, city, team1, team2,
    toss_winner, toss_decision, winner, result_type, result_margin, player_of_match
)
SELECT 
    TO_NUMBER(id),
    TO_NUMBER(season),
    TO_DATE(match_date, 'YYYY-MM-DD'),
    venue,
    city,
    team1,
    team2,
    toss_winner,
    toss_decision,
    winner,
    result,
    TO_NUMBER(result_margin),
    player_of_match
FROM STG_MATCHES;

-- 4. Populate FACT_DELIVERY from STG_DELIVERIES with sequence generation
INSERT INTO FACT_DELIVERY (
    delivery_id, match_id, inning, over_num, ball_num, batsman_name,
    non_striker_name, bowler_name, is_super_over, wide_runs, bye_runs,
    legbye_runs, noball_runs, penalty_runs, batsman_runs, extra_runs,
    total_runs, player_dismissed, dismissal_kind, fielder
)
SELECT 
    SEQ_DELIVERY_ID.NEXTVAL,
    TO_NUMBER(match_id),
    TO_NUMBER(inning),
    TO_NUMBER(over_num),
    TO_NUMBER(ball_num),
    batsman,
    non_striker,
    bowler,
    TO_NUMBER(NVL(is_super_over, '0')),
    TO_NUMBER(NVL(wide_runs, '0')),
    TO_NUMBER(NVL(bye_runs, '0')),
    TO_NUMBER(NVL(legbye_runs, '0')),
    TO_NUMBER(NVL(noball_runs, '0')),
    TO_NUMBER(NVL(penalty_runs, '0')),
    TO_NUMBER(NVL(batsman_runs, '0')),
    TO_NUMBER(NVL(extra_runs, '0')),
    TO_NUMBER(NVL(total_runs, '0')),
    player_dismissed,
    dismissal_kind,
    fielder
FROM STG_DELIVERIES;

COMMIT;
PROMPT Data loading and ETL pipeline scripts ready.
