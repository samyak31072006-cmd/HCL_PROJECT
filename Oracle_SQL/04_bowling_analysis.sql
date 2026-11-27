-- =============================================================================
-- SCRIPT 04: BOWLING PERFORMANCE ANALYTICAL QUERIES (ORACLE SQL)
-- PROJECT: IPL Cricket Player Performance Analytics Dashboard
-- STUDENT: B.Tech CSE (Second Year Project)
-- =============================================================================
-- Demonstrates:
-- Complex WHERE filtering (excluding non-creditable dismissals),
-- Over calculation (Legal balls / 6), Economy rate, Bowling average,
-- and Dot ball dominance.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- QUERY 1: TOP 10 HIGHEST WICKET TAKERS IN IPL HISTORY (2008-2020)
-- Question: Who are the leading wicket takers in IPL history?
-- Rule: Exclude Run Outs, Retired Hurt/Out, and Obstructing the Field.
-- -----------------------------------------------------------------------------
SELECT 
    bowler_name AS bowler,
    COUNT(DISTINCT match_id) AS matches_played,
    COUNT(CASE WHEN wide_runs = 0 AND noball_runs = 0 THEN 1 END) AS legal_balls,
    ROUND(COUNT(CASE WHEN wide_runs = 0 AND noball_runs = 0 THEN 1 END) / 6.0, 1) AS overs_bowled,
    SUM(batsman_runs + wide_runs + noball_runs) AS runs_conceded,
    COUNT(CASE 
        WHEN dismissal_kind IS NOT NULL 
         AND LOWER(dismissal_kind) NOT IN ('run out', 'retired hurt', 'retired out', 'obstructing the field') 
        THEN 1 
    END) AS wickets,
    ROUND(
        SUM(batsman_runs + wide_runs + noball_runs) / 
        NULLIF((COUNT(CASE WHEN wide_runs = 0 AND noball_runs = 0 THEN 1 END) / 6.0), 0), 
        2
    ) AS economy_rate,
    ROUND(
        SUM(batsman_runs + wide_runs + noball_runs) / 
        NULLIF(COUNT(CASE WHEN dismissal_kind IS NOT NULL AND LOWER(dismissal_kind) NOT IN ('run out', 'retired hurt', 'retired out', 'obstructing the field') THEN 1 END), 0),
        2
    ) AS bowling_average
FROM FACT_DELIVERY
GROUP BY bowler_name
ORDER BY wickets DESC
FETCH FIRST 10 ROWS ONLY;

-- -----------------------------------------------------------------------------
-- QUERY 2: BEST ECONOMY RATES (MINIMUM 250 OVERS / 1500 LEGAL BALLS)
-- Question: Which bowlers are the most difficult to score against in IPL history?
-- Formula: Economy Rate = Runs Conceded / (Legal Balls / 6.0)
-- -----------------------------------------------------------------------------
SELECT 
    bowler_name AS bowler,
    COUNT(CASE WHEN wide_runs = 0 AND noball_runs = 0 THEN 1 END) AS legal_balls,
    ROUND(COUNT(CASE WHEN wide_runs = 0 AND noball_runs = 0 THEN 1 END) / 6.0, 1) AS overs,
    SUM(batsman_runs + wide_runs + noball_runs) AS runs_conceded,
    COUNT(CASE WHEN dismissal_kind IS NOT NULL AND LOWER(dismissal_kind) NOT IN ('run out', 'retired hurt', 'retired out', 'obstructing the field') THEN 1 END) AS wickets,
    ROUND(
        SUM(batsman_runs + wide_runs + noball_runs) / 
        (COUNT(CASE WHEN wide_runs = 0 AND noball_runs = 0 THEN 1 END) / 6.0), 
        2
    ) AS economy_rate
FROM FACT_DELIVERY
GROUP BY bowler_name
HAVING COUNT(CASE WHEN wide_runs = 0 AND noball_runs = 0 THEN 1 END) >= 1500 -- Min 250 overs qualification
ORDER BY economy_rate ASC
FETCH FIRST 10 ROWS ONLY;

-- -----------------------------------------------------------------------------
-- QUERY 3: BEST BOWLING AVERAGES (MINIMUM 50 WICKETS)
-- Question: Which bowlers concede the fewest runs per wicket taken?
-- Formula: Bowling Average = Runs Conceded / Bowler Wickets
-- -----------------------------------------------------------------------------
SELECT 
    bowler_name AS bowler,
    COUNT(CASE WHEN dismissal_kind IS NOT NULL AND LOWER(dismissal_kind) NOT IN ('run out', 'retired hurt', 'retired out', 'obstructing the field') THEN 1 END) AS wickets,
    SUM(batsman_runs + wide_runs + noball_runs) AS runs_conceded,
    COUNT(CASE WHEN wide_runs = 0 AND noball_runs = 0 THEN 1 END) AS legal_balls,
    ROUND(
        SUM(batsman_runs + wide_runs + noball_runs) / 
        COUNT(CASE WHEN dismissal_kind IS NOT NULL AND LOWER(dismissal_kind) NOT IN ('run out', 'retired hurt', 'retired out', 'obstructing the field') THEN 1 END), 
        2
    ) AS bowling_average,
    ROUND(
        COUNT(CASE WHEN wide_runs = 0 AND noball_runs = 0 THEN 1 END) / 
        COUNT(CASE WHEN dismissal_kind IS NOT NULL AND LOWER(dismissal_kind) NOT IN ('run out', 'retired hurt', 'retired out', 'obstructing the field') THEN 1 END), 
        2
    ) AS bowling_strike_rate
FROM FACT_DELIVERY
GROUP BY bowler_name
HAVING COUNT(CASE WHEN dismissal_kind IS NOT NULL AND LOWER(dismissal_kind) NOT IN ('run out', 'retired hurt', 'retired out', 'obstructing the field') THEN 1 END) >= 50
ORDER BY bowling_average ASC
FETCH FIRST 10 ROWS ONLY;

-- -----------------------------------------------------------------------------
-- QUERY 4: DOT BALL MASTERS (HIGHEST PRESSURE BOWLERS)
-- Question: Which bowlers have bowled the most scoreless deliveries in IPL?
-- -----------------------------------------------------------------------------
SELECT 
    bowler_name AS bowler,
    COUNT(CASE WHEN wide_runs = 0 AND noball_runs = 0 THEN 1 END) AS total_legal_balls,
    COUNT(CASE 
        WHEN wide_runs = 0 AND noball_runs = 0 AND (batsman_runs + extra_runs) = 0 
        THEN 1 
    END) AS dot_balls,
    ROUND(
        (COUNT(CASE WHEN wide_runs = 0 AND noball_runs = 0 AND (batsman_runs + extra_runs) = 0 THEN 1 END) / 
         NULLIF(COUNT(CASE WHEN wide_runs = 0 AND noball_runs = 0 THEN 1 END), 0)) * 100, 
        2
    ) AS dot_ball_percentage
FROM FACT_DELIVERY
GROUP BY bowler_name
HAVING COUNT(CASE WHEN wide_runs = 0 AND noball_runs = 0 THEN 1 END) >= 1200 -- Min 200 overs
ORDER BY dot_balls DESC
FETCH FIRST 10 ROWS ONLY;

-- -----------------------------------------------------------------------------
-- QUERY 5: BEST INDIVIDUAL BOWLING FIGURES IN A SINGLE MATCH
-- Question: What are the all-time best bowling spells in an IPL match?
-- -----------------------------------------------------------------------------
WITH MatchBowlingFigures AS (
    SELECT 
        match_id,
        bowler_name AS bowler,
        COUNT(CASE WHEN dismissal_kind IS NOT NULL AND LOWER(dismissal_kind) NOT IN ('run out', 'retired hurt', 'retired out', 'obstructing the field') THEN 1 END) AS wickets,
        SUM(batsman_runs + wide_runs + noball_runs) AS runs_conceded,
        COUNT(CASE WHEN wide_runs = 0 AND noball_runs = 0 THEN 1 END) AS legal_balls
    FROM FACT_DELIVERY
    GROUP BY match_id, bowler_name
)
SELECT 
    f.bowler,
    m.match_date,
    m.season_year,
    m.team1 || ' vs ' || m.team2 AS match_fixture,
    f.wickets || '/' || f.runs_conceded AS bowling_figures,
    FLOOR(f.legal_balls / 6) || '.' || MOD(f.legal_balls, 6) AS overs_bowled,
    ROUND(f.runs_conceded / (f.legal_balls / 6.0), 2) AS match_economy
FROM MatchBowlingFigures f
INNER JOIN DIM_MATCH m ON f.match_id = m.match_id
WHERE f.wickets >= 5
ORDER BY f.wickets DESC, f.runs_conceded ASC
FETCH FIRST 10 ROWS ONLY;
