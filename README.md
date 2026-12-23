# Procurement & Supplier Spend Analysis

**Where did California's IT goods order value increase at year end?** June accounted for $171.88 million of the $523.25 million recorded in FY 2014–15. Two departments explain almost 44% of the increase from May.

![Monthly IT goods order value and the two departments behind the largest increases](docs/monthly.png)

[Seven SQL queries](sql/03_analysis.sql) · [Supplier ranking](results/suppliers.csv) · [May versus June](results/june.csv) · [Orders to review](results/review.csv)

## What the numbers show

| Question | Result |
|---|---|
| How many records are included? | 16,841 purchase order lines from 82 departments |
| Who ranked first among named suppliers? | Motorola Solutions, $51.40m or 9.82% of total value |
| How much did the monthly amount rise? | $47.32m in May to $171.88m in June, a $124.56m increase |
| Which departments contributed the largest increases? | State Hospitals, $28.59m, and Corrections and Rehabilitation, $26.16m |
| What needs a second look? | 2,297 lines triggered at least one data check |

I would start with the June orders for those two departments and compare approval dates with the dates staff entered the records. The chart uses creation month. A batch of late entries could also produce a spike, so this alone cannot establish a surge in demand. Order values are commitments. The data does not establish when money changed hands.

## Run in SQL Server Management Studio

Create an empty practice database, select it in SSMS and run these three files in order in that database. The data is included. No Python installation or file path edits are needed for the SQL work.

1. [01_tables.sql](sql/01_tables.sql) creates Department, Supplier and OrderLine.
2. [02_load.sql](sql/02_load.sql) loads the included snapshot. Run this file once.
3. [03_analysis.sql](sql/03_analysis.sql) contains the seven queries. Highlight one query at a time in SSMS and press F5. The first result should be 16,841 lines, 82 departments and $523,249,424.86.

The [result files](results/) show the expected output. Supplier and exception previews are limited to 20 rows. The queries return the full lists. To review this project quickly, start with queries 4 and 7.

## How the SQL works

- **OrderLine** stores a source line. The same purchase order number can occur on several lines. Keep every line when summing amounts. Count distinct order references within a department only.
- **Supplier** joins by SupplierID. Code 0 covers unknown suppliers. Their amounts remain in the overall total. Query 2 ranks known suppliers with DENSE_RANK and divides each total by the full portfolio value.
- **Department** joins by DepartmentID. Query 4 uses LAG to compare adjacent months. All 12 months are present. Query 7 uses CASE to compare May and June within each department.

The review flags cover 1,072 missing purchase dates, 420 unknown supplier lines, 245 negative values and 689 zero values. They overlap. For example, line 190144 lacks both a purchase date and an identified supplier. Removing every flagged line would discard valid orders and possible adjustments. Check the largest exceptions against the original PO first.

## Data source and preparation

California Department of General Services, [Purchase Order Data 2012–2015](https://data.ca.gov/%40california-department-of-general-services/purchase-order-data). The source has 344,504 records. This extract keeps only IT Goods in FY 2014–15. Values in parentheses become negatives. Integer cents preserve the original precision. A line ID refers to the original record position, starting at 1 after the header.

The [CSV files](data/) and SQL loader are snapshots of the same data. To inspect the transformations, [prepare.py](prepare.py) recreates the CSVs from the original download with Python and pandas. Run `python prepare.py "path/to/source.csv"` from the repository root. It does not overwrite the packaged SQL loader or results.

The analysis was checked with SQLite using the same queries after removing the dbo prefix. Microsoft ScriptDom checked SQL Server syntax. Run the scripts in SSMS to confirm native execution.
