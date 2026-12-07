---------------------------------------------------
---ATTRIBUTES AND DATA TYPES
---------------------------------------------------
---Exploring the columns and their types in 'trips'
DESCRIBE nyc_taxi.bronze.trips;

SELECT * FROM nyc_taxi.bronze.trips limit 2;

---Exploring the columns and their types in 'lookup'
DESCRIBE nyc_taxi.bronze.lookup;

SELECT * FROM nyc_taxi.bronze.lookup limit 2;

---------------------------------------------------
---NULL CELLS
---------------------------------------------------
SELECT * FROM (
    SELECT
        COUNT_IF(VendorID IS NULL) AS VendorID,
        COUNT_IF(tpep_pickup_datetime IS NULL) AS tpep_pickup_datetime,
        COUNT_IF(tpep_dropoff_datetime IS NULL) AS tpep_dropoff_datetime,
        COUNT_IF(passenger_count IS NULL) AS passenger_count,
        COUNT_IF(trip_distance IS NULL) AS trip_distance,
        COUNT_IF(RatecodeID IS NULL) AS RatecodeID,
        COUNT_IF(store_and_fwd_flag IS NULL) AS store_and_fwd_flag,
        COUNT_IF(PULocationID IS NULL) AS PULocationID,
        COUNT_IF(DOLocationID IS NULL) AS DOLocationID,
        COUNT_IF(payment_type IS NULL) AS payment_type,
        COUNT_IF(fare_amount IS NULL) AS fare_amount,
        COUNT_IF(extra IS NULL) AS extra,
        COUNT_IF(mta_tax IS NULL) AS mta_tax,
        COUNT_IF(tip_amount IS NULL) AS tip_amount,
        COUNT_IF(tolls_amount IS NULL) AS tolls_amount,
        COUNT_IF(improvement_surcharge IS NULL) AS improvement_surcharge,
        COUNT_IF(total_amount IS NULL) AS total_amount,
        COUNT_IF(congestion_surcharge IS NULL) AS congestion_surcharge,
        COUNT_IF(Airport_fee IS NULL) AS Airport_fee,
        COUNT_IF(cbd_congestion_fee IS NULL) AS cbd_congestion_fee
    FROM nyc_taxi.bronze.trips
)
UNPIVOT(
    null_count FOR attribute_name IN (
            VendorID, tpep_pickup_datetime, tpep_dropoff_datetime, passenger_count, trip_distance, RatecodeID,
            store_and_fwd_flag, PULocationID, DOLocationID, payment_type, fare_amount, extra, mta_tax, tip_amount,
            tolls_amount, improvement_surcharge, total_amount, congestion_surcharge, Airport_fee, cbd_congestion_fee
    )
);

SELECT * FROM (
    SELECT
        COUNT_IF(LocationID IS NULL) AS LocationID,
        COUNT_IF(Borough IS NULL) AS Borough,
        COUNT_IF(Zone IS NULL) AS Zone,
        COUNT_IF(service_zone IS NULL) AS service_zone
    FROM nyc_taxi.bronze.lookup
)
UNPIVOT(
    null_count FOR attribute_name IN (
            LocationID, Borough, Zone, service_zone
    )
);

---------------------------------------------------
---DUPLICATES IN LOOKUP TABLE LOCATIONID ATTRIBUTE
---------------------------------------------------
SELECT
    COUNT(*) AS number_of_rows,
    COUNT(DISTINCT(LocationID)) AS number_of_unique_ids
FROM nyc_taxi.bronze.lookup;

---------------------------------------------------
---ANOMALIES
---------------------------------------------------
SELECT
    "dropoff_before_pickup" AS check_name,
    COUNT(*) AS invalid_row_count
FROM nyc_taxi.bronze.trips
WHERE tpep_dropoff_datetime < tpep_pickup_datetime

UNION ALL

SELECT
    "outside_of_month",
    COUNT(*)
FROM nyc_taxi.bronze.trips
WHERE tpep_pickup_datetime < '2025-01-01' OR tpep_pickup_datetime >= '2025-02-01'

UNION ALL

SELECT
    "trip_over_24h",
    COUNT(*)
FROM nyc_taxi.bronze.trips
WHERE tpep_dropoff_datetime > tpep_pickup_datetime + INTERVAL 24 HOURS

UNION ALL

SELECT
    "zero_duration_trips",
    COUNT(*)
FROM nyc_taxi.bronze.trips
WHERE tpep_pickup_datetime == tpep_dropoff_datetime

UNION ALL

SELECT
    "negative_total_amount",
    COUNT(*)
FROM nyc_taxi.bronze.trips
WHERE total_amount < 0

UNION ALL

SELECT
    "negative_credit_card_charge",
    COUNT(*)
FROM nyc_taxi.bronze.trips
WHERE total_amount < 0 AND payment_type == 1;

---------------------------------------------------
---PROFILING NEGATIVE AMOUNTS IN TRIPS DATA
---------------------------------------------------
WITH grouped_records AS (
    SELECT
        VendorID,
        tpep_pickup_datetime,
        tpep_dropoff_datetime,
        passenger_count,
        trip_distance,
        RatecodeID,
        store_and_fwd_flag,
        PULocationID,
        DOLocationID,
        ABS(CAST(fare_amount AS DECIMAL(18, 2))) AS fare_amount,
        ABS(CAST(extra AS DECIMAL(18, 2))) AS extra,
        ABS(CAST(mta_tax AS DECIMAL(18, 2))) AS mta_tax,
        ABS(CAST(tip_amount AS DECIMAL(18, 2))) AS tip_amount,
        ABS(CAST(tolls_amount AS DECIMAL(18, 2))) AS tolls_amount,
        ABS(CAST(improvement_surcharge AS DECIMAL(18, 2))) AS improvement_surcharge,
        ABS(CAST(total_amount AS DECIMAL(18, 2))) AS total_amount,
        ABS(CAST(congestion_surcharge AS DECIMAL(18, 2))) AS congestion_surcharge,
        ABS(CAST(Airport_fee AS DECIMAL(18, 2))) AS Airport_fee,
        ABS(CAST(cbd_congestion_fee AS DECIMAL(18, 2))) AS cbd_congestion_fee,
        COUNT_IF(total_amount < 0) AS negative_count,
        COUNT_IF(total_amount > 0) AS positive_count
    FROM (SELECT DISTINCT * FROM nyc_taxi.bronze.trips)
    GROUP BY
        VendorID,
        tpep_pickup_datetime,
        tpep_dropoff_datetime,
        passenger_count,
        trip_distance,
        RatecodeID,
        store_and_fwd_flag,
        PULocationID,
        DOLocationID,
        ABS(CAST(fare_amount AS DECIMAL(18, 2))),
        ABS(CAST(extra AS DECIMAL(18, 2))),
        ABS(CAST(mta_tax AS DECIMAL(18, 2))),
        ABS(CAST(tip_amount AS DECIMAL(18, 2))),
        ABS(CAST(tolls_amount AS DECIMAL(18, 2))),
        ABS(CAST(improvement_surcharge AS DECIMAL(18, 2))),
        ABS(CAST(total_amount AS DECIMAL(18, 2))),
        ABS(CAST(congestion_surcharge AS DECIMAL(18, 2))),
        ABS(CAST(Airport_fee AS DECIMAL(18, 2))),
        ABS(CAST(cbd_congestion_fee AS DECIMAL(18, 2)))
)
SELECT
    "potential_pairs_no_duplicates" as check_name,
    SUM(LEAST(negative_count, positive_count)) as result
FROM grouped_records

UNION ALL

SELECT
    "negative_total_amount_no_duplicates",
    COUNT(*)
FROM (SELECT DISTINCT * FROM nyc_taxi.bronze.trips)
WHERE total_amount < 0

UNION ALL

SELECT
    'number_of_duplicate_rows',
    (SELECT COUNT(*) FROM nyc_taxi.bronze.trips) - (SELECT COUNT(*) FROM (SELECT DISTINCT * FROM nyc_taxi.bronze.trips) AS unique_trips);

---------------------------------------------------
---FINDING DATA WITH "DISPUTE" LABEL IN THE UNMATCHED NEGATIVE TOTAL AMOUNT ENTRIES
---------------------------------------------------
WITH grouped_records AS (
    SELECT
        VendorID,
        tpep_pickup_datetime,
        tpep_dropoff_datetime,
        passenger_count,
        trip_distance,
        RatecodeID,
        store_and_fwd_flag,
        PULocationID,
        DOLocationID,
        ABS(CAST(fare_amount AS DECIMAL(18, 2))) AS fare_amount,
        ABS(CAST(extra AS DECIMAL(18, 2))) AS extra,
        ABS(CAST(mta_tax AS DECIMAL(18, 2))) AS mta_tax,
        ABS(CAST(tip_amount AS DECIMAL(18, 2))) AS tip_amount,
        ABS(CAST(tolls_amount AS DECIMAL(18, 2))) AS tolls_amount,
        ABS(CAST(improvement_surcharge AS DECIMAL(18, 2))) AS improvement_surcharge,
        ABS(CAST(total_amount AS DECIMAL(18, 2))) AS total_amount,
        ABS(CAST(congestion_surcharge AS DECIMAL(18, 2))) AS congestion_surcharge,
        ABS(CAST(Airport_fee AS DECIMAL(18, 2))) AS Airport_fee,
        ABS(CAST(cbd_congestion_fee AS DECIMAL(18, 2))) AS cbd_congestion_fee,
        COUNT_IF(total_amount > 0) AS positive_count,
        COUNT_IF(total_amount < 0 AND payment_type = 4) AS disputed_negative_count
    FROM (SELECT DISTINCT * FROM nyc_taxi.bronze.trips)
    GROUP BY
        VendorID,
        tpep_pickup_datetime,
        tpep_dropoff_datetime,
        passenger_count,
        trip_distance,
        RatecodeID,
        store_and_fwd_flag,
        PULocationID,
        DOLocationID,
        ABS(CAST(fare_amount AS DECIMAL(18, 2))),
        ABS(CAST(extra AS DECIMAL(18, 2))),
        ABS(CAST(mta_tax AS DECIMAL(18, 2))),
        ABS(CAST(tip_amount AS DECIMAL(18, 2))),
        ABS(CAST(tolls_amount AS DECIMAL(18, 2))),
        ABS(CAST(improvement_surcharge AS DECIMAL(18, 2))),
        ABS(CAST(total_amount AS DECIMAL(18, 2))),
        ABS(CAST(congestion_surcharge AS DECIMAL(18, 2))),
        ABS(CAST(Airport_fee AS DECIMAL(18, 2))),
        ABS(CAST(cbd_congestion_fee AS DECIMAL(18, 2)))
)
SELECT
    'unmatched_disputed_negative_rows' as check_name,
    COALESCE(SUM(disputed_negative_count), 0) as result
FROM grouped_records
WHERE positive_count = 0;
