-- =============================================================================
-- SCRIPT 08: ANALYTICAL DATABASE VIEWS (ORACLE SQL)
-- PROJECT: IPL Cricket Player Performance Analytics Dashboard
-- STUDENT: B.Tech CSE (Second Year Project)
-- =============================================================================
-- Demonstrates:
-- CREATE OR REPLACE VIEW statements encapsulating complex business logic,
-- joins, cricket scoring rules, and reusable analytical data marts.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- VIEW 1: VW_BATTING_CAREER
-- Encapsulates all career batting totals, averages, and boundary stats.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_BATTING_CAREER AS
WITH BatTotals AS (
    SELECT 
        batsman_name AS player,
        COUNT(DISTINCT match_id) AS matches,
        COUNT(DISTINCT match_id || '-' || inning) AS innings,
        SUM(batsman_runs) AS total_runs,
        COUNT(CASE WHEN wide_runs = 0 THEN 1 END) AS balls_faced,
        SUM(CASE WHEN batsman_runs = 4 THEN 1 ELSE 0 END) AS fours,
        SUM(CASE WHEN batsman_runs = 6 THEN 1 ELSE 0 END) AS sixes
    FROM FACT_DELIVERY
    GROUP BY batsman_name
),
BatDismissals AS (
    SELECT 
        player_dismissed AS player,
        COUNT(*) AS dismissals
    FROM FACT_DELIVERY
    WHERE player_dismissed IS NOT NULL
    GROUP BY player_dismissed
),
InningsHighScores AS (
    SELECT 
        batsman_name AS player,
        MAX(inn_runs) AS highest_score,
        SUM(CASE WHEN inn_runs >= 30 AND inn_runs < 50 THEN 1 ELSE 0 END) AS thirties,
        SUM(CASE WHEN inn_runs >= 50 AND inn_runs < 100 THEN 1 ELSE 0 END) AS fifties,
        SUM(CASE WHEN inn_runs >= 100 THEN 1 ELSE 0 END) AS hundreds
    FROM (
        SELECT match_id, inning, batsman_name, SUM(batsman_runs) AS inn_runs
        FROM FACT_DELIVERY
        GROUP BY match_id, inning, batsman_name
    )
    GROUP BY batsman_name
)
SELECT 
    b.player,
    b.matches,
    b.innings,
    NVL(d.dismissals, 0) AS times_dismissed,
    GREATEST(0, b.innings - NVL(d.dismissals, 0)) AS not_out_innings,
    b.total_runs,
    b.balls_faced,
    ROUND(b.total_runs / NULLIF(d.dismissals, 0), 2) AS batting_average,
    ROUND((b.total_runs / NULLIF(b.balls_faced, 0)) * 100, 2) AS strike_rate,
    h.highest_score,
    b.fours,
    b.sixes,
    NVL(h.thirties, 0) AS thirties,
    NVL(h.fifties, 0) AS fifties,
    NVL(h.hundreds, 0) AS hundreds
FROM BatTotals b
LEFT JOIN BatDismissals d ON b.player = d.player
LEFT JOIN InningsHighScores h ON b.player = h.player;

COMMENT ON TABLE VW_BATTING_CAREER IS 'Analytical view for all-time batting statistics';

-- -----------------------------------------------------------------------------
-- VIEW 2: VW_BOWLING_CAREER
-- Encapsulates all career bowling totals, economy rates, and strike rates.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_BOWLING_CAREER AS
WITH BowlTotals AS (
    SELECT 
        bowler_name AS player,
        COUNT(DISTINCT match_id) AS matches,
        COUNT(DISTINCT match_id || '-' || inning) AS innings,
        COUNT(CASE WHEN wide_runs = 0 AND noball_runs = 0 THEN 1 END) AS legal_balls,
        SUM(batsman_runs + wide_runs + noball_runs) AS runs_conceded,
        COUNT(CASE 
            WHEN dismissal_kind IS NOT NULL 
             AND LOWER(dismissal_kind) NOT IN ('run out', 'retired hurt', 'retired out', 'obstructing the field') 
            THEN 1 
        END) AS wickets,
        COUNT(CASE 
            WHEN wide_runs = 0 AND noball_runs = 0 AND (batsman_runs + extra_runs) = 0 
            THEN 1 
        END) AS dot_balls
    FROM FACT_DELIVERY
    GROUP BY bowler_name
),
BowlHauls AS (
    SELECT 
        bowler_name AS player,
        SUM(CASE WHEN inn_w = 4 THEN 1 ELSE 0 END) AS four_wicket_hauls,
        SUM(CASE WHEN inn_w >= 5 THEN 1 ELSE 0 END) AS five_wicket_hauls
    FROM (
        SELECT 
            match_id, inning, bowler_name,
            COUNT(CASE WHEN dismissal_kind IS NOT NULL AND LOWER(dismissal_kind) NOT IN ('run out', 'retired hurt', 'retired out', 'obstructing the field') THEN 1 END) AS inn_w
        FROM FACT_DELIVERY
        GROUP BY match_id, inning, bowler_name
    )
    GROUP BY bowler_name
)
SELECT 
    b.player,
    b.matches,
    b.innings,
    b.legal_balls,
    ROUND(b.legal_balls / 6.0, 1) AS overs,
    FLOOR(b.legal_balls / 6) || '.' || MOD(b.legal_balls, 6) AS overs_cricket,
    b.runs_conceded,
    b.wickets,
    ROUND(b.runs_conceded / (b.legal_balls / 6.0), 2) AS economy_rate,
    ROUND(b.runs_conceded / NULLIF(b.wickets, 0), 2) AS bowling_average,
    ROUND(b.legal_balls / NULLIF(b.wickets, 0), 2) AS bowling_strike_rate,
    b.dot_balls,
    NVL(h.four_wicket_hauls, 0) AS four_wicket_hauls,
    NVL(h.five_wicket_hauls, 0) AS five_wicket_hauls
FROM BowlTotals b
LEFT JOIN BowlHauls h ON b.player = h.player;

COMMENT ON TABLE VW_BOWLING_CAREER IS 'Analytical view for all-time bowling statistics';

-- -----------------------------------------------------------------------------
-- VIEW 3: VW_PLAYER_SEASON_STATS
-- Provides dual-threat (batting + bowling) metrics per player per season.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_PLAYER_SEASON_STATS AS
WITH SeasonBatting AS (
    SELECT 
        m.season_year,
        d.batsman_name AS player,
        SUM(d.batsman_runs) AS runs,
        COUNT(CASE WHEN d.wide_runs = 0 THEN 1 END) AS balls_faced,
        SUM(CASE WHEN d.batsman_runs = 4 THEN 1 ELSE 0 END) AS fours,
        SUM(CASE WHEN d.batsman_runs = 6 THEN 1 ELSE 0 END) AS sixes
    FROM FACT_DELIVERY d
    INNER JOIN DIM_MATCH m ON d.match_id = m.match_id
    GROUP BY m.season_year, d.batsman_name
),
SeasonBowling AS (
    SELECT 
        m.season_year,
        d.bowler_name AS player,
        COUNT(CASE WHEN d.wide_runs = 0 AND d.noball_runs = 0 THEN 1 END) AS legal_balls,
        SUM(d.batsman_runs + d.wide_runs + d.noball_runs) AS runs_conceded,
        COUNT(CASE 
            WHEN d.dismissal_kind IS NOT NULL 
             AND LOWER(d.dismissal_kind) NOT IN ('run out', 'retired hurt', 'retired out', 'obstructing the field') 
            THEN 1 
        END) AS wickets
    FROM FACT_DELIVERY d
    INNER JOIN DIM_MATCH m ON d.match_id = m.match_id
    GROUP BY m.season_year, d.bowler_name
),
AllPlayerSeasons AS (
    SELECT season_year, player FROM SeasonBatting
    UNION
    SELECT season_year, player FROM SeasonBowling
)
SELECT 
    aps.season_year,
    aps.player,
    NVL(sb.runs, 0) AS batting_runs,
    NVL(sb.balls_faced, 0) AS batting_balls_faced,
    ROUND((sb.runs / NULLIF(sb.balls_faced, 0)) * 100, 2) AS batting_strike_rate,
    NVL(sb.fours, 0) AS fours,
    NVL(sb.sixes, 0) AS sixes,
    NVL(sw.wickets, 0) AS bowling_wickets,
    ROUND(NVL(sw.legal_balls, 0) / 6.0, 1) AS bowling_overs,
    NVL(sw.runs_conceded, 0) AS bowling_runs_conceded,
    ROUND(sw.runs_conceded / NULLIF((sw.legal_balls / 6.0), 0), 2) AS bowling_economy
FROM AllPlayerSeasons aps
LEFT JOIN SeasonBatting sb ON aps.season_year = sb.season_year AND aps.player = sb.player
LEFT JOIN SeasonBowling sw ON aps.season_year = sw.season_year AND aps.player = sw.player;

COMMENT ON TABLE VW_PLAYER_SEASON_STATS IS 'Season-by-season batting and bowling performance per player';

-- -----------------------------------------------------------------------------
-- VIEW 4: VW_SEASON_SUMMARY
-- Macro-level season dashboard view.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_SEASON_SUMMARY AS
SELECT 
    m.season_year,
    COUNT(DISTINCT m.match_id) AS total_matches,
    s.champion_team,
    s.orange_cap_player,
    s.purple_cap_player,
    SUM(d.total_runs) AS total_runs_scored,
    COUNT(CASE 
        WHEN d.dismissal_kind IS NOT NULL 
         AND LOWER(d.dismissal_kind) NOT IN ('run out', 'retired hurt', 'retired out', 'obstructing the field') 
        THEN 1 
    END) AS total_wickets_taken,
    ROUND(SUM(d.total_runs) / COUNT(DISTINCT m.match_id), 1) AS avg_match_runs,
    ROUND(SUM(d.total_runs) / (COUNT(CASE WHEN d.wide_runs = 0 AND d.noball_runs = 0 THEN 1 END) / 6.0), 2) AS tournament_run_rate
FROM DIM_MATCH m
INNER JOIN FACT_DELIVERY d ON m.match_id = d.match_id
LEFT JOIN DIM_SEASON s ON m.season_year = s.season_year
GROUP BY m.season_year, s.champion_team, s.orange_cap_player, s.purple_cap_player;

COMMENT ON TABLE VW_SEASON_SUMMARY IS 'Macro-level tournament dashboard view across 13 seasons';

PROMPT All 4 database views created successfully!
