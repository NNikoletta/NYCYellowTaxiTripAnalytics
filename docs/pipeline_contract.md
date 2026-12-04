# NYC Yellow Taxi Trip Analytics: Pipeline contract

**Status:** Draft - 0.2

**Project name:** NYC Yellow Taxi Trip Analytics

**Repository:** 'NNikoletta/NYCYellowTaxiTripAnalytics'

## 1. Purpose
This file establishes the rules that apply throughout this project. The pipeline must adhere to the
following points which must be treated as the ground truth baseline.

## 2. Pipeline Contract

The following rules apply throughout this project:

1. The project is using only one month of NYC Yellow Taxi Trip data accessed from the [official TLC data page](https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page?utm_source=chatgpt.com).
2. The input is January 2025 yellow taxi Parquet and the taxi zone lookup CSV. 
3. Every data row must contain one source record. A unique trip identifier must not be assumed.
4. The outputs are bronze source tables, silver enriched trips, quarantined records, quality-check results, and gold analytical tables.
5. Reprocessing January must replace that month’s data rather than append another copy.
6. The analytical outputs must be the following:
    - Hourly demand: trip counts by pickup date and hour
    - Zone demand: trip counts by pickup zone and hour
    - Trip summaries: average duration, distance, and fare by pickup zone
7. Before analysis, the data needs to be profiled and any anomalies must be flagged and treated in the following manner:
    - Data falling outside of constraints of the month of January must be quarantined.
    - Records with a drop-off time before pick-up time must be quarantined.
    - Zero-duration trips must be quarantined and retained for further investigation. They will not be part of the
   main trip metrics.
    - Trips over 24h must be quarantined.
    - The charge amounts need to be profiled, any negative charges need to be further analyzed:
      * If a negative payment row has a positive counterpart that balances it out, the records may remain. However, they need to be paired to
      ensure the double record of the same trip is treated as one when creating analytic insights.
      * Candidate pairs must be analyzed further to ensure they are a perfect match to their counterpart, meaning every 
      monetary component has the opposite sign.
      * Negative payments must be treated as possible adjustments/refunds, and they may only remain in the main data pull
      if they have an exact positive counterpart or flagged as "Dispute".
      * The negative payment records that do not adhere to the rules set out above must be quarantined and treated as
      negative records with unresolved explanations.

