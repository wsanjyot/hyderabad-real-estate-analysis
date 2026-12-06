# Hyderabad Real Estate Market Analysis

End-to-end data project: **web scraping → cleaning → EDA → Power BI dashboard → SQL case study**, using apartment project listings from CommonFloor (Hyderabad).

## Overview
Scraped ~4,000 unit-level listings, cleaned them, and analysed pricing, locality, builder and project-timeline patterns across **2,523 projects in 228 localities**.

**Questions answered:** Which localities are costliest per sq.ft? How does BHK size affect price? Which builders have the most projects? How do ongoing and completed projects differ? Which projects are past their listed possession date?

## Tech Stack
Python (requests, BeautifulSoup, pandas, numpy, matplotlib, seaborn, SQLAlchemy) · Jupyter · Power BI · MySQL 8

## Pipeline
1. **Scraping** – paginated listing pages (`?page=N`), parsed by CSS class. 2–4 s random delay between requests, stops on any non-200 response. One row per unit type per project.
2. **Raw data** – saved untouched as `data/raw/realestate.csv` (4,084 rows).
3. **Cleaning** – removed 662 repeated listings (same project and unit type on several pages; verified identical), split builder and locality, converted Lakh/Crore prices and area ranges to numeric min/max/avg, parsed dates, normalised builder names, removed non-residential units (plots, offices).
4. **Feature engineering** – price per sq.ft, BHK count, price and size segments, RERA flag, construction duration, `possession_delayed` flag.
5. **EDA** – univariate, bivariate and multivariate analysis, correlation heatmap, pair plot, outlier checks.
6. **Power BI** – 4-page interactive dashboard.
7. **SQL** – 10-question case study in MySQL, loaded with pandas and SQLAlchemy.

## Dataset (after cleaning)
| Item | Value |
|---|---|
| Rows (unit types) | 3,419 |
| Unique projects | 2,523 |
| Localities | 228 |
| Columns | 32 |

Key columns: `project`, `builder`, `locality`, `bhk`, `status`, `rera_registered`, `area_avg_sqft`, `price_avg_lakh`, `price_per_sqft`, `launch_year`, `possession_year`.

## Key Findings
All price findings use listings that show a price (about 1,740 rows).

**Ongoing vs completed**

| Status | Rows | Projects | Listings with a price | Median area (sq.ft) | Median price per sq.ft |
|---|---|---|---|---|---|
| Completed | 2,845 | 2,158 | 42.1% | 1,200 | ₹4,300 |
| Ongoing | 574 | 365 | 94.3% | 1,497 | ₹6,000 |

Ongoing listings are larger and priced higher per sq.ft, but they are also newer, and completed listings often omit price, so this is not a like-for-like price change.

- **Costliest localities (median price per sq.ft, 5+ priced listings):** [top 3 from SQL Q2, with n].
- **BHK vs price:** median price rises from about ₹23L (1 BHK) to about ₹252L (4 BHK). 5 BHK is lower than 4 BHK (about ₹114L), likely from a small sample and a different locality mix [n = ...].
- **Busiest localities:** Kukatpally (147 projects), Miyapur (108), Kondapur (87), Madhapur (83).
- **Builders:** Aparna Constructions has the most listed projects (13), then Legend Estates (9) and Anuhar Homes (8). About 57% of projects do not name a builder.
- **Timeline:** among projects that show a launch date, launches peaked in 2019 (120). Possession dates cluster in 2025–2027 (about 115–130 per year).
- **Past listed possession date:** [X of Y ongoing projects] have a listed possession date that has already passed (projects may have been rescheduled).
- **RERA:** [result, compared within each status].

## Power BI Dashboard
4-page report built on `data/clean/realestate_final.csv`. File: 4-page report built on the cleaned dataset. PDF export: [`powerbi/realEstate.pdf`](powerbi/realEstate.pdf). The `.pbix` is not included, because it embeds the scraped data.

| Page | Content |
|---|---|
| Overview | KPI cards, status donut, price-segment distribution, median price by BHK |
| Locality Analysis | Top localities by median price per sq.ft, locality × BHK matrix, projects per locality, map |
| Builders & Timeline | Top builders (named only), launch and possession trends, projects past listed date |
| Price Drivers | Area vs price scatter, price per sq.ft by BHK, status and RERA, segment mix by size |

![Overview](images/powerbi_01_overview.png)
![Locality Analysis](images/powerbi_02_locality.png)
![Builders and Timeline](images/powerbi_03_builders_timeline.png)
![Price Drivers](images/powerbi_04_price_drivers.png)

**Data model:** one flat table (`realestate`), one row per unit type per project. Segment columns use sort-by-column so they order logically (Budget → Luxury).

**DAX measures:** Total Projects, Total Unit Listings, Localities, Median Price per Sqft, Median Price (Lakh), Price Listed %, RERA %, Delayed Projects, Priced Rows.

**Design decisions**
- Medians, not means, for price, because a few luxury projects skew the average.
- Projects counted with `DISTINCTCOUNT`, not rows, so multi-unit projects are not double-counted.
- Locality price rankings require 5+ priced listings, so one expensive project cannot top the list.
- Builder rankings exclude "Not Listed".
- RERA is compared within each status, because registration is tied to project age.
- Log scale only on the scatter plot; bar charts start at zero on a linear axis.
- "Past listed possession date" = ongoing project whose listed date is already in the past.

## SQL Case Study (MySQL 8)

**Scenario:** advising a home buyer or small investor on where prices are highest, what drives them, and which builders and localities stand out.

**Load process:** the cleaned CSV was loaded with pandas and SQLAlchemy (`to_sql`), so missing values are real `NULL`s. Full script: `sql/case_study.sql`.

**Techniques:** aggregation, `CASE WHEN`, CTEs, window functions (`ROW_NUMBER`, `COUNT OVER` for medians, `LAG`, `DENSE_RANK`, `SUM OVER`), subqueries, `HAVING` for minimum sample size. MySQL has no `MEDIAN()`, so medians use window functions.

| # | Business question | Key finding |
|---|---|---|
| 1 | Ongoing vs completed snapshot | [Ongoing projects show a price in X% of listings vs Y% for completed; average price per sq.ft ₹A vs ₹B] |
| 2 | Costliest localities (median price per sq.ft, 5+ priced listings) | [Top 3: locality 1 (₹X, n), locality 2 (₹X, n), locality 3 (₹X, n)] |
| 3 | How BHK affects price and size | [Average price rises from ₹X L (1 BHK) to ₹Y L (4 BHK); 5 BHK is n = Z listings] |
| 4 | Builders with the most projects and their pricing | [Builder 1 has N projects at avg ₹X/sq.ft; builder 2 ...] |
| 5 | RERA vs price, within each status | [Within ongoing: RERA ₹X vs non-RERA ₹Y (n = ..); within completed: ...] |
| 6 | Launch trend with year-over-year change | [Launches peaked in 2019 (N projects); change vs previous year was +X%] |
| 7 | Ongoing projects past their listed possession date, by locality | [X of Y ongoing projects are past their listed date; most in locality 1, locality 2] |
| 8 | Price-segment mix by locality | [Locality 1 is mostly Budget (X%); locality 2 is mostly Premium/Luxury (Y%)] |
| 9 | Top localities within each BHK size | [Costliest 2 BHK area: locality (₹X); costliest 3 BHK area: locality (₹Y)] |
| 10 | Busy localities priced below the city average | [Locality 1 has N projects at X% below the city average of ₹Y] |

### Sample results

**Q1: Ongoing vs completed snapshot**

![Q1 result](images/Q1.png)

**Q2: Costliest localities (median price per sq.ft)**

![Q2 result](images/Q2.png)

**Q5: RERA vs price, within each status**

![Q5 result](images/Q5.png)

**Q7: Ongoing projects past their listed possession date**

![Q7 result](images/Q7.png)

*Caveats: price findings use listings that show a price (about 51% of all rows). Averages are skewed by luxury listings, so medians are used where possible. Prices are asking prices, not transaction prices.*
## Limitations
- About 49% of rows have no price. Completed projects are less likely to show one (42% vs 94% for ongoing), but they are most of the data, so they still make up about 70% of priced rows.
- About 17% of rows have no area, about 65% no launch date, about 49% of rows (57% of projects) no named builder. Missing values were kept as missing, not imputed.
- Prices are **asking prices from listings**, not transaction prices.
- Single source, single point in time (scraped November 2026).
- Builder names were standardised by rules, so a few variants may remain.

## Scraping Ethics
- Public listing pages only; no login; no personal data (no agent or contact details collected).
- Low volume, with delays between requests; the scraper stops on any block and does not try to bypass protection.
- CommonFloor's `robots.txt` disallows crawling these listing paths. The scraping was done once, at low volume, for educational purposes only. [The raw scraped data is not republished here.]

## Project Structure
```
├── data/
│   ├── raw/realestate.csv
│   └── clean/realestate_final.csv
├── 01_scraper.ipynb
├── 02_cleaning_eda.ipynb
├── 03_sql_load.ipynb
├── powerbi/RealEstate.pbix
├── sql/case_study.sql
├── images/
└── README.md
```

## How to Run
```bash
pip install requests beautifulsoup4 pandas numpy matplotlib seaborn jupyter sqlalchemy pymysql
```
1. `01_scraper.ipynb` – scrape and save raw data
2. `02_cleaning_eda.ipynb` – clean, engineer features, EDA, save `realestate_final.csv`
3. Create the table with the `CREATE TABLE` statement in `sql/case_study.sql`, then run `03_sql_load.ipynb` (enter your MySQL password when prompted)
4. Open `powerbi/RealEstate.pbix` (change the data source path if needed)

## Future Work
More cities, unit-level detail pages, price tracking over time, a price-prediction model.
