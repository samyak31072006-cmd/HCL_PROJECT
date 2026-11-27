-- =============================================================================
-- SCRIPT 03: BATTING PERFORMANCE ANALYTICAL QUERIES (ORACLE SQL)
-- PROJECT: IPL Cricket Player Performance Analytics Dashboard
-- STUDENT: B.Tech CSE (Second Year Project)
-- =============================================================================
-- Demonstrates:
-- Aggregations (SUM, COUNT, MAX), CASE statements, Subqueries, CTEs,
-- HAVING filtering, and Cricket Calculation Rules.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- QUERY 1: TOP 10 HIGHEST RUN SCORERS IN IPL HISTORY (2008-2020)
-- Question: Who are the all-time leading run scorers in IPL?
-- -----------------------------------------------------------------------------
SELECT 
    batsman_name AS player,
    COUNT(DISTINCT match_id) AS total_matches,
    SUM(batsman_runs) AS total_runs,
    COUNT(CASE WHEN wide_runs = 0 THEN 1 END) AS balls_faced,
    SUM(CASE WHEN batsman_runs = 4 THEN 1 ELSE 0 END) AS total_fours,
    SUM(CASE WHEN batsman_runs = 6 THEN 1 ELSE 0 END) AS total_sixes,
    ROUND((SUM(batsman_runs) / NULLIF(COUNT(CASE WHEN wide_runs = 0 THEN 1 END), 0)) * 100, 2) AS strike_rate
FROM FACT_DELIVERY
GROUP BY batsman_name
ORDER BY total_runs DESC
FETCH FIRST 10 ROWS ONLY;

-- -----------------------------------------------------------------------------
-- QUERY 2: HIGHEST BATTING AVERAGES (MINIMUM 20 DISMISSALS QUALIFICATION)
-- Question: Which batsmen have the most consistent scoring averages?
-- Formula: Batting Average = Total Runs / Total Times Dismissed
-- -----------------------------------------------------------------------------
WITH PlayerRuns AS (
    SELECT 
        batsman_name AS player,
        SUM(batsman_runs) AS total_runs,
        COUNT(CASE WHEN wide_runs = 0 THEN 1 END) AS balls_faced
    FROM FACT_DELIVERY
    GROUP BY batsman_name
),
PlayerDismissals AS (
    SELECT 
        player_dismissed AS player,
        COUNT(*) AS times_out
    FROM FACT_DELIVERY
    WHERE player_dismissed IS NOT NULL
    GROUP BY player_dismissed
)
SELECT 
    r.player,
    r.total_runs,
    d.times_out,
    r.balls_faced,
    ROUND(r.total_runs / NULLIF(d.times_out, 0), 2) AS batting_average,
    ROUND((r.total_runs / NULLIF(r.balls_faced, 0)) * 100, 2) AS strike_rate
FROM PlayerRuns r
INNER JOIN PlayerDismissals d ON r.player = d.player
WHERE d.times_out >= 20  -- Qualification threshold to filter one-off innings
ORDER BY batting_average DESC
FETCH FIRST 10 ROWS ONLY;

-- -----------------------------------------------------------------------------
-- QUERY 3: HIGHEST STRIKE RATES (MINIMUM 500 BALLS FACED)
-- Question: Who are the most explosive power hitters in IPL history?
-- Formula: Strike Rate = (Total Runs / Balls Faced) * 100
-- -----------------------------------------------------------------------------
SELECT 
    batsman_name AS player,
    SUM(batsman_runs) AS total_runs,
    COUNT(CASE WHEN wide_runs = 0 THEN 1 END) AS balls_faced,
    SUM(CASE WHEN batsman_runs = 6 THEN 1 ELSE 0 END) AS total_sixes,
    ROUND((SUM(batsman_runs) / NULLIF(COUNT(CASE WHEN wide_runs = 0 THEN 1 END), 0)) * 100, 2) AS strike_rate
FROM FACT_DELIVERY
GROUP BY batsman_name
HAVING COUNT(CASE WHEN wide_runs = 0 THEN 1 END) >= 500  -- Minimum 500 legal balls faced
ORDER BY strike_rate DESC
FETCH FIRST 10 ROWS ONLY;

-- -----------------------------------------------------------------------------
-- QUERY 4: BOUNDARY PERCENTAGE ANALYSIS (4s & 6s DEPENDENCY)
-- Question: Which top batsmen score the highest proportion of runs in boundaries?
-- -----------------------------------------------------------------------------
SELECT 
    batsman_name AS player,
    SUM(batsman_runs) AS total_runs,
    SUM(CASE WHEN batsman_runs = 4 THEN 1 ELSE 0 END) AS fours,
    SUM(CASE WHEN batsman_runs = 6 THEN 1 ELSE 0 END) AS sixes,
    (SUM(CASE WHEN batsman_runs = 4 THEN 4 ELSE 0 END) + 
     SUM(CASE WHEN batsman_runs = 6 THEN 6 ELSE 0 END)) AS boundary_runs,
    ROUND(
        ((SUM(CASE WHEN batsman_runs = 4 THEN 4 ELSE 0 END) + 
          SUM(CASE WHEN batsman_runs = 6 THEN 6 ELSE 0 END)) / NULLIF(SUM(batsman_runs), 0)) * 100, 
        2
    ) AS boundary_run_percentage
FROM FACT_DELIVERY
GROUP BY batsman_name
HAVING SUM(batsman_runs) >= 2000  -- Minimum 2000 career runs
ORDER BY boundary_run_percentage DESC
FETCH FIRST 10 ROWS ONLY;

-- -----------------------------------------------------------------------------
-- QUERY 5: MOST CENTURIES (100s) AND HALF-CENTURIES (50s)
-- Question: Which batsmen have converted the most starts into major milestones?
-- -----------------------------------------------------------------------------
WITH InningsScores AS (
    SELECT 
        match_id,
        inning,
        batsman_name AS player,
        SUM(batsman_runs) AS innings_runs
    FROM FACT_DELIVERY
    GROUP BY match_id, inning, batsman_name
)
SELECT 
    player,
    COUNT(*) AS total_innings,
    SUM(CASE WHEN innings_runs >= 100 THEN 1 ELSE 0 END) AS centuries_100s,
    SUM(CASE WHEN innings_runs >= 50 AND innings_runs < 100 THEN 1 ELSE 0 END) AS half_centuries_50s,
    MAX(innings_runs) AS career_highest_score
FROM InningsScores
GROUP BY player
HAVING SUM(CASE WHEN innings_runs >= 50 THEN 1 ELSE 0 END) >= 15
ORDER BY centuries_100s DESC, half_centuries_50s DESC
FETCH FIRST 10 ROWS ONLY;

-- -----------------------------------------------------------------------------
-- QUERY 6: HIGHEST INDIVIDUAL INNINGS SCORES IN IPL HISTORY
-- Question: What are the all-time highest individual scores in a single match?
-- -----------------------------------------------------------------------------
SELECT 
    d.batsman_name AS player,
    m.match_date,
    m.season_year,
    m.team1 || ' vs ' || m.team2 AS match_fixture,
    m.venue_name,
    SUM(d.batsman_runs) AS innings_score,
    COUNT(CASE WHEN d.wide_runs = 0 THEN 1 END) AS balls_faced,
    SUM(CASE WHEN d.batsman_runs = 4 THEN 1 ELSE 0 END) AS fours,
    SUM(CASE WHEN d.batsman_runs = 6 THEN 1 ELSE 0 END) AS sixes,
    ROUND((SUM(d.batsman_runs) / NULLIF(COUNT(CASE WHEN d.wide_runs = 0 THEN 1 END), 0)) * 100, 2) AS strike_rate
FROM FACT_DELIVERY d
INNER JOIN DIM_MATCH m ON d.match_id = m.match_id
GROUP BY d.batsman_name, m.match_date, m.season_year, m.team1, m.team2, m.venue_name
ORDER BY innings_score DESC
FETCH FIRST 10 ROWS ONLY;
