# Profiling findings

**Status:** Draft - 0.1

**Project name:** NYC Yellow Taxi Trip Analytics

**Repository:** 'NNikoletta/NYCYellowTaxiTripAnalytics'

This file intends to document the findings of all the profiling queries that can be found in '[sql/profiling](https://github.com/NNikoletta/NYCYellowTaxiTripAnalytics/blob/master/docs/profiling_findings.md)'

## 1. 001_profile_bronze_data.sql

To step into the next phase of the project, which is creating the staging/silver tables, the raw/bronze data needs to be profiled to
gain complete understanding of it.

### Attributes and data types
The first two queries are responsible for exploring the columns and the data stored in them. The results are
the following:

* **Trips data:**
 
| col_name             | data_type | comment |
|----------------------|-----------|---------|
| VendorID             | int       | NULL    |
| tpep_pickup_datetime | timestamp | NULL    |
| tpep_dropoff_date... | timestamp | NULL    |
| passenger_count      | bigint    | NULL    |
| trip_distance        | double    | NULL    |
| RatecodeID           | bigint    | NULL    |
| store_and_fwd_flag   | string    | NULL    |
| PULocationID         | int       | NULL    |
| DOLocationID         | int       | NULL    |
| payment_type         | bigint    | NULL    |
| fare_amount          | double    | NULL    |
| extra                | double    | NULL    |
| mta_tax              | double    | NULL    |
| tip_amount           | double    | NULL    |
| tolls_amount         | double    | NULL    |
| improvement_surch... | double    | NULL    |
| total_amount         | double    | NULL    |
| congestion_surcharge | double    | NULL    |
| Airport_fee          | double    | NULL    |
| cbd_congestion_fee   | double    | NULL    |

| VendorID | tpep_pickup_datetime | tpep_dropoff_datetime | passenger_count | trip_distance | RatecodeID | store_and_fwd_flag | PULocationID | DOLocationID | payment_type | fare_amount | extra | mta_tax | tip_amount | tolls_amount | improvement_surcharge | total_amount | congestion_surcharge | Airport_fee | cbd_congestion_fee |
|----------|----------------------|-----------------------|-----------------|---------------|------------|--------------------|--------------|--------------|--------------|-------------|-------|---------|------------|--------------|-----------------------|--------------|----------------------|-------------|--------------------|
| 1        | 2025-01-01 00:18:38  | 2025-01-01 00:26:59   | 1               | 1.6           | 1          | N                  | 229          | 237          | 1            | 10.0        | 3.5   | 0.5     | 3.0        | 0.0          | 1.0                   | 18.0         | 2.5                  | 0.0         | 0.0                |
| 1        | 2025-01-01 00:32:40  | 2025-01-01 00:35:13   | 1               | 0.5           | 1          | N                  | 236          | 237          | 1            | 5.1         | 3.5   | 0.5     | 2.02       | 0.0          | 1.0                   | 12.12        | 2.5                  | 0.0         | 0.0                |

Inspecting the instances as well as the set data types, one can see that the first two examples match the data types
defined by the architecture. This makes it reasonable to believe that every attribute is assigned the correct data type.
While other queries are needed to ensure there are no empty cells in the tables and the values are consistent,
when creating the staging tables, the data types can be preserved from the raw table.

* **Lookup data:**

| col_name     | data_type | comment |
|--------------|-----------|---------|
| LocationID   | string    | NULL    |
| Borough      | string    | NULL    |
| Zone         | string    | NULL    |
| service_zone | string    | NULL    |

| LocationID | Borough | Zone           | service_zone |
|------------|---------|----------------|--------------|
| 1          | EWR     | Newark Airport | EWR          |
| 2          | Queens  | Jamaica Bay    | Boro Zone    |

Unlike in the previous results, here one can notice that every attribute is assigned a string type, however the LocationID
is clearly an integer type. This attribute corresponds to the PU/DOLocation columns of the trips table
which are both integers. Based on the current observations and description of data on the TLC web page,
the LocationID attribute will be the base of a foreign key connection between the two tables. To make sure
this connection can be established, the type of the column needs to be converted to integer during staging.
In addition to this, due to its possible primary key nature, the attribute needs to be checked for duplicate as well as
null cells.

### Null cells

To ensure null constraints are added where needed, a null cells profiling is performed the results of which are
the following:

* **Trips data:**

| attribute_name       | null_count |
|----------------------|------------|
| VendorID             | 0          |
| tpep_pickup_datetime | 0          |
| tpep_dropoff_date... | 0          |
| passenger_count      | 540149     |
| trip_distance        | 0          |
| RatecodeID           | 540149     |
| store_and_fwd_flag   | 540149     |
| PULocationID         | 0          |
| DOLocationID         | 0          |
| payment_type         | 0          |
| fare_amount          | 0          |
| extra                | 0          |
| mta_tax              | 0          |
| tip_amount           | 0          |
| tolls_amount         | 0          |
| improvement_surch... | 0          |
| total_amount         | 0          |
| congestion_surcharge | 540149     |
| Airport_fee          | 540149     |
| cbd_congestion_fee   | 0          |

The null count data reveals quite a number of important observations. A total of five attributes have the same
number of null cells. This means this data was never recorded or reported and so it can and in this project will be 
handled as missing/incomplete data. When creating the staging tables, the null cells will be flagged as
'incomplete_record'. To determine which attributes require a not null constraint, it is crucial to understand
the data. While certain columns don't have any null records right now, they might have some the next month
(this project only focuses on data collected in January 2025, however, more data is available online).

Based on the data, attributes that cannot be null are the following: VendorID, tpep_pickup_datetime, tpep_dropoff_datetime,
trip_distance, PULocationID, DOLocationID, payment_type, fare_amount, total_amount. Without this information
the trip data cannot be valid.

* **Lookup data:**

| attribute_name | null_count |
|----------------|------------|
| LocationID     | 0          |
| Borough        | 0          |
| Zone           | 0          |
| service_zone   | 0          |

As expected due to the nature of the data stored in this table, it should not contain any null cells.

### Possible primary keys
A primary key cannot have duplicate values or null cells, in the previous query the latter have already been checked.
In this part the focus will be on finding the primary key of the tables.

* **Trip data:**

The trip data does not seem to have a conventional ID attribute. While reviewing the data, one can see that even a composite
key may not suffice as a unique identifier. That is why the profiling of this table will continue and an index may be created in
the future if there is a need for a unique identifier for every row.

* **Lookup data:**

Based on the nature of the attributes in this table, the most likely primary key is the LocationID column. It does not
contain any null cells, and now will be checked for duplicate values.

| number_of_rows | number_of_unique_ids |
|----------------|----------------------|
| 265            | 265                  |

There are no duplicate cells and based on other columns it is safe to assume that a composite key is not needed.
When creating the staging tables, the LocationID will be used as the primary key for the lookup table.

### Data anomalies

When collecting data it is often inevitable that data gets mixed up, receives the wrong label, or wrong record etc. 
To ensure there are no inconsistencies in the final curated dataset, 
various possible anomalies need to be filtered out in the early stages of data processing.

* **Trip data:**

| check_name                  | invalid_row_count |
|-----------------------------|-------------------|
| dropoff_before_pickup       | 124               |
| outside_of_month            | 22                |
| trip_over_24h               | 20                |
| zero_duration_trips         | 1927              |
| negative_total_amount       | 63037             |
| negative_credit_card_charge | 15                |

The table above is a result of multiple checks. The first one shows that there are 124 records, where the
time recorded at drop-off falls before the pickup time saved for the trip. The rows will be excluded as they
are a clear anomaly and cannot be treated as valid records. The records that show a trip that lasts over 24 hours
and records with a pickup time that is not in January will be treated the same. However, these rows will not be
completely discarded, they will remain in a quarantine table.

There are also trips that have a zero duration. As one can notice, this project did not mention deleting these
records. Because the table contains canceled trips, these records may be the result of those, however, their
exact source cannot be traced. That is why all zero-duration trips will be quarantined for a possible further examination,
but will not be part of the main analytics data. Based on the data dictionary, there is a flag for voided trips. Inspecting
the quarantined zero duration data for these flags is one of the further investigations.

Normally, one expects a positive value to be assigned to any fare/payment attributes, however, this dataset also
contains records of refunded trips which are saved with negative amounts. The last two rows of the table above
show that there are 63037 entries with a negative total amount and 15 of them are tied to credit card payments.
The last check shows that although there is a separate label for disputed trips, some refunds are recorded
as the negative of the original row. Discarding one or the other may distort the final metrics, thus they
will be kept in the main table for now, however, their presence needs to be taken into consideration during
future calculations. This query does not prove that every negative charge that does not have a disputed label
has a positive entry to "balance it". This needs to be checked separately and if there are any records with negative charges
that do not have a clear refund tie or label, they can be treated as anomalies.

* **Lookup data:**

The lookup data is small enough for manual profiling. There are no duplicate rows due to the distinct ID which was
established in an earlier profiling, and it does not contain any columns that might need to have constraints due to the
nature of the data.

#### Profiling negative amounts in the trips data

| check_name                          | result |
|-------------------------------------|--------|
| potential_pairs_no_duplicates       | 28326  |
| negative_total_amount_no_duplicates | 63037  |
| number_of_duplicates                | 0      |

The first check I want to focus on is the number of duplicate rows (3rd row in the table above). As one can see, there are 0.
The entries may get duplicated while retrying a data upload from the taxi, when merging pipelines,
when re-uploading data. Fortunately, there are no duplicates in this work, but if there were any they would
have to be quarantined. The reason behind this is the inability to 
determine whether two duplicate rows are a genuine coincidence of two trips being exactly the same, or there being
a data upload issue. Based on the records, it is more likely that the duplicates may be created during the data handling process.
While quarantining the same rows carry the limitation of excluding certain trips that might be genuine coincidences, the 
exclusion of these brings forward a smaller effect on the analytics, than the option of having duplicate entries. However, 
this is not an issue that one has to focus on when handling the data from January 2025.

The next two checks examine the rows with negative total amounts. For a strict examination
when looking for payment-refund pairs, an exact match needed to be established. The only exception is the payment type attribute.
For an exact pair to be found, every attribute needs to be the same, with any charge values being each others
reverse versions. Normally, the payment type for a refund is the same as the original payment type, however, based on the 
data dictionary, there is a separate flag for disputes. To ensure that these refunds find their pairs if they exist, the only
attribute that doesn't have to match is this specific column. 

Out of 63,037 negative charge entries only 28,326 potential candidate pairs can be established. However, the remaining
entries that do not have a "Dispute" label, must be preserved in quarantine and excluded from the main metrics pending investigation.
They may be refunds from trips that happened before the month we are focusing on and may be a valid part of the data, 
however, they must be first treated as unmatched negative amounts with unresolved explanations.

The established pairs need to be treated as one. When creating the analytic insights it is also important to remember the presence of the refunds.
When calculating metrics, they cannot be treated as physical trips that happened during the month. The 28,326 potential pairs
have to be treated as candidate pairs until the complete match is established. 

It is important to note, that in this query ABS() is used to find candidate pairs. This does not guarantee that
the monetary values of the pairs have opposite signs. To ensure the pairs adhere to the rules set out in the pipeline 
contract, these pairs need to be analyzed further.

#### Finding data with "Dispute" label in the unmatched negative total amount entries

While this check can be run together with the previous query, just for separation purposes it is handled as a 
new unit. The results are the following:

| check_name                       | result |
|----------------------------------|--------|
| unmatched_disputed_negative_rows | 20326  |

One can see that out of the 34,711 unmatched negative amount rows 20,326 are labeled as disputed. Based on this,
the remaining 14,385 entries will be quarantined.


