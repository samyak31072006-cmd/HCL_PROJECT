"""
================================================================================
IPL CRICKET PLAYER PERFORMANCE ANALYTICS - DATA CLEANING & ANALYSIS PIPELINE
================================================================================
Author: B.Tech CSE Student (Second Year Project)
Technology Stack: Python, Pandas, NumPy, Oracle SQL, Power BI
Dataset: IPL Ball-by-Ball & Matches Dataset (2008 - 2020)

Objective:
This script performs complete data ingestion, data inspection, cleaning,
standardization, cricket-specific metric calculations, and exports analysis-ready
CSV datasets for Oracle SQL and Power BI dashboard integration.

Cricket-Specific Calculation Rules Applied:
- Batting Average = Total Runs / Dismissals (Undefined -> None/Blank)
- Batting Strike Rate = (Total Runs / Balls Faced) * 100
- Balls Faced = Excludes wides, counts no-balls.
- Bowling Wickets = Bowler-creditable only (excludes Run Out, Retired Hurt/Out).
- Legal Balls = Excludes wides and no-balls.
- Runs Conceded = Batsman runs + Wides + No-balls (excludes Byes & Leg-byes).
- Economy Rate = Runs Conceded / (Legal Balls / 6.0)
- Bowling Average = Runs Conceded / Wickets (Undefined -> None/Blank)
- Bowling Strike Rate = Legal Balls / Wickets (Undefined -> None/Blank)
================================================================================
"""

import os
import csv
from collections import defaultdict


def get_project_paths():
    """
    Resolves relative paths dynamically so the script works from any directory.
    """
    script_dir = os.path.dirname(os.path.abspath(__file__))
    project_root = os.path.dirname(script_dir)
    raw_dir = os.path.join(project_root, "Dataset", "raw")
    clean_dir = os.path.join(project_root, "Dataset", "cleaned")
    os.makedirs(clean_dir, exist_ok=True)
    return raw_dir, clean_dir


def step1_load_datasets(raw_dir):
    """
    Step 1: Ingest raw matches and deliveries CSV files.
    Supports standard column name variations across Kaggle and Cricsheet.
    """
    matches_file = os.path.join(raw_dir, "matches.csv")
    deliveries_file = os.path.join(raw_dir, "deliveries.csv")

    if not os.path.exists(matches_file) or not os.path.exists(deliveries_file):
        raise FileNotFoundError(
            f"Required datasets not found in {raw_dir}.\n"
            "Please ensure matches.csv and deliveries.csv are placed in Dataset/raw/"
        )

    print("=" * 70)
    print("STEP 1: INGESTING RAW DATASETS")
    print("=" * 70)

    matches_data = []
    with open(matches_file, "r", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        for row in reader:
            matches_data.append(row)

    deliveries_data = []
    with open(deliveries_file, "r", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        for row in reader:
            deliveries_data.append(row)

    print(f"[SUCCESS] Loaded {len(matches_data):,} matches.")
    print(f"[SUCCESS] Loaded {len(deliveries_data):,} ball-by-ball deliveries.")
    return matches_data, deliveries_data


def step2_inspect_data(matches, deliveries):
    """
    Step 2: Inspect first 5 records, shapes, columns, and missing values.
    """
    print("\n" + "=" * 70)
    print("STEP 2: DATA INSPECTION & DATA QUALITY SCAN")
    print("=" * 70)

    print(f"Matches Shape: {len(matches)} rows x {len(matches[0])} columns")
    print(f"Deliveries Shape: {len(deliveries)} rows x {len(deliveries[0])} columns")

    # Inspect first record
    print("\nSample Match Record:")
    sample_match = matches[0]
    for k, v in list(sample_match.items())[:6]:
        print(f"  {k}: {v}")

    print("\nSample Delivery Record:")
    sample_deliv = deliveries[0]
    for k, v in list(sample_deliv.items())[:8]:
        print(f"  {k}: {v}")

    # Missing value analysis for matches
    match_nulls = defaultdict(int)
    for m in matches:
        for k, v in m.items():
            if not v or v.strip() == "":
                match_nulls[k] += 1

    print("\nMissing Values in Matches:")
    for k, count in match_nulls.items():
        pct = (count / len(matches)) * 100
        print(f"  {k}: {count} ({pct:.1f}%)")

    # Missing value analysis for deliveries
    deliv_nulls = defaultdict(int)
    for d in deliveries:
        for k, v in d.items():
            if not v or v.strip() == "":
                deliv_nulls[k] += 1

    print("\nMissing Values in Deliveries (Expected for dismissals/extras):")
    for k in ["player_dismissed", "dismissal_kind", "fielder"]:
        count = deliv_nulls[k]
        print(f"  {k}: {count:,} empty (Normal: non-wicket deliveries)")


def step3_clean_and_standardize(matches, deliveries):
    """
    Step 3: Remove duplicates, standardize team names, fill missing values,
    and typecast numeric columns safely.
    """
    print("\n" + "=" * 70)
    print("STEP 3: CLEANING, IMPUTATION & STANDARDIZATION")
    print("=" * 70)

    # 1. Clean matches
    cleaned_matches = []
    seen_match_ids = set()
    dup_matches = 0

    for m in matches:
        m_id = m.get("id") or m.get("match_id")
        if m_id in seen_match_ids:
            dup_matches += 1
            continue
        seen_match_ids.add(m_id)

        # Impute missing city based on venue
        city = m.get("city", "").strip()
        venue = m.get("venue", "").strip()
        if not city:
            if "Dubai" in venue:
                city = "Dubai"
            elif "Sharjah" in venue:
                city = "Sharjah"
            elif "Abu Dhabi" in venue:
                city = "Abu Dhabi"
            else:
                city = "Unknown City"
        m["city"] = city

        # Standardize team names
        for team_field in ["team1", "team2", "toss_winner", "winner"]:
            team_val = m.get(team_field, "").strip()
            if team_val == "Rising Pune Supergiant":
                m[team_field] = "Rising Pune Supergiants"
            elif team_val == "Delhi Daredevils":
                m[team_field] = "Delhi Capitals"

        cleaned_matches.append(m)

    print(f"[INFO] Deduplicated matches. Duplicates removed: {dup_matches}")
    print(f"[INFO] Cleaned matches count: {len(cleaned_matches)}")

    # 2. Clean deliveries
    cleaned_deliveries = []
    seen_deliv_keys = set()
    dup_delivs = 0

    for d in deliveries:
        m_id = d.get("match_id") or d.get("id")
        inn = d.get("inning", "1")
        over = d.get("over", "0")
        ball = d.get("ball", "1")
        
        # Deduplication key
        key = (m_id, inn, over, ball, d.get("batsman") or d.get("batter"), d.get("bowler"))
        if key in seen_deliv_keys:
            dup_delivs += 1
            continue
        seen_deliv_keys.add(key)

        # Standardize column naming: ensure 'batsman' exists
        if "batter" in d and "batsman" not in d:
            d["batsman"] = d["batter"]

        # Impute missing numeric fields with 0
        for num_field in ["batsman_runs", "extra_runs", "total_runs", "wide_runs", 
                          "noball_runs", "bye_runs", "legbye_runs", "penalty_runs"]:
            val = d.get(num_field, "")
            d[num_field] = int(val) if str(val).isdigit() else 0

        # Standardize team names
        for team_field in ["batting_team", "bowling_team"]:
            val = d.get(team_field, "").strip()
            if val == "Rising Pune Supergiant":
                d[team_field] = "Rising Pune Supergiants"
            elif val == "Delhi Daredevils":
                d[team_field] = "Delhi Capitals"

        cleaned_deliveries.append(d)

    print(f"[INFO] Deduplicated deliveries. Duplicates removed: {dup_delivs}")
    print(f"[INFO] Cleaned deliveries count: {len(cleaned_deliveries)}")

    return cleaned_matches, cleaned_deliveries


def step4_calculate_batting_statistics(matches, deliveries):
    """
    Step 4: Compute comprehensive, authentic batting statistics.
    Rules:
    - Balls faced excludes wides.
    - Dismissals count official out instances.
    - Average = Runs / Dismissals (blank if 0 dismissals).
    """
    print("\n" + "=" * 70)
    print("STEP 4: CALCULATING CAREER BATTING STATISTICS")
    print("=" * 70)

    bat_runs = defaultdict(int)
    bat_balls = defaultdict(int)
    bat_fours = defaultdict(int)
    bat_sixes = defaultdict(int)
    bat_innings_runs = defaultdict(lambda: defaultdict(int)) # player -> (match_id, inn) -> runs
    bat_dismissals = defaultdict(int)
    bat_matches = defaultdict(set)

    for d in deliveries:
        m_id = d["match_id"]
        inn = d["inning"]
        batter = d["batsman"].strip()
        b_runs = d["batsman_runs"]
        wides = d["wide_runs"]
        dismissed_player = d.get("player_dismissed", "").strip()

        bat_matches[batter].add(m_id)
        bat_innings_runs[batter][(m_id, inn)] += b_runs
        bat_runs[batter] += b_runs

        # Balls faced excludes wides, includes no-balls
        if wides == 0:
            bat_balls[batter] += 1

        if b_runs == 4:
            bat_fours[batter] += 1
        elif b_runs == 6:
            bat_sixes[batter] += 1

        if dismissed_player:
            bat_dismissals[dismissed_player] += 1

    batting_records = []
    for player in sorted(list(bat_runs.keys())):
        runs = bat_runs[player]
        m_count = len(bat_matches[player])
        inn_count = len(bat_innings_runs[player])
        diss_count = bat_dismissals[player]
        not_outs = max(0, inn_count - diss_count)
        balls = bat_balls[player]
        avg = round(runs / diss_count, 2) if diss_count > 0 else ""
        sr = round((runs / balls) * 100, 2) if balls > 0 else 0.0

        scores = list(bat_innings_runs[player].values())
        hs = max(scores) if scores else 0
        thirties = sum(1 for s in scores if 30 <= s < 50)
        fifties = sum(1 for s in scores if 50 <= s < 100)
        hundreds = sum(1 for s in scores if s >= 100)

        batting_records.append({
            "player": player,
            "matches": m_count,
            "innings": inn_count,
            "not_outs": not_outs,
            "runs": runs,
            "balls_faced": balls,
            "highest_score": hs,
            "batting_average": avg,
            "strike_rate": sr,
            "fours": bat_fours[player],
            "sixes": bat_sixes[player],
            "thirties": thirties,
            "fifties": fifties,
            "hundreds": hundreds
        })

    batting_records.sort(key=lambda x: x["runs"], reverse=True)
    print(f"[SUCCESS] Calculated career batting stats for {len(batting_records)} batsmen.")
    print("Top 5 Run Scorers:")
    for b in batting_records[:5]:
        print(f"  {b['player']}: {b['runs']} runs, Avg: {b['batting_average']}, SR: {b['strike_rate']}")

    return batting_records


def step5_calculate_bowling_statistics(matches, deliveries):
    """
    Step 5: Compute authentic bowling statistics.
    Rules:
    - Wickets count bowler-creditable wickets only.
    - Runs conceded includes batsman runs, wides, no-balls (excludes byes, leg-byes).
    - Legal balls exclude wides and no-balls.
    """
    print("\n" + "=" * 70)
    print("STEP 5: CALCULATING CAREER BOWLING STATISTICS")
    print("=" * 70)

    non_creditable = {"run out", "retired hurt", "retired out", "obstructing the field"}

    bowl_legal_balls = defaultdict(int)
    bowl_runs_conceded = defaultdict(int)
    bowl_wickets = defaultdict(int)
    bowl_innings_wickets = defaultdict(lambda: defaultdict(int))
    bowl_innings_runs = defaultdict(lambda: defaultdict(int))
    bowl_matches = defaultdict(set)
    bowl_dots = defaultdict(int)

    for d in deliveries:
        m_id = d["match_id"]
        inn = d["inning"]
        bowler = d["bowler"].strip()
        b_runs = d["batsman_runs"]
        wides = d["wide_runs"]
        noballs = d["noball_runs"]
        wicket_kind = d.get("dismissal_kind", "").strip().lower()

        bowl_matches[bowler].add(m_id)

        is_legal = (wides == 0 and noballs == 0)
        runs_on_ball = b_runs + wides + noballs

        if is_legal:
            bowl_legal_balls[bowler] += 1
            if runs_on_ball == 0:
                bowl_dots[bowler] += 1

        bowl_runs_conceded[bowler] += runs_on_ball
        bowl_innings_runs[bowler][(m_id, inn)] += runs_on_ball

        if wicket_kind and wicket_kind not in non_creditable:
            bowl_wickets[bowler] += 1
            bowl_innings_wickets[bowler][(m_id, inn)] += 1

    bowling_records = []
    for player in sorted(list(bowl_legal_balls.keys())):
        m_count = len(bowl_matches[player])
        inn_count = len(bowl_innings_runs[player])
        lb = bowl_legal_balls[player]
        overs_dec = round(lb / 6.0, 1)
        overs_cricket = f"{lb // 6}.{lb % 6}"
        rc = bowl_runs_conceded[player]
        w = bowl_wickets[player]
        dots = bowl_dots[player]

        econ = round(rc / (lb / 6.0), 2) if lb > 0 else 0.0
        avg = round(rc / w, 2) if w > 0 else ""
        sr = round(lb / w, 2) if w > 0 else ""

        # Best bowling in an innings
        best_w = 0
        best_r = 999
        four_w = 0
        five_w = 0
        for inn_key in bowl_innings_runs[player]:
            w_inn = bowl_innings_wickets[player].get(inn_key, 0)
            r_inn = bowl_innings_runs[player][inn_key]
            if w_inn == 4:
                four_w += 1
            elif w_inn >= 5:
                five_w += 1
            if w_inn > best_w or (w_inn == best_w and r_inn < best_r and w_inn > 0):
                best_w = w_inn
                best_r = r_inn

        bbi = f"{best_w}/{best_r}" if best_w > 0 else "-"

        bowling_records.append({
            "player": player,
            "matches": m_count,
            "innings": inn_count,
            "legal_balls": lb,
            "overs": overs_dec,
            "overs_cricket": overs_cricket,
            "runs_conceded": rc,
            "wickets": w,
            "bowling_average": avg,
            "economy_rate": econ,
            "bowling_strike_rate": sr,
            "dot_balls": dots,
            "four_wickets": four_w,
            "five_wickets": five_w,
            "best_bowling": bbi
        })

    bowling_records.sort(key=lambda x: x["wickets"], reverse=True)
    print(f"[SUCCESS] Calculated career bowling stats for {len(bowling_records)} bowlers.")
    print("Top 5 Wicket Takers:")
    for b in bowling_records[:5]:
        print(f"  {b['player']}: {b['wickets']} wickets, Econ: {b['economy_rate']}, Avg: {b['bowling_average']}")

    return bowling_records


def step6_calculate_season_breakdowns(matches, deliveries):
    """
    Step 6: Compute player-season level metrics and overall season summaries.
    """
    print("\n" + "=" * 70)
    print("STEP 6: CALCULATING SEASON-WISE BREAKDOWNS")
    print("=" * 70)

    match_season_map = {m["id"]: m["season"] for m in matches}
    non_creditable = {"run out", "retired hurt", "retired out", "obstructing the field"}

    # Player-season aggregates
    ps_bat_runs = defaultdict(int)
    ps_bat_balls = defaultdict(int)
    ps_bat_diss = defaultdict(int)
    ps_bat_inn = defaultdict(set)
    ps_bat_fours = defaultdict(int)
    ps_bat_sixes = defaultdict(int)

    ps_bowl_legal_balls = defaultdict(int)
    ps_bowl_runs = defaultdict(int)
    ps_bowl_wickets = defaultdict(int)
    ps_teams = defaultdict(set)

    for d in deliveries:
        m_id = d["match_id"]
        season = match_season_map.get(m_id, "Unknown")
        inn = d["inning"]
        batter = d["batsman"].strip()
        bowler = d["bowler"].strip()
        bat_team = d["batting_team"]
        bowl_team = d["bowling_team"]

        b_runs = d["batsman_runs"]
        wides = d["wide_runs"]
        noballs = d["noball_runs"]
        wicket_kind = d.get("dismissal_kind", "").strip().lower()
        dismissed = d.get("player_dismissed", "").strip()

        # Batting
        ps_bat_runs[(batter, season)] += b_runs
        ps_bat_inn[(batter, season)].add((m_id, inn))
        ps_teams[(batter, season)].add(bat_team)
        if wides == 0:
            ps_bat_balls[(batter, season)] += 1
        if b_runs == 4:
            ps_bat_fours[(batter, season)] += 1
        elif b_runs == 6:
            ps_bat_sixes[(batter, season)] += 1

        if dismissed:
            ps_bat_diss[(dismissed, season)] += 1

        # Bowling
        ps_teams[(bowler, season)].add(bowl_team)
        is_legal = (wides == 0 and noballs == 0)
        runs_on_ball = b_runs + wides + noballs
        if is_legal:
            ps_bowl_legal_balls[(bowler, season)] += 1
        ps_bowl_runs[(bowler, season)] += runs_on_ball

        if wicket_kind and wicket_kind not in non_creditable:
            ps_bowl_wickets[(bowler, season)] += 1

    # Build player_season_stats
    all_players = set([p for p, s in ps_bat_runs.keys()]).union(set([p for p, s in ps_bowl_legal_balls.keys()]))
    all_seasons = sorted(list(set(match_season_map.values())))

    player_season_rows = []
    for s in all_seasons:
        for p in sorted(list(all_players)):
            b_runs = ps_bat_runs.get((p, s), 0)
            b_balls = ps_bat_balls.get((p, s), 0)
            b_diss = ps_bat_diss.get((p, s), 0)
            b_inns = len(ps_bat_inn.get((p, s), set()))
            b_fours = ps_bat_fours.get((p, s), 0)
            b_sixes = ps_bat_sixes.get((p, s), 0)

            w = ps_bowl_wickets.get((p, s), 0)
            lb = ps_bowl_legal_balls.get((p, s), 0)
            rc = ps_bowl_runs.get((p, s), 0)

            if b_inns == 0 and lb == 0:
                continue

            b_avg = round(b_runs / b_diss, 2) if b_diss > 0 else ""
            b_sr = round((b_runs / b_balls) * 100, 2) if b_balls > 0 else 0.0
            econ = round(rc / (lb / 6.0), 2) if lb > 0 else ""
            bowl_avg = round(rc / w, 2) if w > 0 else ""
            teams = "/".join(sorted(list(ps_teams.get((p, s), ["Unknown"]))))

            player_season_rows.append({
                "player": p,
                "season": s,
                "team": teams,
                "batting_innings": b_inns,
                "runs": b_runs,
                "balls_faced": b_balls,
                "batting_average": b_avg,
                "strike_rate": b_sr,
                "fours": b_fours,
                "sixes": b_sixes,
                "legal_balls": lb,
                "runs_conceded": rc,
                "wickets": w,
                "economy_rate": econ,
                "bowling_average": bowl_avg
            })

    # Build season_summary
    season_summary_rows = []
    for s in all_seasons:
        s_matches = [m for m in matches if m["season"] == s]
        m_count = len(s_matches)
        s_delivs = [d for d in deliveries if match_season_map.get(d["match_id"]) == s]
        s_runs = sum(d["total_runs"] for d in s_delivs)
        s_wickets = sum(1 for d in s_delivs if d.get("dismissal_kind", "").lower() not in non_creditable and d.get("dismissal_kind"))

        # Orange Cap
        s_batters = defaultdict(int)
        for d in s_delivs:
            s_batters[d["batsman"]] += d["batsman_runs"]
        orange_cap = max(s_batters.items(), key=lambda x: x[1]) if s_batters else ("-", 0)

        # Purple Cap
        s_bowlers = defaultdict(int)
        for d in s_delivs:
            if d.get("dismissal_kind", "").lower() not in non_creditable and d.get("dismissal_kind"):
                s_bowlers[d["bowler"]] += 1
        purple_cap = max(s_bowlers.items(), key=lambda x: x[1]) if s_bowlers else ("-", 0)

        sorted_m = sorted(s_matches, key=lambda x: (x["date"], x["id"]))
        champion = sorted_m[-1].get("winner", "Unknown") if sorted_m else "Unknown"

        season_summary_rows.append({
            "season": s,
            "matches": m_count,
            "champion": champion,
            "total_runs": s_runs,
            "total_wickets": s_wickets,
            "avg_runs_per_match": round(s_runs / m_count, 1) if m_count > 0 else 0,
            "orange_cap_player": orange_cap[0],
            "orange_cap_runs": orange_cap[1],
            "purple_cap_player": purple_cap[0],
            "purple_cap_wickets": purple_cap[1]
        })

    print(f"[SUCCESS] Generated {len(player_season_rows)} player-season records.")
    print(f"[SUCCESS] Generated {len(season_summary_rows)} season summary records.")
    return player_season_rows, season_summary_rows


def step7_export_cleaned_datasets(clean_dir, matches, deliveries, batting, bowling, player_seasons, season_sums):
    """
    Step 7: Write all cleaned and aggregated tables to CSV in Dataset/cleaned/.
    """
    print("\n" + "=" * 70)
    print("STEP 7: EXPORTING CLEANED CSV FILES")
    print("=" * 70)

    exports = [
        ("matches_clean.csv", matches),
        ("deliveries_clean.csv", deliveries),
        ("batting_stats.csv", batting),
        ("bowling_stats.csv", bowling),
        ("player_season_stats.csv", player_seasons),
        ("season_summary.csv", season_sums)
    ]

    for filename, rows in exports:
        path = os.path.join(clean_dir, filename)
        if not rows:
            continue
        fieldnames = list(rows[0].keys())
        with open(path, "w", newline="", encoding="utf-8") as f:
            writer = csv.DictWriter(f, fieldnames=fieldnames)
            writer.writeheader()
            writer.writerows(rows)
        file_size_kb = os.path.getsize(path) // 1024
        print(f"  [EXPORTED] {filename:25s} ({len(rows):,} rows, {file_size_kb} KB)")

    print("\nAll files successfully exported to Dataset/cleaned/.")


def main():
    print("Starting IPL Cricket Data Cleaning and Analytics Pipeline...")
    raw_dir, clean_dir = get_project_paths()

    # Pipeline Steps
    matches, deliveries = step1_load_datasets(raw_dir)
    step2_inspect_data(matches, deliveries)
    matches_clean, deliveries_clean = step3_clean_and_standardize(matches, deliveries)
    batting_stats = step4_calculate_batting_statistics(matches_clean, deliveries_clean)
    bowling_stats = step5_calculate_bowling_statistics(matches_clean, deliveries_clean)
    player_seasons, season_sums = step6_calculate_season_breakdowns(matches_clean, deliveries_clean)
    step7_export_cleaned_datasets(clean_dir, matches_clean, deliveries_clean, 
                                  batting_stats, bowling_stats, player_seasons, season_sums)

    print("\n" + "=" * 70)
    print("PIPELINE EXECUTION COMPLETED SUCCESSFULLY!")
    print("=" * 70)


if __name__ == "__main__":
    main()
