-- =============================================================================
-- SCRIPT 06: SEASON-WISE & TOURNAMENT TREND ANALYTICS (ORACLE SQL)
-- PROJECT: IPL Cricket Player Performance Analytics Dashboard
-- STUDENT: B.Tech CSE (Second Year Project)
-- =============================================================================
-- Demonstrates:
-- Multi-table JOINs, Date extraction, Aggregation by Tournament Season,
-- Grouping by Match Scenarios, and Scoring Trends over 13 Years.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- QUERY 1: SEASON-BY-SEASON TOURNAMENT METRICS (RUNS, WICKETS, RUN RATES)
-- Question: How has scoring and wicket-taking evolved across IPL editions?
-- -----------------------------------------------------------------------------
SELECT 
    m.season_year,
    COUNT(DISTINCT m.match_id) AS total_matches,
    SUM(d.total_runs) AS tournament_runs,
    COUNT(CASE 
        WHEN d.dismissal_kind IS NOT NULL 
         AND LOWER(d.dismissal_kind) NOT IN ('run out', 'retired hurt', 'retired out', 'obstructing the field') 
        THEN 1 
    END) AS tournament_wickets,
    ROUND(SUM(d.total_runs) / COUNT(DISTINCT m.match_id), 1) AS avg_runs_per_match,
    COUNT(CASE WHEN d.wide_runs = 0 AND d.noball_runs = 0 THEN 1 END) AS total_legal_balls,
    ROUND(
        SUM(d.total_runs) / 
        (COUNT(CASE WHEN d.wide_runs = 0 AND d.noball_runs = 0 THEN 1 END) / 6.0), 
        2
    ) AS tournament_overall_run_rate
FROM DIM_MATCH m
INNER JOIN FACT_DELIVERY d ON m.match_id = d.match_id
GROUP BY m.season_year
ORDER BY m.season_year ASC;

-- -----------------------------------------------------------------------------
-- QUERY 2: TOSS IMPACT & DECISION TRENDS ACROSS SEASONS
-- Question: Did captains prefer batting or fielding first over time, and what was the win rate?
-- -----------------------------------------------------------------------------
SELECT 
    season_year,
    COUNT(*) AS total_matches,
    SUM(CASE WHEN toss_decision = 'field' THEN 1 ELSE 0 END) AS chose_field,
    SUM(CASE WHEN toss_decision = 'bat' THEN 1 ELSE 0 END) AS chose_bat,
    ROUND((SUM(CASE WHEN toss_decision = 'field' THEN 1 ELSE 0 END) / COUNT(*)) * 100, 1) AS field_percentage,
    SUM(CASE WHEN toss_winner = winner THEN 1 ELSE 0 END) AS toss_and_match_winner,
    ROUND((SUM(CASE WHEN toss_winner = winner THEN 1 ELSE 0 END) / COUNT(*)) * 100, 1) AS toss_win_match_win_pct
FROM DIM_MATCH
WHERE toss_decision IS NOT NULL
GROUP BY season_year
ORDER BY season_year ASC;

-- -----------------------------------------------------------------------------
-- QUERY 3: BOUNDARY FREQUENCY BY SEASON (BALLS PER BOUNDARY)
-- Question: Has boundary hitting become more frequent in recent IPL editions?
-- -----------------------------------------------------------------------------
SELECT 
    m.season_year,
    COUNT(CASE WHEN d.wide_runs = 0 THEN 1 END) AS total_balls_faced,
    SUM(CASE WHEN d.batsman_runs = 4 THEN 1 ELSE 0 END) AS total_fours,
    SUM(CASE WHEN d.batsman_runs = 6 THEN 1 ELSE 0 END) AS total_sixes,
    (SUM(CASE WHEN d.batsman_runs = 4 THEN 1 ELSE 0 END) + 
     SUM(CASE WHEN d.batsman_runs = 6 THEN 1 ELSE 0 END)) AS total_boundaries,
    ROUND(
        COUNT(CASE WHEN d.wide_runs = 0 THEN 1 END) / 
        NULLIF(SUM(CASE WHEN d.batsman_runs = 4 THEN 1 ELSE 0 END) + SUM(CASE WHEN d.batsman_runs = 6 THEN 1 ELSE 0 END), 0), 
        2
    ) AS balls_per_boundary
FROM DIM_MATCH m
INNER JOIN FACT_DELIVERY d ON m.match_id = d.match_id
GROUP BY m.season_year
ORDER BY m.season_year ASC;

-- -----------------------------------------------------------------------------
-- QUERY 4: VENUE HIGH-SCORING RANKINGS (TOP VENUES BY RUN RATE)
-- Question: Which venues produce the highest-scoring encounters?
-- -----------------------------------------------------------------------------
SELECT 
    m.venue_name,
    m.city,
    COUNT(DISTINCT m.match_id) AS matches_hosted,
    SUM(d.total_runs) AS total_runs_scored,
    ROUND(SUM(d.total_runs) / COUNT(DISTINCT m.match_id), 1) AS avg_match_runs,
    ROUND(
        SUM(d.total_runs) / 
        (COUNT(CASE WHEN d.wide_runs = 0 AND d.noball_runs = 0 THEN 1 END) / 6.0), 
        2
    ) AS venue_run_rate
FROM DIM_MATCH m
INNER JOIN FACT_DELIVERY d ON m.match_id = d.match_id
GROUP BY m.venue_name, m.city
HAVING COUNT(DISTINCT m.match_id) >= 15  -- Minimum 15 matches hosted
ORDER BY venue_run_rate DESC
FETCH FIRST 10 ROWS ONLY;

-- -----------------------------------------------------------------------------
-- QUERY 5: COUNT OF 200+ TEAM TOTALS PER SEASON
-- Question: How rapidly has the 200-run benchmark increased in frequency?
-- -----------------------------------------------------------------------------
WITH TeamInningsTotals AS (
    SELECT 
        m.season_year,
        d.match_id,
        d.inning,
        d.batting_team,
        SUM(d.total_runs) AS team_score
    FROM FACT_DELIVERY d
    INNER JOIN DIM_MATCH m ON d.match_id = m.match_id
    WHERE d.inning IN (1, 2)
    GROUP BY m.season_year, d.match_id, d.inning, d.batting_team
)
SELECT 
    season_year,
    COUNT(CASE WHEN team_score >= 200 THEN 1 END) AS count_200_plus_scores,
    COUNT(CASE WHEN team_score >= 180 AND team_score < 200 THEN 1 END) AS count_180_to_199_scores,
    MAX(team_score) AS season_highest_team_total
FROM TeamInningsTotals
GROUP BY season_year
ORDER BY season_year ASC;
