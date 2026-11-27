-- =============================================================================
-- SCRIPT 01: CREATE RELATIONAL TABLES & CONSTRAINTS (ORACLE SQL)
-- PROJECT: IPL Cricket Player Performance Analytics Dashboard
-- STUDENT: B.Tech CSE (Second Year Project)
-- =============================================================================
-- Description:
-- This script creates a Star Schema architecture optimized for OLAP analytics.
-- It defines Dimension tables (DIM_SEASON, DIM_VENUE, DIM_MATCH, DIM_PLAYER)
-- and a central Fact table (FACT_DELIVERY), along with primary keys,
-- foreign keys, check constraints, sequences, and performance indexes.
-- =============================================================================

-- Drop tables if they already exist (in reverse dependency order)
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE FACT_DELIVERY CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE DIM_MATCH CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE DIM_PLAYER CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE DIM_VENUE CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE DIM_SEASON CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- -----------------------------------------------------------------------------
-- 1. DIMENSION TABLE: DIM_SEASON
-- Stores high-level season summaries and championship outcomes.
-- -----------------------------------------------------------------------------
CREATE TABLE DIM_SEASON (
    season_year         NUMBER(4)       NOT NULL,
    total_matches       NUMBER(3)       DEFAULT 0 NOT NULL,
    champion_team       VARCHAR2(50),
    orange_cap_player   VARCHAR2(50),
    purple_cap_player   VARCHAR2(50),
    CONSTRAINT PK_DIM_SEASON PRIMARY KEY (season_year)
);

COMMENT ON TABLE DIM_SEASON IS 'Dimension table containing tournament seasons (2008-2020)';
COMMENT ON COLUMN DIM_SEASON.season_year IS 'Four-digit season year (Primary Key)';

-- -----------------------------------------------------------------------------
-- 2. DIMENSION TABLE: DIM_VENUE
-- Stores stadiums, host cities, and geographical metadata.
-- -----------------------------------------------------------------------------
CREATE TABLE DIM_VENUE (
    venue_id            NUMBER(5)       NOT NULL,
    venue_name          VARCHAR2(100)   NOT NULL,
    city                VARCHAR2(50)    NOT NULL,
    country             VARCHAR2(30)    DEFAULT 'India' NOT NULL,
    CONSTRAINT PK_DIM_VENUE PRIMARY KEY (venue_id),
    CONSTRAINT UQ_VENUE_NAME UNIQUE (venue_name)
);

COMMENT ON TABLE DIM_VENUE IS 'Dimension table for cricket stadiums and host cities';

-- -----------------------------------------------------------------------------
-- 3. DIMENSION TABLE: DIM_PLAYER
-- Stores unique cricket player profiles.
-- -----------------------------------------------------------------------------
CREATE TABLE DIM_PLAYER (
    player_id           NUMBER(5)       NOT NULL,
    player_name         VARCHAR2(60)    NOT NULL,
    primary_role        VARCHAR2(30)    DEFAULT 'All-Rounder',
    CONSTRAINT PK_DIM_PLAYER PRIMARY KEY (player_id),
    CONSTRAINT UQ_PLAYER_NAME UNIQUE (player_name)
);

COMMENT ON TABLE DIM_PLAYER IS 'Dimension table containing all IPL batsmen, bowlers, and fielders';

-- -----------------------------------------------------------------------------
-- 4. DIMENSION TABLE: DIM_MATCH
-- Stores match-level summary outcomes, toss information, and winners.
-- -----------------------------------------------------------------------------
CREATE TABLE DIM_MATCH (
    match_id            NUMBER(10)      NOT NULL,
    season_year         NUMBER(4)       NOT NULL,
    match_date          DATE            NOT NULL,
    venue_name          VARCHAR2(100)   NOT NULL,
    city                VARCHAR2(50),
    team1               VARCHAR2(50)    NOT NULL,
    team2               VARCHAR2(50)    NOT NULL,
    toss_winner         VARCHAR2(50),
    toss_decision       VARCHAR2(10),
    winner              VARCHAR2(50),
    result_type         VARCHAR2(20),
    result_margin       NUMBER(5),
    player_of_match     VARCHAR2(60),
    CONSTRAINT PK_DIM_MATCH PRIMARY KEY (match_id),
    CONSTRAINT FK_MATCH_SEASON FOREIGN KEY (season_year) REFERENCES DIM_SEASON (season_year),
    CONSTRAINT CHK_TOSS_DECISION CHECK (toss_decision IN ('bat', 'field', NULL))
);

COMMENT ON TABLE DIM_MATCH IS 'Dimension table for 816 IPL matches across 2008-2020';

-- -----------------------------------------------------------------------------
-- 5. FACT TABLE: FACT_DELIVERY
-- Central fact table recording every ball delivered in IPL history.
-- Grain: One record per ball delivered.
-- -----------------------------------------------------------------------------
CREATE TABLE FACT_DELIVERY (
    delivery_id         NUMBER(12)      NOT NULL,
    match_id            NUMBER(10)      NOT NULL,
    inning              NUMBER(1)       NOT NULL,
    over_num            NUMBER(2)       NOT NULL,
    ball_num            NUMBER(2)       NOT NULL,
    batsman_name        VARCHAR2(60)    NOT NULL,
    non_striker_name    VARCHAR2(60),
    bowler_name         VARCHAR2(60)    NOT NULL,
    is_super_over       NUMBER(1)       DEFAULT 0 NOT NULL,
    wide_runs           NUMBER(2)       DEFAULT 0 NOT NULL,
    bye_runs            NUMBER(2)       DEFAULT 0 NOT NULL,
    legbye_runs         NUMBER(2)       DEFAULT 0 NOT NULL,
    noball_runs         NUMBER(2)       DEFAULT 0 NOT NULL,
    penalty_runs        NUMBER(2)       DEFAULT 0 NOT NULL,
    batsman_runs        NUMBER(2)       DEFAULT 0 NOT NULL,
    extra_runs          NUMBER(2)       DEFAULT 0 NOT NULL,
    total_runs          NUMBER(2)       DEFAULT 0 NOT NULL,
    player_dismissed    VARCHAR2(60),
    dismissal_kind      VARCHAR2(30),
    fielder             VARCHAR2(60),
    CONSTRAINT PK_FACT_DELIVERY PRIMARY KEY (delivery_id),
    CONSTRAINT FK_DELIVERY_MATCH FOREIGN KEY (match_id) REFERENCES DIM_MATCH (match_id),
    CONSTRAINT CHK_INNING CHECK (inning BETWEEN 1 AND 4),
    CONSTRAINT CHK_SUPER_OVER CHECK (is_super_over IN (0, 1))
);

COMMENT ON TABLE FACT_DELIVERY IS 'Central Fact Table: Granular ball-by-ball delivery events (193,617 rows)';

-- -----------------------------------------------------------------------------
-- 6. PERFORMANCE INDEXES
-- Essential B-Tree indexes to speed up analytical GROUP BY and JOIN queries.
-- -----------------------------------------------------------------------------
CREATE INDEX IDX_DELIV_MATCH ON FACT_DELIVERY(match_id);
CREATE INDEX IDX_DELIV_BATSMAN ON FACT_DELIVERY(batsman_name);
CREATE INDEX IDX_DELIV_BOWLER ON FACT_DELIVERY(bowler_name);
CREATE INDEX IDX_DELIV_DISMISSED ON FACT_DELIVERY(player_dismissed);
CREATE INDEX IDX_MATCH_SEASON ON DIM_MATCH(season_year);
CREATE INDEX IDX_MATCH_DATE ON DIM_MATCH(match_date);

-- Sequence for auto-incrementing surrogate keys
CREATE SEQUENCE SEQ_DELIVERY_ID START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE SEQ_PLAYER_ID START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE SEQ_VENUE_ID START WITH 1 INCREMENT BY 1 NOCACHE;

COMMIT;
PROMPT Table creation completed successfully!
