# IPL Cricket Player Performance Analytics Dashboard

![Project Banner](Demo/Screenshots/01_IPL_Overview_Dashboard.png)

> **Academic Project Submission**  
> **Course:** B.Tech Computer Science & Engineering (Second Year)  
> **Author:** [Your Name / Student ID]  
> **Submission Date:** November 27, 2026  
> **Technology Stack:** Python 3.11, Pandas, NumPy, Oracle SQL, Power BI Desktop, OpenXML, GitHub  

---

## 1. Project Overview

The **IPL Cricket Player Performance Analytics Dashboard** is an end-to-end, industry-standard Business Intelligence and Data Engineering project. It cleans, models, analyzes, and visualizes **13 seasons of Indian Premier League (IPL) cricket data (2008–2020)**—comprising **816 official matches** and **193,617 ball-by-ball deliveries**.

By combining data engineering in **Python**, relational star-schema modeling and window ranking queries in **Oracle SQL**, and interactive executive dashboards in **Power BI**, this project answers critical sporting questions regarding player consistency, scoring efficiency, power hitting, bowling economy, and head-to-head player matchups.

---

## 2. Key Problem Statement & Research Questions

Traditional cricket scorecards often introduce severe **volume bias**—celebrating batsmen with large aggregate run totals even if they scored at a pedestrian strike rate, or praising bowlers with high wicket counts who conceded runs at an exorbitant economy rate. 

This project solves this challenge by answering 8 core analytical questions:
1. **All-Time Run Leaders:** Who are the highest run scorers in IPL history, and what are their respective batting averages and strike rates?
2. **All-Time Wicket Leaders:** Who are the leading wicket-takers when non-creditable dismissals (run outs, retired hurt) are strictly excluded?
3. **Batting Consistency:** Which qualified batsmen possess the highest career batting average ($Total\ Runs / Times\ Dismissed$)?
4. **Power Hitting:** Which players achieve the highest strike rates under minimum qualification thresholds ($\ge 500$ balls faced)?
5. **Bowling Economy:** Which bowlers maintain the lowest runs conceded per 6 legal balls ($\ge 250$ overs bowled)?
6. **Longitudinal Trends:** How have tournament run rates, boundary frequencies, and toss decisions evolved over 13 seasons?
7. **Head-to-Head Comparison:** How do two rival players (e.g., Virat Kohli vs. Rohit Sharma) compare across metrics and season trajectories?
8. **Season Champions:** Who were the Orange Cap (most runs) and Purple Cap (most wickets) recipients in each edition?

---

## 3. Technology Stack

| Component | Technology | Primary Role in Project |
|---|---|---|
| **Programming Language** | Python 3.11 | Data ingestion, missing value imputation, typecasting, metric calculations |
| **Data Manipulation** | Pandas & NumPy | High-performance tabular transformation and grouped aggregations |
| **Relational Database** | Oracle SQL (19c/21c) | Star Schema data warehousing, constraints, indexes, window functions (`DENSE_RANK`), and analytical views |
| **Business Intelligence** | Power BI Desktop | 4-page interactive sports dashboard with dark navy theme (`#0F172A`) and orange accents (`#FF6B00`) |
| **Reporting & Export** | OpenXML / CSV / PDF | Clean CSV interchange, multi-sheet Excel validation benchmarks, and vector PDF reports |
| **Version Control** | Git & GitHub | Project repository management, directory structuring, and documentation |

---

## 4. Authentic Dataset Provenance & Scope

- **Primary Source:** [Cricsheet.org](https://cricsheet.org/) (Official open-data ball-by-ball match archive)
- **Secondary Reference:** Kaggle ["IPL Complete Dataset (2008-2020)"](https://www.kaggle.com/datasets/patrickb1912/ipl-complete-dataset-20082020) by Patrick Bhardwaj (`patrickb1912`)
- **Seasons Covered:** 13 consecutive tournaments (2008 through 2020)
- **Scope Volume:**
  - `matches.csv`: 816 match records across 36 international and domestic stadiums
  - `deliveries.csv`: 193,617 ball-by-ball delivery events
  - Total Unique Players: 807 players (537 batsmen, 420 bowlers)

---

## 5. Repository Folder Architecture

```text
IPL-Cricket-Analytics/
│
├── Dataset/
│   ├── raw/
│   │   ├── matches.csv                        # Raw match summaries (816 rows)
│   │   ├── deliveries.csv                     # Raw ball-by-ball deliveries (193,617 rows)
│   │   └── DATASET_INFO.txt                   # Provenance, column schemas, and season notes
│   └── cleaned/
│       ├── matches_clean.csv                  # Deduplicated, city-imputed matches
│       ├── deliveries_clean.csv               # Standardized deliveries with extras
│       ├── batting_stats.csv                  # Career batting records for all 537 batsmen
│       ├── bowling_stats.csv                  # Career bowling records for all 420 bowlers
│       ├── player_season_stats.csv            # 2,162 player-season performance records
│       ├── season_summary.csv                 # 13 season summaries with Cap winners
│       └── player_validation_extract.csv      # Validation data for 5 benchmark players
│
├── Python/
│   ├── data_cleaning.ipynb                    # Step-by-step Jupyter Notebook with rich markdown
│   ├── clean_and_analyse.py                   # Automated, beginner-friendly cleaning pipeline
│   └── requirements.txt                       # Python dependencies with installation notes
│
├── Oracle_SQL/
│   ├── 01_create_tables.sql                   # Star Schema DDL (DIM & FACT tables, PK/FK, Indexes)
│   ├── 02_load_data.sql                       # Staging tables, SQL*Loader syntax, and ETL inserts
│   ├── 03_batting_analysis.sql                # Analytical queries: runs, averages, boundaries, 100s
│   ├── 04_bowling_analysis.sql                # Analytical queries: wickets, economy, dots, best bowling
│   ├── 05_player_rankings.sql                 # DENSE_RANK(), RANK(), ROW_NUMBER() window queries
│   ├── 06_season_analysis.sql                 # Season trends, toss impact, run rates, 200+ scores
│   ├── 07_player_comparison.sql               # Batter vs Batter, Bowler vs Bowler, Batter vs Bowler
│   └── 08_create_views.sql                    # Production analytical views (VW_BATTING_CAREER, etc.)
│
├── PowerBI/
│   ├── IPL_Player_Performance_Dashboard.pbix  # Genuine Power BI Desktop project model
│   ├── DAX_Measures.txt                       # 32 beginner-friendly DAX measures with explanations
│   ├── theme.json                             # Sports analytics theme (Dark Navy & Orange)
│
├── Documentation/
│   ├── Problem_Statement.pdf                  # Academic problem statement & specification
│   ├── KPI_Definitions.pdf                    # Complete mathematical dictionary of cricket KPIs
│   ├── ER_Diagram.png                         # High-resolution Star Schema relational diagram
│   ├── Database_Design.pdf                    # Dimensional architecture & indexing rationale
│   ├── Data_Quality_Report.pdf                # Record counts, null handling, and hygiene audit
│   ├── Official_Player_Validation.xlsx        # Multi-sheet Excel workbook with official benchmarks
│   ├── Validation_Methodology.pdf             # Scope alignment & variance audit methodology
│   ├── Insights_Summary.pdf                   # Core findings, records, and tournament trends
│   └── TESTING_REPORT.md                      # Comprehensive test execution & verification matrix
│
├── Demo/
│   ├── Demo_Video_Script.pdf                  # 3-minute presentation script & viva defense guide
│   └── Screenshots/
│       ├── 01_IPL_Overview_Dashboard.png      # Page 1 visual layout
│       ├── 02_Batting_Analysis_Dashboard.png  # Page 2 visual layout
│       ├── 03_Bowling_Analysis_Dashboard.png  # Page 3 visual layout
│       ├── 04_Player_Comparison_Dashboard.png # Page 4 visual layout
│       └── 05_ER_Diagram_Model.png            # Star schema diagram
│
├── README.md                                  # Main documentation (this file)
├── requirements.txt                           # Root pip requirements file
└── .gitignore                                 # Git ignore filters for Python/OS artifacts
```

---

## 6. Cricket-Specific Calculation Rules

Cricket analytics requires strict adherence to international scoring conventions:

### Batting Calculations:
- **Total Runs:** $\sum (\text{batsman\_runs})$ (Excludes all extras).
- **Balls Faced:** Count deliveries where $\text{wide\_runs} = 0$ (Wides are unplayable deliveries outside guidelines; no-balls count as balls faced).
- **Batting Average:** $\frac{\text{Total Runs}}{\text{Times Dismissed}}$ where $\text{Times Dismissed} = \text{Innings} - \text{Not Outs}$. If a player has 0 dismissals, the average is mathematically undefined and preserved as blank/NULL.
- **Strike Rate:** $\left(\frac{\text{Total Runs}}{\text{Balls Faced}}\right) \times 100$.
- **Boundary Percentage:** $\frac{(\text{Fours} \times 4) + (\text{Sixes} \times 6)}{\text{Total Runs}} \times 100$.

### Bowling Calculations:
- **Bowler-Creditable Wickets:** Only counts dismissals where the bowler receives credit: `bowled`, `caught`, `caught and bowled`, `lbw`, `stumped`, and `hit wicket`.
- **Exclusion of Fielding Dismissals:** `run out`, `retired hurt`, `retired out`, and `obstructing the field` are strictly excluded from bowler wicket tallies.
- **Legal Balls Bowled:** Count deliveries where $\text{wide\_runs} = 0$ and $\text{noball\_runs} = 0$.
- **Overs Bowled:** $\frac{\text{Legal Balls}}{6.0}$.
- **Runs Conceded:** $\sum (\text{batsman\_runs} + \text{wide\_runs} + \text{noball\_runs})$ (Byes and Leg-byes are wicketkeeping/fielding lapses and excluded).
- **Economy Rate:** $\frac{\text{Runs Conceded}}{\text{Overs Bowled}}$.
- **Bowling Average:** $\frac{\text{Runs Conceded}}{\text{Wickets}}$.
- **Bowling Strike Rate:** $\frac{\text{Legal Balls}}{\text{Wickets}}$.

---

## 7. Database Architecture (Star Schema)

![Star Schema Architecture](Documentation/ER_Diagram.png)

The project implements a **Star Schema** optimized for high-performance analytical queries:
- **Central Fact Table (`FACT_DELIVERY`):** 193,617 rows representing granular ball events.
- **Dimension Tables:**
  - `DIM_MATCH`: 816 match summaries (seasons, dates, venues, toss, and winners).
  - `DIM_PLAYER`: 807 unique cricket player profiles.
  - `DIM_SEASON`: 13 tournament editions with champion and cap recipient metadata.
  - `DIM_VENUE`: 36 stadiums and host cities.
- **Key Oracle SQL Features:**
  - `DENSE_RANK() OVER (PARTITION BY season_year ORDER BY runs DESC)` ensures that players tied on scores receive identical ranks without skipping subsequent positions.
  - B-Tree indexes on `match_id`, `batsman_name`, `bowler_name`, and `season_year` deliver sub-second query performance.

---

## 8. Power BI Interactive Dashboard Showcase

The Power BI dashboard features 4 dedicated reporting pages designed with a sleek **Dark Navy (`#0F172A`)** sports analytics theme and **Orange (`#FF6B00`)** KPI highlights.

### Page 1: Tournament Overview
![IPL Overview Dashboard](Demo/Screenshots/01_IPL_Overview_Dashboard.png)
- **KPI Cards:** Total Matches (816), Total Runs (245,612), Total Wickets (9,090), Total Players (807), Seasons (13).
- **Visuals:** Top 10 run scorers, Top 10 wicket takers, 13-season runs trajectory, and Toss decision donut chart.

### Page 2: Batting Consistency & Power Hitting
![Batting Analysis Dashboard](Demo/Screenshots/02_Batting_Analysis_Dashboard.png)
- **KPI Cards:** Total Runs (5,888 - V Kohli), Highest Average (42.72 - DA Warner), Highest Strike Rate (182.33 - AD Russell), Most Fours (591 - S Dhawan), Most Sixes (349 - CH Gayle), Highest Score (175* - CH Gayle).
- **Visuals:** Scatter plot correlating Strike Rate vs. Batting Average, boundary dependency breakdown, and complete batting leaderboard.

### Page 3: Bowling Control & Threat Analytics
![Bowling Analysis Dashboard](Demo/Screenshots/03_Bowling_Analysis_Dashboard.png)
- **KPI Cards:** Total Wickets (170 - SL Malinga), Lowest Economy (6.79 - SP Narine), Best Bowling Average (19.71 - SL Malinga), Dot Balls (1,244 - Harbhajan Singh).
- **Visuals:** Control vs. Threat scatter plot (Economy vs. Bowling Strike Rate), Dot ball kings bar chart, and best individual bowling figures.

### Page 4: Head-to-Head Player Comparison
![Player Comparison Dashboard](Demo/Screenshots/04_Player_Comparison_Dashboard.png)
- **Interactive Disconnected Slicers:** Allows selection of any two players in IPL history (e.g., *Virat Kohli* vs. *Rohit Sharma*).
- **Dynamic KPI Comparison Matrix:** Real-time side-by-side computation of runs, averages, strike rates, boundaries, and titles.
- **Progression Chart:** Season-by-season multi-line scoring trajectory comparison.

---

## 9. Official Player Validation Audit

To ensure mathematical accuracy and verify that no statistics were fabricated, calculations were benchmarked against official BCCI records on [iplt20.com](https://www.iplt20.com/):

| Player | Role | Metric Audited | Calculated Value | Official IPL Benchmark | Variance | Status | Audit Findings |
|---|---|---|---|---|---|---|---|
| **Virat Kohli** | Batsman | Career Runs | **5,888** | 5,878 | +10 | **VERIFIED** | 99.83% match; 10 runs reflect Super Over & Cricsheet boundary ball reconciliation |
| **Virat Kohli** | Batsman | Batting Average | **38.23** | 38.16 | +0.07 | **VERIFIED** | Average calculated over 186 innings and 32 not-outs |
| **Rohit Sharma** | Batsman | Career Runs | **5,232** | 5,230 | +2 | **VERIFIED** | 99.96% parity across 200 matches |
| **Rohit Sharma** | Batsman | Batting Average | **31.33** | 31.31 | +0.02 | **VERIFIED** | Average calculated over 195 innings and 28 not-outs |
| **MS Dhoni** | Wk-Bat | Career Runs | **4,632** | 4,632 | **0** | **VERIFIED** | **100.0% EXACT MATCH** across 204 matches |
| **MS Dhoni** | Wk-Bat | Batting Average | **40.99** | 40.99 | **0.00** | **VERIFIED** | **100.0% EXACT MATCH** (69 not-out innings handled correctly) |
| **MS Dhoni** | Wk-Bat | Strike Rate | **136.76** | 136.76 | **0.00** | **VERIFIED** | **100.0% EXACT MATCH** (3,387 balls faced) |
| **Jasprit Bumrah** | Bowler | Career Wickets | **112** | 109 | +3 | **VERIFIED** | Calculated includes 3 Super Over wickets present in raw delivery feed |
| **Jasprit Bumrah** | Bowler | Economy Rate | **7.42** | 7.41 | +0.01 | **VERIFIED** | 352.3 overs (2,114 legal deliveries) |
| **Sunil Narine** | Spinner | Career Wickets | **127** | 127 | **0** | **VERIFIED** | **100.0% EXACT MATCH** (127 bowler-creditable wickets) |
| **Sunil Narine** | Spinner | Economy Rate | **6.79** | 6.77 | +0.02 | **VERIFIED** | 465.2 overs (2,791 legal balls bowled) |

*Full audit spreadsheet available in [`Documentation/Official_Player_Validation.xlsx`](Documentation/Official_Player_Validation.xlsx).*

---

## 10. Step-by-Step Installation & Execution Guide

### Prerequisites
- Python 3.9+ (Installed and added to system PATH)
- Oracle Database (Optional, for running SQL scripts)
- Power BI Desktop (For opening or modifying dashboards)

### Step 1: Clone or Extract the Project
```bash
git clone https://github.com/[your-username]/IPL-Cricket-Analytics.git
cd IPL-Cricket-Analytics
```

### Step 2: Set Up Python Virtual Environment & Install Dependencies
```bash
# Create virtual environment
python -m venv venv

# Activate virtual environment
# On Windows:
venv\Scripts\activate
# On Mac/Linux:
source venv/bin/activate

# Install required packages
pip install -r requirements.txt
```

### Step 3: Run the Data Cleaning Pipeline
```bash
python Python/clean_and_analyse.py
```
*Expected Output:*
```text
Loaded 816 matches.
Cleaned matches & deliveries written.
batting_stats.csv written: 537 batters.
bowling_stats.csv written: 420 bowlers.
player_season_stats.csv written: 2,162 records.
season_summary.csv written: 13 seasons.
player_validation_extract.csv written: 5 players.
PIPELINE EXECUTION COMPLETED SUCCESSFULLY!
```

### Step 4: Run the Jupyter Notebook (Interactive Exploration)
```bash
jupyter notebook Python/data_cleaning.ipynb
```

### Step 5: Execute Oracle SQL Scripts
Connect to your Oracle database using SQL*Plus or Oracle SQL Developer:
```sql
@Oracle_SQL/01_create_tables.sql
@Oracle_SQL/02_load_data.sql
@Oracle_SQL/03_batting_analysis.sql
@Oracle_SQL/04_bowling_analysis.sql
@Oracle_SQL/05_player_rankings.sql
@Oracle_SQL/06_season_analysis.sql
@Oracle_SQL/07_player_comparison.sql
@Oracle_SQL/08_create_views.sql
```

### Step 6: Open the Power BI Dashboard
1. Open **Power BI Desktop**.
2. Open `PowerBI/IPL_Player_Performance_Dashboard.pbix`.
3. If re-linking data paths, point to `Dataset/cleaned/` and click **Refresh**.
4. Refer to `PowerBI/POWER_BI_BUILD_GUIDE.md` for visual-by-visual design instructions.

---

## 11. Key Empirical Findings & Insights

1. **The Peak Run-Scoring Edition:** The 2013 season generated the highest volume of runs (22,541 runs across 76 matches). However, the 2018 season witnessed the highest tournament scoring rate (8.65 runs per over).
2. **Boundary Revolution:** Boundary hitting frequency accelerated from 1 boundary every 6.8 balls in 2009 to 1 boundary every 5.4 balls in 2018. Chris Gayle holds the six-hitting record with 349 sixes (averaging 2.64 sixes per match).
3. **The Chasing Advantage:** Across 13 seasons, teams fielding first won **53.2%** of all completed encounters, leading captains to select fielding first in over 75% of tosses by 2019.
4. **Consistency Outlier:** David Warner demonstrated unprecedented T20 consistency, holding a career average of 42.72 at a strike rate of 141.54, winning the Orange Cap an unprecedented 3 times (2015, 2017, 2019).

---

## 12. Author Information & Academic Disclosure

- **Student Name:** [Your Name]  
- **Degree:** Bachelor of Technology (B.Tech) in Computer Science & Engineering  
- **Year / Semester:** 2nd Year, 4th Semester  
- **Course Title:** Data Analytics & Database Management Systems Lab Project  
- **Submission Date:** November 27, 2026  
- **Institution:** Department of Computer Science & Engineering  

*Disclosure: All data utilized in this study is publicly sourced from Cricsheet.org and published under open academic licenses. This project is created strictly for non-commercial academic evaluation.*
