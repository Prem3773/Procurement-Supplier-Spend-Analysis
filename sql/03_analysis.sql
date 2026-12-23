-- 1. How much IT purchasing was recorded in the fiscal year?
SELECT COUNT(*) AS LineCount, COUNT(DISTINCT DepartmentID) AS Departments,
       SUM(AmountCents)/100.0 AS NetOrderUSD
FROM dbo.OrderLine;

-- 2. Which known suppliers account for the most order value?
-- Keep negative adjustments. Leave unknown suppliers out of the ranking.
WITH Spend AS (
    SELECT SupplierID, SUM(AmountCents) AS TotalCents
    FROM dbo.OrderLine
    WHERE SupplierID <> 0
    GROUP BY SupplierID
)
SELECT DENSE_RANK() OVER (ORDER BY p.TotalCents DESC) AS SupplierRank,
       s.SupplierName, p.TotalCents/100.0 AS NetOrderUSD,
       ROUND(100.0 * p.TotalCents / NULLIF((SELECT SUM(AmountCents) FROM dbo.OrderLine),0),2) AS SharePct
FROM Spend AS p
JOIN dbo.Supplier AS s ON p.SupplierID = s.SupplierID
ORDER BY SupplierRank, s.SupplierName;

-- 3. Which departments should the buyer talk to first?
SELECT d.DepartmentName, SUM(o.AmountCents)/100.0 AS NetOrderUSD,
       COUNT(DISTINCT o.OrderNo) AS DistinctReferences
FROM dbo.OrderLine AS o
JOIN dbo.Department AS d ON d.DepartmentID = o.DepartmentID
GROUP BY d.DepartmentID, d.DepartmentName
ORDER BY NetOrderUSD DESC, d.DepartmentName;

-- 4. Did order value rise at the end of the fiscal year?
-- CreatedMonth is complete. Some purchase dates are missing or outside the fiscal year.
WITH Monthly AS (
    SELECT CreatedMonth, SUM(AmountCents) AS NetCents
    FROM dbo.OrderLine
    GROUP BY CreatedMonth
)
SELECT CreatedMonth, NetCents/100.0 AS NetOrderUSD,
       (NetCents - LAG(NetCents) OVER (ORDER BY CreatedMonth))/100.0 AS ChangeUSD
FROM Monthly
ORDER BY CreatedMonth;

-- 5. What needs review? A row can trigger more than one flag.
SELECT SUM(CASE WHEN PurchasedOn IS NULL THEN 1 ELSE 0 END) AS MissingPurchaseDate,
       SUM(CASE WHEN SupplierID = 0 THEN 1 ELSE 0 END) AS UnknownSupplier,
       SUM(CASE WHEN AmountCents < 0 THEN 1 ELSE 0 END) AS NegativeLines,
       SUM(CASE WHEN AmountCents = 0 THEN 1 ELSE 0 END) AS ZeroLines,
       COUNT(*) AS FlaggedLines
FROM dbo.OrderLine
WHERE PurchasedOn IS NULL OR SupplierID = 0 OR AmountCents <= 0;

-- 6. Trace high-value exceptions back to a department and purchase reference.
SELECT o.LineID, d.DepartmentName, o.OrderNo, s.SupplierName,
       o.PurchasedOn, o.AmountCents/100.0 AS AmountUSD
FROM dbo.OrderLine AS o
JOIN dbo.Department AS d ON d.DepartmentID = o.DepartmentID
JOIN dbo.Supplier AS s ON s.SupplierID = o.SupplierID
WHERE o.PurchasedOn IS NULL OR o.SupplierID = 0 OR o.AmountCents <= 0
ORDER BY ABS(o.AmountCents) DESC, o.LineID;

-- 7. Which departments explain June's rise compared with May?
WITH Comparison AS (
    SELECT DepartmentID,
           SUM(CASE WHEN CreatedMonth = '2015-05' THEN AmountCents ELSE 0 END) AS MayCents,
           SUM(CASE WHEN CreatedMonth = '2015-06' THEN AmountCents ELSE 0 END) AS JuneCents
    FROM dbo.OrderLine
    WHERE CreatedMonth IN ('2015-05','2015-06')
    GROUP BY DepartmentID
)
SELECT d.DepartmentName, c.MayCents/100.0 AS MayUSD, c.JuneCents/100.0 AS JuneUSD,
       (c.JuneCents - c.MayCents)/100.0 AS IncreaseUSD
FROM Comparison AS c JOIN dbo.Department AS d ON d.DepartmentID = c.DepartmentID
ORDER BY IncreaseUSD DESC, d.DepartmentName;
