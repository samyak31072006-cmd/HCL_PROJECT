-- =============================================================================
-- SCRIPT 05: PLAYER RANKINGS & WINDOW FUNCTIONS (ORACLE SQL)
-- PROJECT: IPL Cricket Player Performance Analytics Dashboard
-- STUDENT: B.Tech CSE (Second Year Project)
-- =============================================================================
-- Demonstrates:
-- Window Functions: DENSE_RANK(), RANK(), ROW_NUMBER() OVER (PARTITION BY ... ORDER BY ...)
-- Common Table Expressions (WITH clause), Filtering on Windowed Ranks.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- QUERY 1: ALL-TIME BATTING RANKINGS COMPARISON (DENSE_RANK vs RANK vs ROW_NUMBER)
-- Explains how DENSE_RANK avoids skipping ranks when ties occur.
-- -----------------------------------------------------------------------------
WITH BattingTotals AS (
    SELECT 
        batsman_name AS player,
        SUM(batsman_runs) AS total_runs,
        COUNT(CASE WHEN wide_runs = 0 THEN 1 END) AS balls_faced
    FROM FACT_DELIVERY
    GROUP BY batsman_name
)
SELECT 
    player,
    total_runs,
    balls_faced,
    -- DENSE_RANK: Identical scores receive identical rank; next rank is not skipped (1, 2, 2, 3)
    DENSE_RANK() OVER (ORDER BY total_runs DESC) AS dense_rank_position,
    -- RANK: Identical scores receive identical rank; next rank is skipped (1, 2, 2, 4)
    RANK() OVER (ORDER BY total_runs DESC) AS standard_rank_position,
    -- ROW_NUMBER: Unique sequential integer assigned regardless of ties (1, 2, 3, 4)
    ROW_NUMBER() OVER (ORDER BY total_runs DESC) AS row_num_position
FROM BattingTotals
FETCH FIRST 15 ROWS ONLY;

-- -----------------------------------------------------------------------------
-- QUERY 2: SEASON-WISE BATTING RANKINGS (TOP 3 BATSMEN PER IPL SEASON)
-- Partition by season_year and rank by runs scored in that specific season.
-- -----------------------------------------------------------------------------
WITH SeasonBatting AS (
    SELECT 
        m.season_year,
        d.batsman_name AS player,
        SUM(d.batsman_runs) AS season_runs,
        COUNT(CASE WHEN d.wide_runs = 0 THEN 1 END) AS season_balls,
        ROUND((SUM(d.batsman_runs) / NULLIF(COUNT(CASE WHEN d.wide_runs = 0 THEN 1 END), 0)) * 100, 2) AS season_strike_rate
    FROM FACT_DELIVERY d
    INNER JOIN DIM_MATCH m ON d.match_id = m.match_id
    GROUP BY m.season_year, d.batsman_name
),
RankedSeasonBatting AS (
    SELECT 
        season_year,
        player,
        season_runs,
        season_balls,
        season_strike_rate,
        DENSE_RANK() OVER (PARTITION BY season_year ORDER BY season_runs DESC) AS season_rank
    FROM SeasonBatting
)
SELECT 
    season_year,
    season_rank,
    player,
    season_runs,
    season_balls,
    season_strike_rate
FROM RankedSeasonBatting
WHERE season_rank <= 3  -- Filter for Podium Finishers (Top 3) each season
ORDER BY season_year ASC, season_rank ASC;

-- -----------------------------------------------------------------------------
-- QUERY 3: ALL-TIME BOWLING WICKET RANKINGS (DENSE_RANK)
-- Wicket leaders ranked strictly by bowler-creditable dismissals.
-- -----------------------------------------------------------------------------
WITH BowlingTotals AS (
    SELECT 
        bowler_name AS bowler,
        COUNT(CASE WHEN dismissal_kind IS NOT NULL AND LOWER(dismissal_kind) NOT IN ('run out', 'retired hurt', 'retired out', 'obstructing the field') THEN 1 END) AS wickets,
        SUM(batsman_runs + wide_runs + noball_runs) AS runs_conceded,
        COUNT(CASE WHEN wide_runs = 0 AND noball_runs = 0 THEN 1 END) AS legal_balls
    FROM FACT_DELIVERY
    GROUP BY bowler_name
)
SELECT 
    DENSE_RANK() OVER (ORDER BY wickets DESC) AS wicket_rank,
    bowler,
    wickets,
    ROUND(legal_balls / 6.0, 1) AS overs,
    runs_conceded,
    ROUND(runs_conceded / (legal_balls / 6.0), 2) AS economy_rate,
    ROUND(runs_conceded / NULLIF(wickets, 0), 2) AS bowling_average
FROM BowlingTotals
WHERE wickets > 0
ORDER BY wicket_rank ASC
FETCH FIRST 15 ROWS ONLY;

-- -----------------------------------------------------------------------------
-- QUERY 4: SEASON-WISE PURPLE CAP RACE (TOP 3 BOWLERS PER SEASON)
-- Partition by season_year and rank by wickets taken.
-- -----------------------------------------------------------------------------
WITH SeasonBowling AS (
    SELECT 
        m.season_year,
        d.bowler_name AS bowler,
        COUNT(CASE WHEN d.dismissal_kind IS NOT NULL AND LOWER(d.dismissal_kind) NOT IN ('run out', 'retired hurt', 'retired out', 'obstructing the field') THEN 1 END) AS season_wickets,
        COUNT(CASE WHEN d.wide_runs = 0 AND d.noball_runs = 0 THEN 1 END) AS season_legal_balls,
        SUM(d.batsman_runs + d.wide_runs + d.noball_runs) AS season_runs_conceded
    FROM FACT_DELIVERY d
    INNER JOIN DIM_MATCH m ON d.match_id = m.match_id
    GROUP BY m.season_year, d.bowler_name
),
RankedSeasonBowling AS (
    SELECT 
        season_year,
        bowler,
        season_wickets,
        ROUND(season_legal_balls / 6.0, 1) AS overs,
        season_runs_conceded,
        ROUND(season_runs_conceded / NULLIF((season_legal_balls / 6.0), 0), 2) AS season_economy,
        DENSE_RANK() OVER (PARTITION BY season_year ORDER BY season_wickets DESC) AS season_bowling_rank
    FROM SeasonBowling
)
SELECT 
    season_year,
    season_bowling_rank,
    bowler,
    season_wickets,
    overs,
    season_economy
FROM RankedSeasonBowling
WHERE season_bowling_rank <= 3  -- Top 3 bowlers per season
ORDER BY season_year ASC, season_bowling_rank ASC;

-- -----------------------------------------------------------------------------
-- QUERY 5: POWERPLAY DOMINANCE (OVERS 0 TO 5 RANKINGS)
-- Question: Who are the most prolific run scorers during the Powerplay overs?
-- -----------------------------------------------------------------------------
WITH PowerplayBatting AS (
    SELECT 
        batsman_name AS player,
        SUM(batsman_runs) AS pp_runs,
        COUNT(CASE WHEN wide_runs = 0 THEN 1 END) AS pp_balls,
        SUM(CASE WHEN batsman_runs = 4 THEN 1 ELSE 0 END) AS pp_fours,
        SUM(CASE WHEN batsman_runs = 6 THEN 1 ELSE 0 END) AS pp_sixes
    FROM FACT_DELIVERY
    WHERE over_num BETWEEN 0 AND 5  -- Powerplay overs (1st to 6th over)
    GROUP BY batsman_name
)
SELECT 
    DENSE_RANK() OVER (ORDER BY pp_runs DESC) AS pp_rank,
    player,
    pp_runs,
    pp_balls,
    ROUND((pp_runs / NULLIF(pp_balls, 0)) * 100, 2) AS pp_strike_rate,
    pp_fours,
    pp_sixes
FROM PowerplayBatting
WHERE pp_runs >= 1000
ORDER BY pp_rank ASC
FETCH FIRST 10 ROWS ONLY;
