# Amsterdam Airbnb Market Analysis (MySQL 8.0 + Power BI)

An end-to-end SQL and Power BI market analysis of **10,612 Amsterdam Airbnb listings** (snapshot: **2026-09-17**, quotes **2026-09** to **2027-09**, **EUR** only), examining pricing mechanics, geographic concentration, product mix, host professionalization, forward calendar tightness, historical review momentum, and approximate exposure to Amsterdam's **30-night citywide** and **15-night central-zone** short-term rental caps.

> **Quick Links:** [Power BI File (`.pbix`)](./amsterdam_airbnb_dashboard.pbix) · [PDF Report (5 Pages)](./amsterdam_airbnb_dashboard.pdf) · [SQL Queries](./SQL/02_business_queries.sql) · [Notebooks](./Notebooks)
>
> **Important Scope & Model Notice:** All revenue and occupancy figures are Inside Airbnb model estimates derived from review counts—not actual platform bookings or host payouts. Regulatory flags represent **approximate cap exposure, not confirmed violations**.

---

## Executive Summary

| Metric | Value | Notes |
| :--- | ---: | :--- |
| **Total Listings** | 10,612 | 8,579 Entire home/apt (80.8%) · 1,987 Private room (18.7%) · 24 Hotel (0.2%) · 22 Shared (0.2%) |
| **Unique Hosts** | 9,231 | 8,627 solo hosts (93.5%) · 604 multi-listing hosts (6.5%) |
| **Priced Listings** | 6,039 (56.9%) | 4,573 unpriced (43.1%) · 61 extreme price outliers (`p99` flagged) · 1,263 priced with €0 est. rev |
| **Bookable Forward Supply** | 6,152 (58.0%) | Listings with `availability_365 > 0` (`10,166` carry `has_availability = 1`; 4,136 of those have 0 open days) |
| **Reviewed in Last 12 Months** | 6,571 (61.9%) | 4,041 listings (38.1%) had **0 reviews in L12M** |
| **Nightly Price (ex-`p99`)** | €284.00 median / €326.10 avg | Quoted price in EUR across priced, non-outlier subset |
| **Avg. Estimated Occupancy** | 51.0 nights | Review-based estimate across all 10,612 listings (capped at 255 nights) |
| **Est. Trailing 12M Revenue** | **€119,814,113** | Priced listings only (56.9% of market) · €25,087 avg across 4,776 earning priced listings |
| **Average Guest Rating** | 4.85 | Across listings with non-NULL review scores |

### Headline Takeaways

1. **Revenue is sharply concentrated in the historic core.** `Centrum-West` and `Centrum-Oost` hold **20.7%** of supply (2,198 listings) yet account for **40.6%** of priced-subset estimated revenue (**€48,638,071**). The top 5 districts (`Centrum-West`, `Centrum-Oost`, `De Baarsjes - Oud-West`, `De Pijp - Rivierenbuurt`, and `Zuid`) hold **56.2%** of supply (5,959 listings) and **68.9%** of revenue (**€82,548,081**).
2. **Private rooms punch far above their weight in estimated revenue.** Despite making up only **18.7%** of supply (1,987 listings), `Private room` listings generate **39.8%** of priced-subset estimated revenue (**€47,689,787**)—driven by higher price coverage (**84.2%** vs. **50.4%** for entire homes) and much higher review-based occupancy. `Private room — 1 - Budget (<€200)` alone is the **#2 revenue segment** (**€23,957,968**, **20.0%**).
3. **A small professionalized cohort captures disproportionate share.** Multi-listing hosts (`2–5` and `6+` units) are only **6.5%** of hosts (604 of 9,231) and **18.7%** of listings (1,985), yet capture **37.3%** of priced revenue (**€44,726,324**). The **top 15 operators** alone (148 listings, **1.4%** of supply) account for **7.05%** (**€8,448,605**).
4. **Nearly half of non-exempt entire homes exceed the 15-night proxy—and 30.4% exceed 30 nights.** Of **8,339 non-exempt entire homes**, **3,941 (47.3%)** have >15 estimated nights and **2,535 (30.4%)** have >30 estimated nights, representing **€53,526,658** (**44.7%** of market priced revenue; **86.2%** of non-exempt entire-home priced revenue).
5. **YTD 2026 review volume rose +22.3% YoY—but carries a sharp review-ID anomaly.** On Jan 1 – Sep 17, total reviews reached **77,591 in 2026** (up from 63,437 in 2025; **2.3×** 2019's 33,762). However, `shared_review_id_rows` spiked from **0** (2010–2019) to **4,502** (full-year 2025, 5.1%) and **14,681** (YTD 2026, **18.9%**), alongside a jump in same-year repeat reviewers—requiring caution before treating raw review growth as pure unique guest-trip growth.

---

## Interactive Power BI Dashboard

A 5-page **Power BI Desktop** report built on a star-schema snapshot (**10,612 listings**, **9,231 hosts**, **572K reviews / 533K unique reviewers**, currency in **EUR**) with cross-page synced slicers (**Neighbourhood**, **Room Type**, **Price Tier**).

- **Download:** [`amsterdam_airbnb_dashboard.pbix`](./amsterdam_airbnb_dashboard.pbix) (interactive report) · [`amsterdam_airbnb_dashboard.pdf`](./amsterdam_airbnb_dashboard.pdf) (5-page exported deck)

| Page | Tab Name | Focus | Preview |
| :---: | :--- | :--- | :---: |
| **1** | **Overview** | Executive KPIs, map distribution, room-type mix, and 22-neighbourhood supply ranking | ![Overview](./01_overview.png) |
| **2** | **Hosts & Supply** | Solo vs. portfolio segmentation, Superhost pricing comparison (16.2% of listings; 23.6% lower median price at €230 vs. €301), and Top 10 Hosts table (12 rows due to 3-way tie at 13 listings) | ![Hosts & Supply](./02_hosts_supply.png) |
| **3** | **Pricing & Availability** | Room-type pricing gaps, price tiers (Mid-Market €200–€299 leads priced supply with 1,777 listings), discount types (835 discounted), neighbourhood median rates, and monthly availability curve (33.7% Feb peak vs. 20.6% Oct trough) | ![Pricing & Availability](./03_pricing_availability.png) |
| **4** | **Demand, Revenue & Ratings** | Historical review trend, 6-dimension guest ratings (Value at 4.66 lags all other sub-scores at 4.79–4.91), and Top 10 neighbourhoods by est. revenue | ![Demand, Revenue & Ratings](./04_demand_revenue_ratings.png) |
| **5** | **Insights & Data Notes** | Quote-level fee/pricing flag rates (6,039 quoted listings), strategic recommendations, denominator notes, and visual disclosures | ![Insights & Data Notes](./05_insights_data_notes.png) |

### DAX & Visual Disclosures
- **Edge-case-safe DAX:** Quote-flag ratios use `COALESCE` inside `DIVIDE` over `[Quoted Listings]` so filtering to **Unpriced** listings returns blank (`--`) rather than misleading `0.0%` bars.
- **Denominator alignment:** Page 3's **7.9%** discount rate uses all **10,612** listings (835 discounted; 9,777 excluded from the discount-type chart). Page 5's quote flag rates use **6,039** quoted listings only (`listings_clean`, non-blank `quoted_price_eur`): cleaning fee is flagged on **1 listing (0.02%, displayed as 0.0% at 1 decimal)** and service fee on **0 listings**.
- **Display & interactivity notes:** Static executive takeaway banners summarize the unfiltered market snapshot and do not recalculate when slicers change. Page 4 zooms its rating axis and includes partial final-month review data; Page 3 zooms its availability axis to highlight seasonal movement.

---

## Key Analysis Results

### 1. Geographic Concentration (Q2 — Top 8 of 22 Districts)

| Neighbourhood | Listings | Supply % | Priced % | Median Price (ex-`p99`) | Est. Occ (nights) | Est. Rev (Priced, €) | Rev Share % | Rev / Priced Listing / Day | Rating |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Centrum-West | 1,234 | 11.6% | 69.1% | €286.00 | 95.0 | €30,105,231 | 25.1% | €96.69 | 4.81 |
| Centrum-Oost | 964 | 9.1% | 69.7% | €271.00 | 79.6 | €18,532,840 | 15.5% | €75.56 | 4.80 |
| De Baarsjes - Oud-West | 1,836 | 17.3% | 52.6% | €317.82 | 36.8 | €14,710,267 | 12.3% | €41.76 | 4.87 |
| De Pijp - Rivierenbuurt | 1,189 | 11.2% | 54.2% | €332.25 | 39.4 | €11,446,502 | 9.6% | €48.70 | 4.86 |
| Zuid | 736 | 6.9% | 57.6% | €315.00 | 44.1 | €7,753,241 | 6.5% | €50.10 | 4.87 |
| Westerpark | 732 | 6.9% | 51.4% | €287.50 | 39.2 | €6,359,514 | 5.3% | €46.34 | 4.87 |
| Oud-Oost | 668 | 6.3% | 52.8% | €268.50 | 42.6 | €5,751,871 | 4.8% | €44.64 | 4.85 |
| Oud-Noord | 499 | 4.7% | 53.7% | €256.86 | 46.5 | €5,097,711 | 4.3% | €52.11 | 4.85 |

*Top 8 districts account for 7,858 listings (74.0% of supply) and €99,757,177 (83.3% of priced revenue). `De Baarsjes - Oud-West` holds the largest supply (1,836) yet earns less than half of `Centrum-West` (€14.7M vs. €30.1M) due to lower price coverage (52.6% vs. 69.1%) and estimated occupancy (36.8 vs. 95.0 nights). Outer districts (`Gaasperdam - Driemond` €131.50, `Bijlmer-Centrum` €134.00, `Bijlmer-Oost` €135.25) have the lowest median prices, while `Bijlmer-Centrum` logs the second-highest average estimated occupancy (93.7 nights).*

---

### 2. Product Mix: Room Type × Price Tier (Q3)

| Room Type | Listings | Priced | Priced % | Est. Rev (Priced, €) | Rev Share % |
| :--- | ---: | ---: | ---: | ---: | ---: |
| `Entire home/apt` | 8,579 | 4,320 | 50.4% | €71,553,005 | 59.7% |
| `Private room` | 1,987 | 1,674 | 84.2% | €47,689,787 | 39.8% |
| `Hotel room` | 24 | 23 | 95.8% | €318,849 | 0.3% |
| `Shared room` | 22 | 22 | 100.0% | €252,472 | 0.2% |
| **Total** | **10,612** | **6,039** | **56.9%** | **€119,814,113** | **100.0%** |

**Top 6 Revenue Segments (of 17):**
- `Entire home/apt` · `4 - Luxury (€450+)`: 1,122 listings · €628.66 avg · 37.5 est. nights · **€27,265,449 (22.8%)**
- `Private room` · `1 - Budget (<€200)`: 1,018 listings · €138.89 avg · 171.6 est. nights · **€23,957,968 (20.0%)**
- `Entire home/apt` · `3 - Upscale (€300-€449)`: 1,442 listings · €365.68 avg · 41.7 est. nights · **€22,000,060 (18.4%)**
- `Entire home/apt` · `2 - Mid-Market (€200-€299)`: 1,338 listings · €251.68 avg · 49.4 est. nights · **€16,310,898 (13.6%)**
- `Private room` · `2 - Mid-Market (€200-€299)`: 433 listings · €238.56 avg · 143.7 est. nights · **€14,712,696 (12.3%)**
- `Private room` · `3 - Upscale (€300-€449)`: 148 listings · €355.31 avg · 121.7 est. nights · **€6,393,707 (5.3%)**

*Notably, `Entire home/apt` · `Unpriced` alone represents **40.1%** of total supply (4,259 listings, averaging 13.9 estimated nights and 4.8 minimum nights).*

---

### 3. Regulatory Cap-Exposure Audit (Q4, Q4B & Q4C)

| Cap Review Group | Listings | Priced | Est. >15 Nights | Est. >30 Nights | % >30 Nights | Open >60 Days Fwd | Est. Rev >30n (Priced, €) | Total Est. Rev (Priced, €) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Non-exempt entire homes** (cap exposure) | 8,339 | 4,096 | 3,941 | 2,535 | 30.4% | 2,820 | €53,526,658 | €62,125,439 |
| **Exempt entire homes** (verify in Q4C) | 240 | 224 | 183 | 172 | 71.7% | 197 | €9,230,831 | €9,427,566 |
| **Non-entire homes** (separate rules: Private/Hotel/Shared) | 2,033 | 1,719 | 1,539 | 1,430 | 70.3% | 1,218 | €47,810,473 | €48,261,108 |
| **Total** | **10,612** | **6,039** | **5,663** | **4,137** | **39.0%** | **4,235** | **€110,567,962** | **€119,814,113** |

**Non-exempt entire homes by license status (8,339 listings):**
- `Single-Listing Registration`: 7,865 listings · 3,727 >15n · 2,363 >30n (30.0%) · €46,675,756 rev >30n
- `Shared Registration (Same Host)`: 249 listings · 127 >15n · 107 >30n (43.0%) · €4,212,123 rev >30n
- `Shared Registration (Multi-Host)`: 95 listings · 50 >15n · 39 >30n (41.1%) · €1,889,593 rev >30n
- `Missing`: 109 listings · 26 >15n · 20 >30n (18.3%) · €638,203 rev >30n
- `Suspect Placeholder`: 21 listings · 11 >15n · 6 >30n (28.6%) · €110,983 rev >30n

**`Missing`-license breakdown (466 total listings):** 355 `Private room` (76.2%, €11,646,331 priced rev), 109 `Entire home/apt` (23.4%, €660,275), and 2 `Shared room` (0.4%, €18,133).

**Neighbourhood entire-home exposure (Q4B — top 5 by priced revenue):**
- `Centrum-West`: 727 non-exempt · 424 >15n (58.3%) · 300 >30n (41.3%) · 51.9 avg occ · **€12,515,441**
- `De Baarsjes - Oud-West`: 1,637 non-exempt · 814 >15n (49.7%) · 507 >30n (31.0%) · 23.7 avg occ · **€10,062,716**
- `Centrum-Oost`: 571 non-exempt · 292 >15n (51.1%) · 212 >30n (37.1%) · 47.1 avg occ · **€8,796,616**
- `De Pijp - Rivierenbuurt`: 1,046 non-exempt · 489 >15n (46.7%) · 309 >30n (29.5%) · 24.6 avg occ · **€7,727,241**
- `Zuid`: 612 non-exempt · 259 >15n (42.3%) · 159 >30n (26.0%) · 23.7 avg occ · **€4,486,801**

*`Centrum-West` and `Centrum-Oost` combined represent 1,298 non-exempt entire homes (55.2% >15n, 39.4% >30n, €21.3M = 34.3% of non-exempt entire-home priced revenue). Highest % >30n overall occurs in `Bijlmer-Oost` (44.8%, 13/29), followed by `Centrum-West` (41.3%, 300/727) and `Osdorp` (40.5%, 15/37)—making `Bijlmer-Oost` and `Osdorp` small-denominator outliers, while `Centrum-West` combines high volume with high share.*

**What sits inside `Exempt` (Q4C — top 25 rows cover 583 of 605 listings):**
- Within the 240 `Exempt` entire homes, `Entire rental unit` (81 listings, 71.6% >30n, **€3,403,410**) and `Entire serviced apartment` (69 listings, 89.9% >30n, **€3,243,010**) account for **62.5%** of listings (150/240) and **70.5%** of priced revenue (**€6,646,420**). Another 49 are `Boat` (38, €1,156,761) and `Houseboat` (11, €166,096).
- Within non-entire `Exempt` listings, the largest groups are `Private room / Room in hotel` (169, €2,043,831), `Private room / Room in boutique hotel` (65, €724,035), and `Private room in bed and breakfast` (20, €239,279).

---

### 4. Pricing Mechanics (Q5 — 6,039 Priced Listings)

| Room Type | Priced | % Discounted | Avg Discount | % Monthly Quoted | Avg Quote Nights | % Cleaning Fee | % Service Fee | % Taxes Shown | Avg Pre-Disc (ex-`p99`) | Avg Quoted (ex-`p99`) |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `Entire home/apt` | 4,320 | 15.2% | 10.9% | 1.3% | 4.0 | 0.0% | 0.0% | 8.9% | €379.64 | €375.68 |
| `Private room` | 1,674 | 10.0% | 13.9% | 1.0% | 2.1 | 0.0% | 0.0% | 10.5% | €205.48 | €204.28 |
| `Hotel room` | 23 | 30.4% | 18.6% | 0.0% | 1.2 | 0.0% | 0.0% | 13.0% | €231.40 | €226.67 |
| `Shared room` | 22 | 0.0% | — | 0.0% | 1.2 | 0.0% | 0.0% | 0.0% | €93.20 | €93.22 |

*Across all 6,039 priced quotes, **0.0%** show separately itemized cleaning or service fees in the scraped quote fields, and only 8.9%–13.0% of entire/private/hotel quotes display a separate tax line.*

---

### 5. Host Professionalization & Top Operators (Q6 & Q7)

| Host Segment | Unique Hosts | Listings | Supply % | Priced % | Est. Rev (Priced, €) | Rev Share % | Superhost % | Tenure (yrs) | Avg Price (ex-`p99`) | Est. Occ (nights) | Avg Rating |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `1 - Solo Host (1)` | 8,627 | 8,627 | 81.3% | 51.2% | €75,087,789 | 62.7% | 11.9% | 5.8 | €357.85 | 36.5 | 4.88 |
| `2 - Small Portfolio (2-5)` | 535 | 1,341 | 12.6% | 77.7% | €29,502,371 | 24.6% | 35.9% | 6.5 | €241.47 | 113.7 | 4.76 |
| `3 - Multi-Unit / Commercial (6+)` | 69 | 644 | 6.1% | 90.5% | €15,223,953 | 12.7% | 32.9% | 4.5 | €236.79 | 115.5 | 4.63 |

**Pareto check (Q7 — PII-safe, referenced by `host_id` only):**
- The **top 15 operators** (14 commercial `6+`, 1 small portfolio `2–5` with 5 listings) control **148 listings (1.4% of supply)** yet account for **€8,448,605 (7.05% of priced-subset revenue)**.
- The top 2 operators alone generate **€2,480,344 (2.07%)**: `host_id 662942026` (11 private rooms, €519.09 avg, **€1,456,050**) and `host_id 495838645` (10 entire homes, €585.09 avg, **€1,024,294**).

---

### 6. Forward Calendar Tightness (Q8 — `calendar_monthly`)

All 13 months (`2026-09` partial 14.0 days through `2027-09` partial 16.0 days) cover all **10,612 listings**, with `avg_min_nights` steady at **4.1–4.2 nights**. Note that `calendar_monthly` measures **unavailable days** (booked + host-blocked combined; demand cannot be separated from blocks).
- **Tightest full month:** `2026-10` — **79.4%** unavailable overall (**84.0%** entire homes, **61.0%** private rooms; **55.8%** fully unavailable).
- **Most open full month:** `2027-02` — **66.3%** unavailable overall (**72.4%** entire homes, **41.0%** private rooms; **63.4%** fully unavailable).
- **Rolling-window effect:** `pct_fully_blocked_or_booked` rises from **55.8%** (`2026-10`) to **73.3%** (`2027-08`) and **74.4%** (`2027-09` partial), consistent with many hosts not opening calendars 6–12 months out.

---

### 7. Historical & YTD Review Momentum + ID Anomaly (Q9 & Q9B)

| Year | Full-Year Reviews (Q9) | Full-Year YoY | Shared ID Rows (Q9) | % Repeat Reviewers (Q9) | YTD Jan 1–Sep 17 (Q9B) | YTD YoY (Q9B) | YTD Reviewed Listings |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2019 (pre-COVID) | 46,430 | +23.7% | 0 (0.0%) | 1.0% | 33,762 | +25.0% | 2,366 |
| 2020 | 17,000 | -63.4% | 280 (1.6%) | 1.5% | 15,032 | -55.5% | 1,936 |
| 2021 | 23,470 | +38.1% | 628 (2.7%) | 2.8% | 12,466 | -17.1% | 1,541 |
| 2022 | 58,527 | +149.4% | 610 (1.0%) | 2.2% | 40,787 | +227.2% | 2,985 |
| 2023 | 73,946 | +26.3% | 668 (0.9%) | 1.9% | 53,796 | +31.9% | 4,151 |
| 2024 | 79,802 | +7.9% | 2,137 (2.7%) | 2.8% | 58,210 | +8.2% | 4,988 |
| 2025 | 88,208 | +10.5% | 4,502 (5.1%) | 3.4% | 63,437 | +9.0% | 5,541 |
| **2026** | *77,591 (Partial)* | *—* | **14,681 (18.9%)** | **7.3%** | **77,591** | **+22.3%** | **6,195** |

*Notes:*
- *2010–2012 YoY percentages are suppressed because reviews start mid-year (`2010-08-22` to `2010-10-29`) and 2011 ends early (`2011-12-21`).*
- *`pct_with_comment` is **100.0%** in every year (2010–2026).*
- *2021 highlights a strong Q4 rebound: full-year 2021 rose **+38.1%**, whereas Jan 1–Sep 17 YTD fell **-17.1%**.*
- ***Key caveat — `shared_review_id_rows` surge:*** *Across ~8.5 months of 2026 (Jan 1 – Sep 17), `shared_review_id_rows` reached **14,681** (**3.3×** full-year 2025), and `pct_additional_same_yr_reviews` jumped from **1.0%** (2019) and **5.6%** (2025) to **15.8%** (YTD 2026). All historical series also carry **survivorship bias** (reviews reflect only listings still present on `2026-09-17`).*

---

### 8. What Separates High Performers? (Q11 — Non-Circular Traits)

Segments partition all 10,612 listings. Quartiles rank the 4,776 reviewed + priced listings (`6,039 − 1,263 = 4,776`; 1,194 per quartile; 395 top-quartile listings with ratings <4.80 or NULL fall into `Mid performer`).

| Performance Segment | Listings | Share % | Entire Home % | Superhost % | Commercial (6+) % | No License % | Exempt % | Avg Amenities | Avg Guests | Avg Min Nights | Avg Rating* | Avg Price (ex-`p99`)* |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `No reviews L12M` | 4,041 | 38.1% | 89.6% | 3.3% | 4.2% | 3.4% | 4.2% | 29.9 | 2.9 | 4.6 | 4.85 | €353 |
| `Mid performer` | 2,783 | 26.2% | 67.2% | 24.3% | 11.0% | 8.5% | 9.2% | 33.2 | 3.0 | 2.4 | 4.81 | €321 |
| `Reviewed L12M, unpriced` | 1,795 | 16.9% | 92.9% | 13.8% | 1.7% | 1.2% | 1.2% | 35.3 | 3.0 | 4.9 | 4.88 | — |
| `Underperforming` | 1,194 | 11.3% | 83.2% | 5.7% | 6.2% | 0.6% | 8.8% | 29.4 | 2.7 | 2.7 | 4.85 | €293 |
| `High performer` | 799 | 7.5% | 53.3% | 74.6% | 8.3% | 7.8% | 6.9% | 38.0 | 3.1 | 2.1 | 4.92 | €351 |

*\*Circularity caveat: `High performer` requires top-25% estimated revenue (review-based occupancy × quoted price) **and** rating ≥ 4.80, so higher review volume, `avg_price_eur`, and `avg_rating` are partially built into the definition. Non-circular traits show:*
- **Room type mix:** Only **53.3%** of `High performer` listings are entire homes (46.7% are non-entire), vs. **83.2%** of `Underperforming` and **89.6%** of `No reviews L12M`.
- **Amenity depth:** `High performer` averages **38.0 amenities** vs. **29.4** for `Underperforming` (**+8.6 amenities**).
- **Minimum-stay friction:** `High performer` averages **2.1 minimum nights** vs. **4.6** (`No reviews L12M`) and **4.9** (`Reviewed L12M, unpriced`).
- **Superhost status** (74.6% vs. 5.7%) is strongly *correlated* rather than fully independent, because Superhost criteria include high ratings and recent activity.
- `No reviews L12M` rating (4.85) reflects older historical reviews only, and its €353 avg price reflects only its priced, non-outlier subset (**1,263** total priced before any `p99` exclusions; `4,573 − 1,795 = 2,778` unpriced; `4,041 − 2,778 = 1,263`).

---

### 9. Pricing Opportunity Screen Caveat (Q10)

Q10 compares standard EUR, non-monthly, 1–7 night quotes (`5,826` rows before filters; `5,766` after `p99` outlier and guest-count filters per query notes, plus `COALESCE(number_of_reviews_ltm, 0) <= 365` to exclude pooled hotel-style rows from both peer medians and candidates) within `(neighbourhood, room_type, accommodates_bucket)`. Sorting by `number_of_reviews_ltm` resolves ties at the **255-night cap** (top 25 span **348 down to 87** LTM reviews).

**Data-quality caveat:** Even after excluding `>365` LTM-review listings, the top 25 flagged candidates remain skewed toward room/multi-unit inventory—**20 of 25** are `Private room` (5 `Entire home/apt`), **10 of 25** have `Missing` licenses, **8** have `Shared Registration (Same Host)`, **1** has `Shared Registration (Multi-Host)`, **3** are `Exempt`, and **3** are `Single-Listing Registration`. **7 of the top 8 rows** show exact round lifetime review counts (`550`, `450`, `250`, `300`, `300`, `200`, `150`; row 3 is `1,755`), and matching pairs appear (two `Oud-Oost` listings both at **300** reviews / **242** LTM / **€78.10**, and two `Centrum-West` listings both at **€107.85**), pointing to residual multi-unit hotel/hostel-style listings requiring manual inspection before labeling any listing "underpriced."

---

## Methodology, Limitations & Corrections

> **Data Source & Attribution:** Analysis is based on public Amsterdam listings, calendar, and review data from **Inside Airbnb** (`insideairbnb.com`, snapshot **2026-09-17**). Raw source data is **not** hosted in this repository—download it directly from Inside Airbnb under its published terms and license.
- **How Inside Airbnb builds estimates:** Trailing 12-month occupancy (`estimated_occupancy_l365d`) is approximately **7.8 nights per L12M review**, **capped at 255 nights** (0 for exactly the **4,041 listings** with 0 reviews in L12M). Estimated revenue (`estimated_revenue_l365d`) equals **occupancy × quoted price** (within €0.50).
- **Wording precision:** Listings with 0 L12M reviews (38.1%) are labeled **"no reviews in the last 12 months,"** not "inactive"—unreviewed stays, direct bookings, or dormant calendars cannot be distinguished in review data.
- **Circularity warning:** Because occupancy and revenue derive directly from review volume and quoted price, they are **not independent proof of demand**.
- **Amsterdam regulatory context (snapshot: 2026-09-17):**
  - Citywide 30-night annual cap applies to entire-home vacation rentals; **1 April 2026** introduced a stricter **15-night cap** in 8 designated zones (7 in Centrum + Oude Pijp in Zuid).
  - Because the trailing 12-month estimate ends **2026-09-17**, the 15-night rule applied for only **~5.5 months** of the measurement window.
  - Inside Airbnb's 22 districts do **not** map 1:1 to the 8 regulated zones.
  - B&Bs, hotels, and private rooms follow separate permit regimes; actual property use governs compliance, not platform labels. Verify current rules on `amsterdam.nl`.
  - Under ~7.8 nights/review, "over 30 estimated nights" roughly corresponds to **4+ reviews in the year**.
- **Data-integrity checks verified (all 17 queries green in ~17s):**
  - `UTF8MB4` encoding and `BIGINT` keys (preserving 19-digit Airbnb IDs).
  - **0** unpriced listings with revenue, **0** priced listings with `NULL` revenue, **0** hosts with conflicting `host_segment` values, **0** duplicate `(listing_id, year_month)` or orphan rows in `calendar_monthly`, and **0** rows in Q11's `Reviewed L12M, no occ/rev` fallback.
  - Exact cross-query reconciliation: **10,612 listings** (Q0b/Q0c/Q1/Q2/Q3/Q4/Q6/Q8/Q11), **6,039 priced** (Q0b/Q0c/Q1/Q2/Q3/Q4/Q5/Q6), and **€119,814,113** priced-subset revenue (Q1/Q2/Q3/Q4/Q6).
- **Privacy (PII):** `host_name` is excluded from Q7 outputs; operators are referenced solely by numeric `host_id`.

---

## Project Structure

```text
amsterdam-airbnb-market-analysis/
├── Notebooks/
│   ├── 01_data_audit.ipynb              # Initial schema, null, and distribution audit
│   ├── 02_data_cleaning.ipynb           # Outlier flags (p99), host & license segmentation
│   └── 03_load_mysql.ipynb              # Validated load into MySQL 8.0 (amsterdam_airbnb)
├── SQL/
│   ├── 01_schema.sql                    # Relational schema (listings, calendar_monthly, reviews)
│   └── 02_business_queries.sql          # 17 runnable MySQL 8.0 queries (Q0–Q11)
├── amsterdam_airbnb_dashboard.pbix      # Interactive 5-page Power BI Desktop report
├── amsterdam_airbnb_dashboard.pdf       # Exported 5-page dashboard deck
├── 01_overview.png                      # Page 1 preview
├── 02_hosts_supply.png                  # Page 2 preview
├── 03_pricing_availability.png          # Page 3 preview
├── 04_demand_revenue_ratings.png        # Page 4 preview
├── 05_insights_data_notes.png           # Page 5 preview
├── .gitignore
└── README.md
```
*(Raw `Data/` files are kept locally and excluded from version control via `.gitignore`.)*

### SQL Query Catalog (`SQL/02_business_queries.sql`)

| Query | Purpose |
| :--- | :--- |
| **Q0** | Scope, scrape dates, currency audit, category counts, and price/availability coverage |
| **Q1** | Executive market snapshot (KPIs, median/mean price ex-`p99`, priced-subset revenue) |
| **Q2** | Neighbourhood economics & revenue concentration (22 districts, per-guest medians) |
| **Q3** | Product mix across `room_type × price_tier` |
| **Q4 / Q4B / Q4C** | Regulatory cap-exposure audit (overall, neighbourhood entire homes, `Exempt` property breakdown) |
| **Q5** | Pricing mechanics: discounts, monthly quotes, cleaning/service fees, and taxes |
| **Q6** | Host professionalization & revenue share (`Solo`, `2–5`, `6+`) |
| **Q7** | Top 15 portfolio operators (Pareto check, PII-safe via `host_id`) |
| **Q8** | Forward seasonality & calendar tightness (`calendar_monthly`) |
| **Q9 / Q9B** | Full-year historical review momentum (partial years excluded) & apples-to-apples YTD YoY |
| **Q10** | Size- and quote-consistent pricing opportunity screen (pooled-hotel review filter) |
| **Q11** | Performance segmentation & non-circular trait comparison |

---

## How to Reproduce

1. **Database setup:** Open MySQL 8.0 (e.g., MySQL Workbench) and run `SQL/01_schema.sql` to create the `amsterdam_airbnb` database and tables (`listings`, `calendar_monthly`, `reviews`).
2. **ETL load:** Run the notebooks in order (`01_data_audit.ipynb` → `02_data_cleaning.ipynb` → `03_load_mysql.ipynb`) using Inside Airbnb's Amsterdam dataset (snapshot `2026-09-17`).
3. **Run analysis:** Open `SQL/02_business_queries.sql` in MySQL Workbench. Click `⚡` to run all 17 queries (~17 seconds) or place your cursor inside a single query and press **`Ctrl + Enter`**.
4. **Explore the dashboard:** Download and open `amsterdam_airbnb_dashboard.pbix` in Power BI Desktop, or browse the exported 5-page deck in `amsterdam_airbnb_dashboard.pdf`.
