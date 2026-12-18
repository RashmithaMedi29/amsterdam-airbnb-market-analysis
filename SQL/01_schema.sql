-- ============================================================
-- Amsterdam Airbnb Market Analysis — MySQL 8.0 Schema
-- Character set: utf8mb4 (supports €, Dutch accents, emojis)
-- Keys: BIGINT (prevents overflow on 19-digit Airbnb IDs)
-- ============================================================

CREATE DATABASE IF NOT EXISTS amsterdam_airbnb
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE amsterdam_airbnb;

-- Drop child tables first if re-running from scratch
DROP TABLE IF EXISTS reviews;
DROP TABLE IF EXISTS calendar_monthly;
DROP TABLE IF EXISTS listings;

-- ------------------------------------------------------------
-- 1. LISTINGS (10,612 rows | 68 curated columns)
-- ------------------------------------------------------------
CREATE TABLE listings (
    listing_id                                      BIGINT NOT NULL,
    `name`                                          TEXT,
    host_id                                         BIGINT NOT NULL,
    host_name                                       VARCHAR(255),
    hosts_time_as_host_years                        DECIMAL(6,2),
    host_is_superhost                               TINYINT,
    host_identity_verified                          TINYINT,
    host_has_profile_pic                            TINYINT,
    host_segment                                    VARCHAR(50),
    calculated_host_listings_count                  INT,
    calculated_host_listings_count_entire_homes     INT,
    calculated_host_listings_count_private_rooms    INT,
    calculated_host_listings_count_shared_rooms     INT,
    neighbourhood_cleansed                          VARCHAR(100),
    latitude                                        DECIMAL(10,7),
    longitude                                       DECIMAL(10,7),
    property_type                                   VARCHAR(100),
    room_type                                       VARCHAR(50),
    accommodates                                    INT,
    bedrooms                                        DECIMAL(5,1),
    beds                                            DECIMAL(5,1),
    amenities_count                                 INT,
    quoted_price_eur                                DECIMAL(12,2),
    pre_discount_price_eur                          DECIMAL(12,2),
    has_price                                       TINYINT,
    is_price_outlier_p99                            TINYINT,
    price_tier                                      VARCHAR(50),
    quote_currency                                  CHAR(3),
    quote_has_discount                              TINYINT,
    quote_discount_amount_eur                       DECIMAL(12,2),
    quote_discount_pct                              DECIMAL(6,2),
    quote_discount_type                             VARCHAR(255),
    quote_is_monthly_priced                         TINYINT,
    quote_checkin_month                             CHAR(7),
    quote_nights                                    INT,
    price_quote_checkin_date                        DATE,
    price_quote_checkout_date                       DATE,
    price_quote_total_price                         DECIMAL(12,2),
    quote_has_cleaning_fee                          TINYINT,
    quote_has_service_fee                           TINYINT,
    quote_has_taxes                                 TINYINT,
    minimum_nights                                  INT,
    maximum_nights                                  BIGINT,
    has_availability                                TINYINT,
    availability_30                                 INT,
    availability_60                                 INT,
    availability_90                                 INT,
    availability_365                                INT,
    listing_status                                  VARCHAR(60),
    estimated_occupancy_l365d                       INT,
    estimated_revenue_l365d                         DECIMAL(14,2),
    number_of_reviews                               INT,
    number_of_reviews_ltm                           INT,
    number_of_reviews_l30d                          INT,
    reviews_per_month                               DECIMAL(8,2),
    first_review                                    DATE,
    last_review                                     DATE,
    review_scores_rating                            DECIMAL(4,2),
    review_scores_accuracy                          DECIMAL(4,2),
    review_scores_cleanliness                       DECIMAL(4,2),
    review_scores_checkin                           DECIMAL(4,2),
    review_scores_communication                     DECIMAL(4,2),
    review_scores_location                          DECIMAL(4,2),
    review_scores_value                             DECIMAL(4,2),
    license_clean                                   VARCHAR(100),
    license_status                                  VARCHAR(50),
    last_scraped                                    DATE,
    calendar_last_scraped                           DATE,
    PRIMARY KEY (listing_id),
    INDEX idx_listings_neighbourhood (neighbourhood_cleansed),
    INDEX idx_listings_host (host_id),
    INDEX idx_listings_status (listing_status),
    INDEX idx_listings_license (license_status),
    INDEX idx_listings_room_type (room_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 2. CALENDAR_MONTHLY (137,956 rows | listing_id x year_month)
-- ------------------------------------------------------------
CREATE TABLE calendar_monthly (
    listing_id          BIGINT NOT NULL,
    `year_month`        CHAR(7) NOT NULL,
    days_total          TINYINT UNSIGNED NOT NULL,
    days_available      TINYINT UNSIGNED NOT NULL,
    days_unavailable    TINYINT UNSIGNED NOT NULL,
    pct_unavailable     DECIMAL(5,2) NOT NULL,
    avg_min_nights      DECIMAL(10,1) NOT NULL,
    max_min_nights      INT NOT NULL,
    PRIMARY KEY (listing_id, `year_month`),
    INDEX idx_cal_year_month (`year_month`),
    CONSTRAINT fk_cal_listing
        FOREIGN KEY (listing_id) REFERENCES listings(listing_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------------------------------------------------------------
-- 3. REVIEWS (571,927 rows | composite PK handles reused review IDs)
-- ------------------------------------------------------------
CREATE TABLE reviews (
    listing_id          BIGINT NOT NULL,
    review_id           BIGINT NOT NULL,
    review_date         DATE NOT NULL,
    review_year_month   CHAR(7) NOT NULL,
    reviewer_id         BIGINT NOT NULL,
    reviewer_name       VARCHAR(255) NOT NULL,
    has_comment         TINYINT NOT NULL,
    comment_length      INT NOT NULL,
    is_shared_review_id TINYINT NOT NULL,
    PRIMARY KEY (listing_id, review_id),
    INDEX idx_reviews_review_id (review_id),
    INDEX idx_reviews_year_month (review_year_month),
    CONSTRAINT fk_rev_listing
        FOREIGN KEY (listing_id) REFERENCES listings(listing_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;