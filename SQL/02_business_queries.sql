-- ============================================================================
-- Amsterdam Airbnb Market Analysis — SQL/02_business_queries.sql
-- Engine: MySQL 8.0+ | Database: amsterdam_airbnb
-- Snapshot date: 2026-09-17 | Tip: Press Ctrl + Enter inside ONE query to run
-- ============================================================================

USE amsterdam_airbnb;

-- ============================================================================
-- Q0. SCOPE, CATEGORY & COVERAGE AUDIT (Run first)
-- ============================================================================
SELECT
    MIN(last_scraped)          AS min_last_scraped,
    MAX(last_scraped)          AS max_last_scraped,
    MIN(calendar_last_scraped) AS min_cal_scraped,
    MAX(calendar_last_scraped) AS max_cal_scraped,
    MIN(quote_checkin_month)   AS min_quote_month,
    MAX(quote_checkin_month)   AS max_quote_month,
    GROUP_CONCAT(DISTINCT quote_currency ORDER BY quote_currency) AS currencies
FROM listings;

SELECT 'room_type'      AS field_name, room_type      AS value_label, COUNT(*) AS listings FROM listings GROUP BY room_type
UNION ALL
SELECT 'listing_status' AS field_name, listing_status AS value_label, COUNT(*) AS listings FROM listings GROUP BY listing_status
UNION ALL
SELECT 'license_status' AS field_name, license_status AS value_label, COUNT(*) AS listings FROM listings GROUP BY license_status
UNION ALL
SELECT 'host_segment'   AS field_name, host_segment   AS value_label, COUNT(*) AS listings FROM listings GROUP BY host_segment
UNION ALL
SELECT 'price_tier'     AS field_name, price_tier     AS value_label, COUNT(*) AS listings FROM listings GROUP BY price_tier
ORDER BY field_name, listings DESC;

SELECT
    COUNT(*)                                                                            AS total_listings,
    SUM(CASE WHEN has_price = 1 THEN 1 ELSE 0 END)                                      AS priced_listings,
    SUM(CASE WHEN has_price = 0 AND estimated_revenue_l365d > 0 THEN 1 ELSE 0 END)      AS unpriced_with_rev,
    SUM(CASE WHEN has_price = 1 AND estimated_revenue_l365d IS NULL THEN 1 ELSE 0 END)  AS priced_with_null_rev,
    SUM(CASE WHEN has_price = 1 AND estimated_revenue_l365d = 0 THEN 1 ELSE 0 END)      AS priced_with_zero_rev,
    SUM(CASE WHEN has_availability = 1 THEN 1 ELSE 0 END)                               AS flag_has_avail_true,
    SUM(CASE WHEN availability_365 > 0 THEN 1 ELSE 0 END)                               AS avail_365_gt_0,
    SUM(CASE WHEN has_availability = 1 AND availability_365 = 0 THEN 1 ELSE 0 END)      AS flag_1_but_zero_open_days
FROM listings;


-- ============================================================================
-- Q1. EXECUTIVE MARKET SNAPSHOT
-- Note: estimated_revenue_l365d covers PRICED listings only (56.9% of market)
--       and is derived from review-based occupancy * quoted price.
-- ============================================================================
WITH priced AS (
    SELECT
        quoted_price_eur,
        ROW_NUMBER() OVER (ORDER BY quoted_price_eur) AS rn,
        COUNT(*) OVER () AS cnt
    FROM listings
    WHERE has_price = 1
      AND is_price_outlier_p99 = 0
      AND quoted_price_eur IS NOT NULL
),
overall_median AS (
    SELECT ROUND(AVG(quoted_price_eur), 2) AS median_price_eur_ex_p99
    FROM priced
    WHERE rn IN (FLOOR((cnt + 1) / 2), FLOOR((cnt + 2) / 2))
)
SELECT
    COUNT(*)                                                              AS total_listings,
    COUNT(DISTINCT l.host_id)                                             AS unique_hosts,
    SUM(l.has_price = 1)                                                  AS priced_listings,
    ROUND(100.0 * SUM(l.has_price = 1) / NULLIF(COUNT(*), 0), 1)          AS pct_priced,
    SUM(l.is_price_outlier_p99 = 1)                                       AS p99_price_outliers,
    SUM(l.availability_365 > 0)                                           AS bookable_listings,
    SUM(l.has_availability = 1)                                           AS flag_has_avail_true,
    SUM(l.number_of_reviews_ltm > 0)                                      AS active_reviewed_ltm,
    ROUND(AVG(CASE WHEN l.has_price = 1 AND l.is_price_outlier_p99 = 0
                   THEN l.quoted_price_eur END), 2)                       AS avg_price_eur_ex_p99,
    m.median_price_eur_ex_p99,
    ROUND(AVG(l.estimated_occupancy_l365d), 1)                            AS avg_est_occ_nights_l365d,
    ROUND(COALESCE(SUM(CASE WHEN l.has_price = 1
                            THEN l.estimated_revenue_l365d ELSE 0 END), 0), 0) AS est_rev_priced_listings_eur,
    ROUND(AVG(CASE WHEN l.has_price = 1 AND l.estimated_revenue_l365d > 0
                   THEN l.estimated_revenue_l365d END), 0)                AS avg_rev_priced_earning_eur,
    ROUND(AVG(l.review_scores_rating), 2)                                 AS avg_rating
FROM listings l
CROSS JOIN overall_median m
GROUP BY m.median_price_eur_ex_p99;


-- ============================================================================
-- Q2. NEIGHBOURHOOD ECONOMICS & PRICED-SUBSET REVENUE CONCENTRATION
-- Note: Price & per-guest metrics use the exact same priced, non-outlier set.
--       est_rev_per_priced_listing_day_eur divides by (priced_listings * 365)
--       to avoid dilution from unpriced listings (43.1% of snapshot).
-- ============================================================================
WITH priced AS (
    SELECT
        neighbourhood_cleansed,
        quoted_price_eur,
        ROW_NUMBER() OVER (PARTITION BY neighbourhood_cleansed ORDER BY quoted_price_eur) AS rn,
        COUNT(*) OVER (PARTITION BY neighbourhood_cleansed) AS cnt
    FROM listings
    WHERE has_price = 1
      AND is_price_outlier_p99 = 0
      AND quoted_price_eur IS NOT NULL
),
priced_guests AS (
    SELECT
        neighbourhood_cleansed,
        quoted_price_eur / NULLIF(accommodates, 0) AS eur_per_guest,
        ROW_NUMBER() OVER (PARTITION BY neighbourhood_cleansed ORDER BY quoted_price_eur / NULLIF(accommodates, 0)) AS rn,
        COUNT(*) OVER (PARTITION BY neighbourhood_cleansed) AS cnt
    FROM listings
    WHERE has_price = 1
      AND is_price_outlier_p99 = 0
      AND quoted_price_eur IS NOT NULL
      AND accommodates IS NOT NULL
      AND accommodates > 0
),
nb_medians AS (
    SELECT
        neighbourhood_cleansed,
        ROUND(AVG(quoted_price_eur), 2) AS median_price_eur
    FROM priced
    WHERE rn IN (FLOOR((cnt + 1) / 2), FLOOR((cnt + 2) / 2))
    GROUP BY neighbourhood_cleansed
),
nb_epg_medians AS (
    SELECT
        neighbourhood_cleansed,
        ROUND(AVG(eur_per_guest), 2) AS median_eur_per_guest_ex_p99
    FROM priced_guests
    WHERE rn IN (FLOOR((cnt + 1) / 2), FLOOR((cnt + 2) / 2))
    GROUP BY neighbourhood_cleansed
),
nb_stats AS (
    SELECT
        l.neighbourhood_cleansed,
        COUNT(*)                                                    AS listings_count,
        SUM(l.has_price = 1)                                        AS priced_listings,
        COUNT(DISTINCT l.host_id)                                   AS unique_hosts,
        m.median_price_eur,
        ROUND(AVG(CASE WHEN l.has_price = 1 AND l.is_price_outlier_p99 = 0
                       THEN l.quoted_price_eur END), 2)             AS avg_price_ex_p99,
        em.median_eur_per_guest_ex_p99,
        ROUND(AVG(CASE WHEN l.has_price = 1 AND l.is_price_outlier_p99 = 0 AND l.accommodates > 0
                       THEN l.quoted_price_eur / NULLIF(l.accommodates, 0) END), 2) AS avg_eur_per_guest_ex_p99,
        ROUND(AVG(CASE WHEN l.has_price = 1 AND l.is_price_outlier_p99 = 0 AND l.accommodates > 0
                       THEN l.accommodates END), 2)                 AS avg_guests_priced_ex_p99,
        ROUND(AVG(l.estimated_occupancy_l365d), 1)                  AS avg_est_occ_nights,
        ROUND(AVG(l.availability_365), 1)                           AS avg_avail_365,
        ROUND(COALESCE(SUM(CASE WHEN l.has_price = 1
                                THEN l.estimated_revenue_l365d ELSE 0 END), 0), 0) AS est_rev_priced_listings_eur,
        ROUND(AVG(l.review_scores_rating), 2)                       AS avg_rating,
        ROUND(AVG(l.review_scores_value), 2)                        AS avg_value_score
    FROM listings l
    LEFT JOIN nb_medians m
        ON l.neighbourhood_cleansed = m.neighbourhood_cleansed
    LEFT JOIN nb_epg_medians em
        ON l.neighbourhood_cleansed = em.neighbourhood_cleansed
    GROUP BY l.neighbourhood_cleansed, m.median_price_eur, em.median_eur_per_guest_ex_p99
)
SELECT
    neighbourhood_cleansed,
    listings_count,
    priced_listings,
    ROUND(100.0 * priced_listings / NULLIF(listings_count, 0), 1)                 AS pct_priced,
    ROUND(100.0 * listings_count / NULLIF(SUM(listings_count) OVER (), 0), 1)     AS supply_share_pct,
    unique_hosts,
    median_price_eur,
    avg_price_ex_p99,
    median_eur_per_guest_ex_p99,
    avg_eur_per_guest_ex_p99,
    avg_guests_priced_ex_p99,
    avg_est_occ_nights,
    avg_avail_365,
    est_rev_priced_listings_eur,
    ROUND(100.0 * est_rev_priced_listings_eur
          / NULLIF(SUM(est_rev_priced_listings_eur) OVER (), 0), 1)               AS rev_share_priced_pct,
    ROUND(est_rev_priced_listings_eur / NULLIF(priced_listings * 365.0, 0), 2)    AS est_rev_per_priced_listing_day_eur,
    avg_rating,
    avg_value_score
FROM nb_stats
ORDER BY est_rev_priced_listings_eur DESC;


-- ============================================================================
-- Q3. PRODUCT MIX: ROOM TYPE x PRICE TIER
-- Note: Revenue & rev_share_priced_pct cover priced listings only.
-- ============================================================================
WITH seg AS (
    SELECT
        room_type,
        price_tier,
        COUNT(*)                                                    AS listings,
        SUM(has_price = 1)                                          AS priced_listings,
        ROUND(AVG(CASE WHEN has_price = 1 AND is_price_outlier_p99 = 0
                       THEN quoted_price_eur END), 2)               AS avg_price_eur,
        ROUND(AVG(CASE WHEN has_price = 1 AND is_price_outlier_p99 = 0 AND accommodates > 0
                       THEN quoted_price_eur / NULLIF(accommodates, 0) END), 2) AS avg_eur_per_guest,
        ROUND(AVG(amenities_count), 1)                              AS avg_amenities,
        ROUND(AVG(minimum_nights), 1)                               AS avg_min_nights,
        ROUND(AVG(estimated_occupancy_l365d), 1)                    AS avg_est_occ_nights,
        ROUND(COALESCE(SUM(CASE WHEN has_price = 1
                                THEN estimated_revenue_l365d ELSE 0 END), 0), 0) AS est_rev_priced_listings_eur,
        ROUND(AVG(review_scores_rating), 2)                         AS avg_rating
    FROM listings
    GROUP BY room_type, price_tier
)
SELECT
    room_type,
    price_tier,
    listings,
    priced_listings,
    ROUND(100.0 * priced_listings / NULLIF(listings, 0), 1)          AS pct_priced,
    ROUND(100.0 * listings / NULLIF(SUM(listings) OVER (), 0), 1)    AS share_of_supply_pct,
    avg_price_eur,
    avg_eur_per_guest,
    avg_amenities,
    avg_min_nights,
    avg_est_occ_nights,
    est_rev_priced_listings_eur,
    ROUND(100.0 * est_rev_priced_listings_eur
          / NULLIF(SUM(est_rev_priced_listings_eur) OVER (), 0), 1)  AS rev_share_priced_pct,
    avg_rating
FROM seg
ORDER BY est_rev_priced_listings_eur DESC;


-- ============================================================================
-- Q4. REGULATORY CAP-EXPOSURE AUDIT (APPROXIMATE EXPOSURE — NOT VIOLATIONS)
-- Caveats:
--   1. estimated_occupancy_l365d is Inside Airbnb's review-based model
--      (~7.8 nights per review in last 12 months, capped at 255 nights; 0 for
--      the 4,041 listings with 0 reviews in the past year). "Over 30 nights"
--      roughly corresponds to 4+ reviews in the year — not booked nights.
--   2. Snapshot ends 2026-09-17, so the 1 April 2026 15-night central-zone cap
--      applied for only ~5.5 months of the trailing 12-month estimate.
--   3. Inside Airbnb's 22 districts do not map 1:1 to the 8 regulated zones
--      (7 in Centrum plus Oude Pijp in Zuid).
--   4. B&Bs, hotels, and private rooms follow separate permit rules (confirm
--      current rules on amsterdam.nl; actual use governs, not platform labels).
-- ============================================================================
WITH reg_grouped AS (
    SELECT
        license_status,
        room_type,
        COUNT(*)                                                                AS listings,
        SUM(estimated_occupancy_l365d IS NOT NULL)                              AS occ_known_listings,
        SUM(has_price = 1)                                                      AS priced_listings,
        COALESCE(SUM(CASE WHEN estimated_occupancy_l365d > 15 THEN 1 ELSE 0 END), 0) AS est_over_15_nights,
        COALESCE(SUM(CASE WHEN estimated_occupancy_l365d > 30 THEN 1 ELSE 0 END), 0) AS est_over_30_nights,
        COALESCE(SUM(CASE WHEN availability_365 > 60 THEN 1 ELSE 0 END), 0)     AS open_over_60_days_fwd,
        ROUND(COALESCE(SUM(CASE WHEN has_price = 1 AND estimated_occupancy_l365d > 30
                                THEN estimated_revenue_l365d ELSE 0 END), 0), 0) AS est_rev_priced_gt30n_eur,
        ROUND(COALESCE(SUM(CASE WHEN has_price = 1
                                THEN estimated_revenue_l365d ELSE 0 END), 0), 0) AS est_rev_priced_listings_eur
    FROM listings
    GROUP BY license_status, room_type
)
SELECT
    CASE
        WHEN room_type IS NULL                       THEN 'Unknown room_type — inspect'
        WHEN room_type <> 'Entire home/apt'          THEN 'Non-entire home — verify separate rules'
        WHEN COALESCE(license_status, '') = 'Exempt' THEN 'Exempt — split out (verify in Q4C)'
        ELSE 'Non-exempt entire home — cap exposure'
    END                                                                         AS cap_review_group,
    license_status,
    room_type,
    listings,
    occ_known_listings,
    priced_listings,
    est_over_15_nights,
    est_over_30_nights,
    ROUND(100.0 * est_over_30_nights / NULLIF(occ_known_listings, 0), 1)        AS pct_over_30_nights,
    open_over_60_days_fwd,
    est_rev_priced_gt30n_eur,
    est_rev_priced_listings_eur
FROM reg_grouped
ORDER BY cap_review_group, room_type, listings DESC;


-- ============================================================================
-- Q4B. NEIGHBOURHOOD ENTIRE-HOME CAP EXPOSURE (EXEMPT SPLIT OUT)
-- ============================================================================
WITH nb_eh AS (
    SELECT
        neighbourhood_cleansed,
        COUNT(*)                                                                             AS total_entire_homes,
        SUM(CASE WHEN COALESCE(license_status, 'Unknown') = 'Exempt' THEN 1 ELSE 0 END)      AS exempt_entire_homes,
        SUM(CASE WHEN COALESCE(license_status, 'Unknown') <> 'Exempt' THEN 1 ELSE 0 END)     AS non_exempt_entire_homes,
        SUM(CASE WHEN COALESCE(license_status, 'Unknown') <> 'Exempt'
                  AND estimated_occupancy_l365d IS NOT NULL THEN 1 ELSE 0 END)               AS non_exempt_occ_known,
        COALESCE(SUM(CASE WHEN COALESCE(license_status, 'Unknown') <> 'Exempt'
                           AND estimated_occupancy_l365d > 15 THEN 1 ELSE 0 END), 0)         AS non_exempt_gt_15,
        COALESCE(SUM(CASE WHEN COALESCE(license_status, 'Unknown') <> 'Exempt'
                           AND estimated_occupancy_l365d > 30 THEN 1 ELSE 0 END), 0)         AS non_exempt_gt_30,
        ROUND(AVG(CASE WHEN COALESCE(license_status, 'Unknown') <> 'Exempt'
                       THEN estimated_occupancy_l365d END), 1)                               AS non_exempt_avg_occ_nights,
        ROUND(COALESCE(SUM(CASE WHEN COALESCE(license_status, 'Unknown') <> 'Exempt'
                                 AND has_price = 1
                                THEN estimated_revenue_l365d ELSE 0 END), 0), 0)             AS non_exempt_est_rev_priced_eur
    FROM listings
    WHERE room_type = 'Entire home/apt'
    GROUP BY neighbourhood_cleansed
)
SELECT
    neighbourhood_cleansed,
    total_entire_homes,
    exempt_entire_homes,
    non_exempt_entire_homes,
    non_exempt_occ_known,
    non_exempt_gt_15,
    ROUND(100.0 * non_exempt_gt_15 / NULLIF(non_exempt_occ_known, 0), 1) AS pct_non_exempt_gt_15,
    non_exempt_gt_30,
    ROUND(100.0 * non_exempt_gt_30 / NULLIF(non_exempt_occ_known, 0), 1) AS pct_non_exempt_gt_30,
    non_exempt_avg_occ_nights,
    non_exempt_est_rev_priced_eur
FROM nb_eh
ORDER BY pct_non_exempt_gt_30 DESC, non_exempt_entire_homes DESC;


-- ============================================================================
-- Q4C. "EXEMPT" LICENSE STATUS AUDIT (What property types sit inside Exempt?)
-- ============================================================================
SELECT
    room_type,
    property_type,
    COUNT(*)                                                                               AS listings,
    SUM(estimated_occupancy_l365d IS NOT NULL)                                             AS occ_known_listings,
    COALESCE(SUM(CASE WHEN estimated_occupancy_l365d > 30 THEN 1 ELSE 0 END), 0)           AS est_over_30_nights,
    ROUND(100.0 * COALESCE(SUM(CASE WHEN estimated_occupancy_l365d > 30 THEN 1 ELSE 0 END), 0)
          / NULLIF(SUM(estimated_occupancy_l365d IS NOT NULL), 0), 1)                      AS pct_over_30,
    SUM(has_price = 1)                                                                     AS priced_listings,
    ROUND(COALESCE(SUM(CASE WHEN has_price = 1
                            THEN estimated_revenue_l365d ELSE 0 END), 0), 0)               AS est_rev_priced_listings_eur
FROM listings
WHERE license_status = 'Exempt'
GROUP BY room_type, property_type
ORDER BY listings DESC
LIMIT 25;


-- ============================================================================
-- Q5. PRICING MECHANICS: DISCOUNTS, FEES & TAX-INCLUSION AUDIT
-- ============================================================================
SELECT
    room_type,
    COUNT(*)                                                                      AS priced_listings,
    ROUND(100.0 * SUM(quote_has_discount = 1) / NULLIF(COUNT(*), 0), 1)           AS pct_discounted,
    ROUND(AVG(CASE WHEN quote_has_discount = 1 THEN quote_discount_pct END), 1)   AS avg_discount_pct,
    ROUND(100.0 * SUM(quote_is_monthly_priced = 1) / NULLIF(COUNT(*), 0), 1)      AS pct_monthly_quoted,
    ROUND(AVG(quote_nights), 1)                                                   AS avg_quote_nights,
    ROUND(100.0 * SUM(quote_has_cleaning_fee = 1) / NULLIF(COUNT(*), 0), 1)       AS pct_cleaning_fee,
    ROUND(100.0 * SUM(quote_has_service_fee = 1) / NULLIF(COUNT(*), 0), 1)        AS pct_service_fee,
    ROUND(100.0 * SUM(quote_has_taxes = 1) / NULLIF(COUNT(*), 0), 1)              AS pct_taxes_shown,
    ROUND(AVG(CASE WHEN is_price_outlier_p99 = 0 THEN pre_discount_price_eur END), 2) AS avg_pre_disc_eur,
    ROUND(AVG(CASE WHEN is_price_outlier_p99 = 0 THEN quoted_price_eur END), 2)       AS avg_quoted_eur
FROM listings
WHERE has_price = 1
GROUP BY room_type
ORDER BY priced_listings DESC;


-- ============================================================================
-- Q6. HOST PROFESSIONALIZATION & MARKET CONCENTRATION
-- Verified: 0 hosts carry conflicting host_segment values.
-- ============================================================================
WITH seg AS (
    SELECT
        host_segment,
        COUNT(DISTINCT host_id)                                              AS unique_hosts,
        COUNT(*)                                                             AS listings,
        SUM(has_price = 1)                                                   AS priced_listings,
        ROUND(COALESCE(SUM(CASE WHEN has_price = 1
                                THEN estimated_revenue_l365d ELSE 0 END), 0), 0) AS est_rev_priced_listings_eur,
        ROUND(100.0 * SUM(host_is_superhost = 1) / NULLIF(COUNT(*), 0), 1)   AS pct_superhost,
        ROUND(AVG(hosts_time_as_host_years), 1)                              AS avg_host_tenure_yrs,
        ROUND(AVG(CASE WHEN has_price = 1 AND is_price_outlier_p99 = 0
                       THEN quoted_price_eur END), 2)                        AS avg_price_eur,
        ROUND(AVG(estimated_occupancy_l365d), 1)                             AS avg_est_occ_nights,
        ROUND(AVG(review_scores_rating), 2)                                  AS avg_rating
    FROM listings
    GROUP BY host_segment
)
SELECT
    host_segment,
    unique_hosts,
    listings,
    priced_listings,
    ROUND(100.0 * priced_listings / NULLIF(listings, 0), 1)          AS pct_priced,
    ROUND(100.0 * listings / NULLIF(SUM(listings) OVER (), 0), 1)    AS share_of_listings_pct,
    est_rev_priced_listings_eur,
    ROUND(100.0 * est_rev_priced_listings_eur
          / NULLIF(SUM(est_rev_priced_listings_eur) OVER (), 0), 1)  AS rev_share_priced_pct,
    pct_superhost,
    avg_host_tenure_yrs,
    avg_price_eur,
    avg_est_occ_nights,
    avg_rating
FROM seg
ORDER BY rev_share_priced_pct DESC;


-- ============================================================================
-- Q7. TOP 15 PORTFOLIO OPERATORS (PARETO CHECK — PII-SAFE)
-- Privacy: host_name omitted for GitHub safety; identified by host_id only.
-- ============================================================================
WITH host_totals AS (
    SELECT
        host_id,
        MAX(host_segment)                                    AS host_segment,
        COUNT(*)                                             AS db_listings,
        SUM(has_price = 1)                                   AS priced_listings,
        MAX(calculated_host_listings_count)                  AS reported_host_listings,
        SUM(room_type = 'Entire home/apt')                   AS entire_homes,
        SUM(room_type = 'Private room')                      AS private_rooms,
        COUNT(DISTINCT neighbourhood_cleansed)               AS districts_covered,
        COUNT(DISTINCT license_status)                       AS distinct_license_statuses,
        ROUND(AVG(CASE WHEN has_price = 1 AND is_price_outlier_p99 = 0
                       THEN quoted_price_eur END), 2)        AS avg_price_eur,
        ROUND(AVG(review_scores_rating), 2)                  AS avg_rating,
        ROUND(COALESCE(SUM(CASE WHEN has_price = 1
                                THEN estimated_revenue_l365d ELSE 0 END), 0), 0) AS est_rev_priced_listings_eur
    FROM listings
    GROUP BY host_id
),
ranked_hosts AS (
    SELECT
        host_id,
        host_segment,
        db_listings,
        priced_listings,
        reported_host_listings,
        entire_homes,
        private_rooms,
        districts_covered,
        distinct_license_statuses,
        avg_price_eur,
        avg_rating,
        est_rev_priced_listings_eur,
        SUM(est_rev_priced_listings_eur) OVER () AS market_rev_priced_eur,
        SUM(est_rev_priced_listings_eur) OVER (
            ORDER BY est_rev_priced_listings_eur DESC, host_id ASC
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cum_rev_priced_eur
    FROM host_totals
)
SELECT
    host_id,
    host_segment,
    db_listings,
    priced_listings,
    reported_host_listings,
    entire_homes,
    private_rooms,
    districts_covered,
    distinct_license_statuses,
    avg_price_eur,
    avg_rating,
    est_rev_priced_listings_eur,
    ROUND(100.0 * est_rev_priced_listings_eur / NULLIF(market_rev_priced_eur, 0), 2) AS mkt_rev_share_priced_pct,
    ROUND(100.0 * cum_rev_priced_eur / NULLIF(market_rev_priced_eur, 0), 2)          AS cum_rev_share_priced_pct
FROM ranked_hosts
ORDER BY est_rev_priced_listings_eur DESC, host_id ASC
LIMIT 15;


-- ============================================================================
-- Q8. FORWARD SEASONALITY & CALENDAR TIGHTNESS (calendar_monthly)
-- Verified: 0 duplicate (listing_id, year_month) rows, 0 orphan rows.
-- ============================================================================
SELECT
    c.`year_month`,
    COUNT(*)                                                                  AS listings_covered,
    ROUND(AVG(c.days_total), 1)                                               AS avg_days_in_month,
    ROUND(100.0 * SUM(c.days_unavailable) / NULLIF(SUM(c.days_total), 0), 1)  AS overall_pct_unavail,
    ROUND(100.0 * SUM(CASE WHEN l.room_type = 'Entire home/apt'
                           THEN c.days_unavailable ELSE 0 END)
          / NULLIF(SUM(CASE WHEN l.room_type = 'Entire home/apt'
                            THEN c.days_total ELSE 0 END), 0), 1)             AS entire_home_pct_unavail,
    ROUND(100.0 * SUM(CASE WHEN l.room_type = 'Private room'
                           THEN c.days_unavailable ELSE 0 END)
          / NULLIF(SUM(CASE WHEN l.room_type = 'Private room'
                            THEN c.days_total ELSE 0 END), 0), 1)             AS private_room_pct_unavail,
    ROUND(100.0 * SUM(c.days_available = 0) / NULLIF(COUNT(*), 0), 1)         AS pct_fully_blocked_or_booked,
    ROUND(AVG(c.avg_min_nights), 1)                                           AS avg_min_nights
FROM calendar_monthly c
INNER JOIN listings l
    ON c.listing_id = l.listing_id
GROUP BY c.`year_month`
ORDER BY c.`year_month`;


-- ============================================================================
-- Q9. HISTORICAL DEMAND MOMENTUM & REVIEW VELOCITY (PARTIAL YEARS EXCLUDED)
-- Review span: 2010-08-22 to 2026-09-17 (both boundary years are Partial).
-- ============================================================================
WITH yearly_reviews AS (
    SELECT
        LEFT(review_year_month, 4)                                            AS review_year,
        MIN(review_date)                                                      AS first_date_in_yr,
        MAX(review_date)                                                      AS last_date_in_yr,
        COUNT(DISTINCT review_year_month)                                     AS months_present,
        COUNT(*)                                                              AS total_reviews,
        COUNT(DISTINCT listing_id)                                            AS reviewed_listings,
        COUNT(DISTINCT reviewer_id)                                           AS unique_reviewers,
        ROUND(100.0 * SUM(has_comment = 1) / NULLIF(COUNT(*), 0), 1)          AS pct_with_comment,
        ROUND(AVG(CASE WHEN has_comment = 1 THEN comment_length END), 0)      AS avg_comment_chars,
        SUM(is_shared_review_id = 1)                                          AS shared_review_id_rows
    FROM reviews
    GROUP BY LEFT(review_year_month, 4)
),
reviewer_year AS (
    SELECT
        LEFT(review_year_month, 4) AS review_year,
        reviewer_id,
        COUNT(*) AS revs_in_yr
    FROM reviews
    GROUP BY LEFT(review_year_month, 4), reviewer_id
),
repeat_stats AS (
    SELECT
        review_year,
        SUM(CASE WHEN revs_in_yr >= 2 THEN 1 ELSE 0 END) AS repeat_reviewers_same_yr
    FROM reviewer_year
    GROUP BY review_year
),
with_lags AS (
    SELECT
        y.review_year,
        y.first_date_in_yr,
        y.last_date_in_yr,
        y.months_present,
        y.total_reviews,
        y.reviewed_listings,
        y.unique_reviewers,
        y.pct_with_comment,
        y.avg_comment_chars,
        y.shared_review_id_rows,
        COALESCE(rs.repeat_reviewers_same_yr, 0)             AS repeat_reviewers_same_yr,
        LAG(y.review_year)      OVER (ORDER BY y.review_year) AS prev_year,
        LAG(y.total_reviews)    OVER (ORDER BY y.review_year) AS prev_yr_reviews,
        LAG(y.months_present)   OVER (ORDER BY y.review_year) AS prev_yr_months,
        LAG(y.first_date_in_yr) OVER (ORDER BY y.review_year) AS prev_yr_first_date,
        LAG(y.last_date_in_yr)  OVER (ORDER BY y.review_year) AS prev_yr_last_date,
        CASE
            WHEN y.months_present < 12
              OR DATEDIFF(y.first_date_in_yr, STR_TO_DATE(CONCAT(y.review_year, '-01-01'), '%Y-%m-%d')) > 7
              OR DATEDIFF(STR_TO_DATE(CONCAT(y.review_year, '-12-31'), '%Y-%m-%d'), y.last_date_in_yr) > 7
                THEN 'Partial'
            ELSE 'Full'
        END AS year_completeness
    FROM yearly_reviews y
    LEFT JOIN repeat_stats rs ON y.review_year = rs.review_year
)
SELECT
    review_year,
    year_completeness,
    months_present,
    first_date_in_yr,
    last_date_in_yr,
    total_reviews,
    prev_yr_reviews,
    CASE
        WHEN prev_yr_reviews IS NULL THEN NULL
        WHEN CAST(review_year AS SIGNED) - CAST(prev_year AS SIGNED) <> 1 THEN NULL
        WHEN year_completeness = 'Partial' THEN NULL
        WHEN prev_yr_months < 12
          OR DATEDIFF(prev_yr_first_date, STR_TO_DATE(CONCAT(prev_year, '-01-01'), '%Y-%m-%d')) > 7
          OR DATEDIFF(STR_TO_DATE(CONCAT(prev_year, '-12-31'), '%Y-%m-%d'), prev_yr_last_date) > 7
            THEN NULL
        ELSE ROUND(100.0 * (total_reviews - prev_yr_reviews)
                   / NULLIF(prev_yr_reviews, 0), 1)
    END AS yoy_growth_pct,
    reviewed_listings,
    ROUND(total_reviews / NULLIF(reviewed_listings, 0), 1)                    AS reviews_per_active_listing,
    unique_reviewers,
    repeat_reviewers_same_yr,
    ROUND(100.0 * repeat_reviewers_same_yr / NULLIF(unique_reviewers, 0), 1)  AS pct_repeat_reviewers,
    ROUND(100.0 * (1.0 - unique_reviewers / NULLIF(total_reviews, 0)), 1)     AS pct_additional_same_yr_reviews,
    pct_with_comment,
    avg_comment_chars,
    shared_review_id_rows
FROM with_lags
ORDER BY review_year;


-- ============================================================================
-- Q9B. APPLES-TO-APPLES YTD REVIEW MOMENTUM (Jan 1 – Sep 17)
-- Note: Excludes YoY when prior year started after Jan 7 (e.g., 2010-08-22).
-- ============================================================================
WITH cutoff AS (
    SELECT DATE_FORMAT(MAX(review_date), '%m-%d') AS max_mm_dd
    FROM reviews
),
yr_bounds AS (
    SELECT
        LEFT(review_year_month, 4) AS review_year,
        MIN(review_date)           AS min_date_in_yr,
        MAX(review_date)           AS max_date_in_yr
    FROM reviews
    GROUP BY LEFT(review_year_month, 4)
),
ytd AS (
    SELECT
        LEFT(r.review_year_month, 4) AS review_year,
        COUNT(*)                     AS ytd_reviews,
        COUNT(DISTINCT r.listing_id) AS ytd_reviewed_listings
    FROM reviews r
    CROSS JOIN cutoff c
    WHERE DATE_FORMAT(r.review_date, '%m-%d') <= c.max_mm_dd
    GROUP BY LEFT(r.review_year_month, 4)
),
ytd_with_lags AS (
    SELECT
        y.review_year,
        b.min_date_in_yr,
        b.max_date_in_yr,
        y.ytd_reviews,
        y.ytd_reviewed_listings,
        LAG(y.review_year)    OVER (ORDER BY y.review_year) AS prev_year,
        LAG(y.ytd_reviews)    OVER (ORDER BY y.review_year) AS prev_yr_ytd_reviews,
        LAG(b.min_date_in_yr) OVER (ORDER BY y.review_year) AS prev_yr_min_date,
        LAG(b.max_date_in_yr) OVER (ORDER BY y.review_year) AS prev_yr_max_date,
        CASE
            WHEN DATE_FORMAT(b.min_date_in_yr, '%m-%d') > '01-07' THEN 'Partial start'
            ELSE 'Full Jan start'
        END AS ytd_start_status
    FROM ytd y
    INNER JOIN yr_bounds b ON y.review_year = b.review_year
)
SELECT
    review_year,
    ytd_start_status,
    min_date_in_yr,
    max_date_in_yr,
    ytd_reviews,
    prev_yr_ytd_reviews,
    CASE
        WHEN prev_yr_ytd_reviews IS NULL THEN NULL
        WHEN CAST(review_year AS SIGNED) - CAST(prev_year AS SIGNED) <> 1 THEN NULL
        WHEN DATE_FORMAT(prev_yr_min_date, '%m-%d') > '01-07' THEN NULL
        WHEN DATEDIFF(STR_TO_DATE(CONCAT(prev_year, '-12-31'), '%Y-%m-%d'), prev_yr_max_date) > 7 THEN NULL
        ELSE ROUND(100.0 * (ytd_reviews - prev_yr_ytd_reviews)
                   / NULLIF(prev_yr_ytd_reviews, 0), 1)
    END AS ytd_yoy_growth_pct,
    ytd_reviewed_listings
FROM ytd_with_lags
ORDER BY review_year;


-- ============================================================================
-- Q10. PRICING OPPORTUNITY SCREEN (SIZE- & QUOTE-CONSISTENT PEERS)
-- Restricts to standard EUR non-monthly 1-7 night quotes (5,826 rows before
-- p99 outlier, guest-count, and pooled-hotel review filters) and compares
-- within (neighbourhood, room_type, accommodates_bucket).
-- number_of_reviews_ltm <= 365 removes pooled hotel-style rows from both peer
-- medians and candidates; sorted by LTM reviews because occupancy caps at 255.
-- ============================================================================
WITH priced AS (
    SELECT
        neighbourhood_cleansed,
        room_type,
        CASE
            WHEN accommodates = 1 THEN '1 guest'
            WHEN accommodates = 2 THEN '2 guests'
            WHEN accommodates IN (3, 4) THEN '3-4 guests'
            WHEN accommodates >= 5 THEN '5+ guests'
        END AS accommodates_bucket,
        quoted_price_eur,
        quoted_price_eur / NULLIF(accommodates, 0) AS eur_per_guest
    FROM listings
    WHERE has_price = 1
      AND is_price_outlier_p99 = 0
      AND quoted_price_eur IS NOT NULL
      AND accommodates IS NOT NULL
      AND accommodates > 0
      AND quote_currency = 'EUR'
      AND COALESCE(quote_is_monthly_priced, 0) = 0
      AND quote_nights BETWEEN 1 AND 7
      AND COALESCE(number_of_reviews_ltm, 0) <= 365
),
ranked AS (
    SELECT
        neighbourhood_cleansed,
        room_type,
        accommodates_bucket,
        quoted_price_eur,
        eur_per_guest,
        ROW_NUMBER() OVER (PARTITION BY neighbourhood_cleansed, room_type, accommodates_bucket ORDER BY quoted_price_eur) AS rn_price,
        ROW_NUMBER() OVER (PARTITION BY neighbourhood_cleansed, room_type, accommodates_bucket ORDER BY eur_per_guest)    AS rn_epg,
        COUNT(*) OVER (PARTITION BY neighbourhood_cleansed, room_type, accommodates_bucket)                              AS cnt
    FROM priced
),
peer_median AS (
    SELECT
        neighbourhood_cleansed,
        room_type,
        accommodates_bucket,
        ROUND(AVG(CASE WHEN rn_price IN (FLOOR((cnt + 1) / 2), FLOOR((cnt + 2) / 2)) THEN quoted_price_eur END), 2) AS peer_median_eur,
        ROUND(AVG(CASE WHEN rn_epg   IN (FLOOR((cnt + 1) / 2), FLOOR((cnt + 2) / 2)) THEN eur_per_guest    END), 2) AS peer_median_eur_per_guest,
        MAX(cnt) AS peer_count
    FROM ranked
    GROUP BY neighbourhood_cleansed, room_type, accommodates_bucket
)
SELECT
    l.listing_id,
    l.neighbourhood_cleansed,
    l.room_type,
    pm.accommodates_bucket,
    l.accommodates,
    pm.peer_count,
    l.host_segment,
    l.host_is_superhost,
    l.quoted_price_eur,
    pm.peer_median_eur,
    ROUND(100.0 * (l.quoted_price_eur - pm.peer_median_eur)
          / NULLIF(pm.peer_median_eur, 0), 1)                  AS price_vs_peer_pct,
    ROUND(l.quoted_price_eur / NULLIF(l.accommodates, 0), 2)   AS eur_per_guest,
    pm.peer_median_eur_per_guest,
    l.quote_nights,
    l.review_scores_rating,
    l.review_scores_value,
    l.number_of_reviews,
    l.number_of_reviews_ltm,
    l.estimated_occupancy_l365d,
    l.estimated_revenue_l365d,
    l.license_status
FROM listings l
INNER JOIN peer_median pm
    ON l.neighbourhood_cleansed = pm.neighbourhood_cleansed
   AND l.room_type = pm.room_type
   AND (CASE
            WHEN l.accommodates = 1 THEN '1 guest'
            WHEN l.accommodates = 2 THEN '2 guests'
            WHEN l.accommodates IN (3, 4) THEN '3-4 guests'
            WHEN l.accommodates >= 5 THEN '5+ guests'
        END) = pm.accommodates_bucket
WHERE l.has_price = 1
  AND l.is_price_outlier_p99 = 0
  AND l.accommodates IS NOT NULL
  AND l.accommodates > 0
  AND l.quote_currency = 'EUR'
  AND COALESCE(l.quote_is_monthly_priced, 0) = 0
  AND l.quote_nights BETWEEN 1 AND 7
  AND COALESCE(l.number_of_reviews_ltm, 0) <= 365
  AND pm.peer_count >= 15
  AND l.number_of_reviews >= 20
  AND l.review_scores_rating >= 4.80
  AND l.estimated_occupancy_l365d > 0
  AND l.quoted_price_eur <= pm.peer_median_eur * 0.85
ORDER BY l.number_of_reviews_ltm DESC, l.review_scores_rating DESC, l.listing_id ASC
LIMIT 25;


-- ============================================================================
-- Q11. WHAT SEPARATES HIGH PERFORMERS FROM OTHER LISTINGS?
-- Segments:
--   No reviews L12M          = 0 reviews in L12M (occ/rev = 0; avg_rating uses
--                              older historical reviews only)
--   Reviewed L12M, unpriced  = has L12M reviews, no quoted price
--   Reviewed L12M, no occ/rev = safety branch if priced+reviewed row lacks model values
--   High performer           = TOP 25% est. rev (reviewed+priced) AND rating >= 4.80
--   Underperforming          = BOTTOM 25% est. rev (reviewed+priced)
--   Mid performer            = remaining reviewed+priced listings
-- Caveats:
--   1. est. revenue = review-based occupancy * quoted price, and High performer
--      requires rating >= 4.80 — so higher reviews, price, and avg_rating are
--      built into the grouping. Compare non-circular traits (host type, license,
--      amenities, room type, guests, minimum nights) instead.
--   2. NTILE(4) ranks all reviewed+priced rows (incl. p99 price outliers), while
--      avg_price_eur excludes p99 outliers; minimum_nights <= 365 drops extreme
--      placeholder values. Confirm host_segment LIKE '3%' and license_status =
--      'Missing' match exact labels from Q0.
-- ============================================================================
WITH active_priced AS (
    SELECT
        listing_id,
        NTILE(4) OVER (ORDER BY estimated_revenue_l365d ASC, listing_id ASC) AS rev_quartile
    FROM listings
    WHERE has_price = 1
      AND estimated_occupancy_l365d > 0
      AND estimated_revenue_l365d IS NOT NULL
),
seg AS (
    SELECT
        l.listing_id,
        l.host_is_superhost,
        l.host_segment,
        l.room_type,
        l.license_status,
        l.amenities_count,
        l.accommodates,
        l.minimum_nights,
        l.review_scores_rating,
        l.has_price,
        l.is_price_outlier_p99,
        l.quoted_price_eur,
        CASE
            WHEN COALESCE(l.number_of_reviews_ltm, 0) = 0              THEN 'No reviews L12M'
            WHEN COALESCE(l.has_price, 0) = 0                          THEN 'Reviewed L12M, unpriced'
            WHEN a.listing_id IS NULL                                  THEN 'Reviewed L12M, no occ/rev'
            WHEN a.rev_quartile = 4 AND l.review_scores_rating >= 4.80 THEN 'High performer'
            WHEN a.rev_quartile = 1                                    THEN 'Underperforming'
            ELSE 'Mid performer'
        END AS performance_segment
    FROM listings l
    LEFT JOIN active_priced a
        ON a.listing_id = l.listing_id
)
SELECT
    performance_segment,
    COUNT(*)                                                                                       AS listings,
    ROUND(100.0 * COUNT(*) / NULLIF(SUM(COUNT(*)) OVER (), 0), 1)                                  AS share_of_listings_pct,
    ROUND(100.0 * SUM(CASE WHEN host_is_superhost = 1 THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 1) AS pct_superhost,
    ROUND(100.0 * SUM(CASE WHEN host_segment LIKE '3%' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 1) AS pct_commercial_hosts,
    ROUND(100.0 * SUM(CASE WHEN room_type = 'Entire home/apt' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 1) AS pct_entire_home,
    ROUND(100.0 * SUM(CASE WHEN license_status = 'Missing' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 1) AS pct_no_license,
    ROUND(100.0 * SUM(CASE WHEN license_status = 'Exempt' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 1) AS pct_exempt,
    ROUND(AVG(amenities_count), 1)                                                                 AS avg_amenities,
    ROUND(AVG(accommodates), 1)                                                                    AS avg_guests,
    ROUND(AVG(CASE WHEN minimum_nights <= 365 THEN minimum_nights END), 1)                         AS avg_min_nights,
    ROUND(AVG(review_scores_rating), 2)                                                            AS avg_rating,
    ROUND(AVG(CASE WHEN has_price = 1 AND is_price_outlier_p99 = 0
                   THEN quoted_price_eur END), 0)                                                  AS avg_price_eur
FROM seg
GROUP BY performance_segment
ORDER BY listings DESC;