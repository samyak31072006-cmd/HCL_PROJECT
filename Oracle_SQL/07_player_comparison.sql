-- =============================================================================
-- SCRIPT 07: PLAYER HEAD-TO-HEAD COMPARISON QUERIES (ORACLE SQL)
-- PROJECT: IPL Cricket Player Performance Analytics Dashboard
-- STUDENT: B.Tech CSE (Second Year Project)
-- =============================================================================
-- Demonstrates:
-- Parameterized comparison logic, Batter vs Bowler match-ups,
-- Side-by-side Batter vs Batter, and Bowler vs Bowler metrics using CTEs.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- QUERY 1: BATSMAN VS BATSMAN HEAD-TO-HEAD COMPARISON
-- Example: Virat Kohli ('V Kohli') vs Rohit Sharma ('RG Sharma')
-- -----------------------------------------------------------------------------
WITH BattingProfile AS (
    SELECT 
        batsman_name AS player,
        COUNT(DISTINCT match_id) AS matches_played,
        SUM(batsman_runs) AS total_runs,
        COUNT(CASE WHEN wide_runs = 0 THEN 1 END) AS balls_faced,
        SUM(CASE WHEN batsman_runs = 4 THEN 1 ELSE 0 END) AS fours,
        SUM(CASE WHEN batsman_runs = 6 THEN 1 ELSE 0 END) AS sixes,
        ROUND((SUM(batsman_runs) / NULLIF(COUNT(CASE WHEN wide_runs = 0 THEN 1 END), 0)) * 100, 2) AS strike_rate
    FROM FACT_DELIVERY
    WHERE batsman_name IN ('V Kohli', 'RG Sharma')
    GROUP BY batsman_name
),
DismissalsProfile AS (
    SELECT 
        player_dismissed AS player,
        COUNT(*) AS dismissals
    FROM FACT_DELIVERY
    WHERE player_dismissed IN ('V Kohli', 'RG Sharma')
    GROUP BY player_dismissed
),
HighestScoreProfile AS (
    SELECT 
        batsman_name AS player,
        MAX(innings_runs) AS highest_score
    FROM (
        SELECT match_id, inning, batsman_name, SUM(batsman_runs) AS innings_runs
        FROM FACT_DELIVERY
        WHERE batsman_name IN ('V Kohli', 'RG Sharma')
        GROUP BY match_id, inning, batsman_name
    )
    GROUP BY batsman_name
)
SELECT 
    b.player,
    b.matches_played,
    b.total_runs,
    b.balls_faced,
    ROUND(b.total_runs / NULLIF(d.dismissals, 0), 2) AS batting_average,
    b.strike_rate,
    h.highest_score,
    b.fours,
    b.sixes
FROM BattingProfile b
LEFT JOIN DismissalsProfile d ON b.player = d.player
LEFT JOIN HighestScoreProfile h ON b.player = h.player
ORDER BY b.total_runs DESC;

-- -----------------------------------------------------------------------------
-- QUERY 2: BOWLER VS BOWLER HEAD-TO-HEAD COMPARISON
-- Example: Jasprit Bumrah ('JJ Bumrah') vs Sunil Narine ('SP Narine')
-- -----------------------------------------------------------------------------
SELECT 
    bowler_name AS bowler,
    COUNT(DISTINCT match_id) AS matches,
    ROUND(COUNT(CASE WHEN wide_runs = 0 AND noball_runs = 0 THEN 1 END) / 6.0, 1) AS overs,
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
    ) AS bowling_average,
    COUNT(CASE 
        WHEN wide_runs = 0 AND noball_runs = 0 AND (batsman_runs + extra_runs) = 0 
        THEN 1 
    END) AS dot_balls
FROM FACT_DELIVERY
WHERE bowler_name IN ('JJ Bumrah', 'SP Narine')
GROUP BY bowler_name;

-- -----------------------------------------------------------------------------
-- QUERY 3: BATTER VS BOWLER HEAD-TO-HEAD DUEL
-- Question: How does Virat Kohli perform specifically against Jasprit Bumrah?
-- -----------------------------------------------------------------------------
SELECT 
    'V Kohli vs JJ Bumrah' AS matchup,
    COUNT(CASE WHEN wide_runs = 0 THEN 1 END) AS balls_faced,
    SUM(batsman_runs) AS runs_scored,
    SUM(CASE WHEN batsman_runs = 4 THEN 1 ELSE 0 END) AS fours_hit,
    SUM(CASE WHEN batsman_runs = 6 THEN 1 ELSE 0 END) AS sixes_hit,
    COUNT(CASE 
        WHEN player_dismissed = 'V Kohli' 
         AND LOWER(dismissal_kind) NOT IN ('run out', 'retired hurt', 'retired out') 
        THEN 1 
    END) AS times_dismissed_by_bowler,
    ROUND((SUM(batsman_runs) / NULLIF(COUNT(CASE WHEN wide_runs = 0 THEN 1 END), 0)) * 100, 2) AS head_to_head_strike_rate,
    COUNT(CASE WHEN batsman_runs = 0 AND extra_runs = 0 THEN 1 END) AS dot_balls_bowled
FROM FACT_DELIVERY
WHERE batsman_name = 'V Kohli' AND bowler_name = 'JJ Bumrah';

-- -----------------------------------------------------------------------------
-- QUERY 4: SEASON-BY-SEASON SCORING COMPARISON (KOHLI VS DHONI)
-- -----------------------------------------------------------------------------
SELECT 
    m.season_year,
    SUM(CASE WHEN d.batsman_name = 'V Kohli' THEN d.batsman_runs ELSE 0 END) AS kohli_runs,
    SUM(CASE WHEN d.batsman_name = 'MS Dhoni' THEN d.batsman_runs ELSE 0 END) AS dhoni_runs,
    ROUND((SUM(CASE WHEN d.batsman_name = 'V Kohli' THEN d.batsman_runs ELSE 0 END) / 
           NULLIF(COUNT(CASE WHEN d.batsman_name = 'V Kohli' AND d.wide_runs = 0 THEN 1 END), 0)) * 100, 1) AS kohli_strike_rate,
    ROUND((SUM(CASE WHEN d.batsman_name = 'MS Dhoni' THEN d.batsman_runs ELSE 0 END) / 
           NULLIF(COUNT(CASE WHEN d.batsman_name = 'MS Dhoni' AND d.wide_runs = 0 THEN 1 END), 0)) * 100, 1) AS dhoni_strike_rate
FROM FACT_DELIVERY d
INNER JOIN DIM_MATCH m ON d.match_id = m.match_id
WHERE d.batsman_name IN ('V Kohli', 'MS Dhoni')
GROUP BY m.season_year
ORDER BY m.season_year ASC;
