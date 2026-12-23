-- Run once in a new practice database. A row in OrderLine represents one source line.
CREATE TABLE dbo.Department (
    DepartmentID int PRIMARY KEY,
    DepartmentName nvarchar(100) NOT NULL
);
CREATE TABLE dbo.Supplier (
    SupplierID int PRIMARY KEY,
    SupplierName nvarchar(120) NOT NULL
);
CREATE TABLE dbo.OrderLine (
    LineID int PRIMARY KEY,
    OrderNo nvarchar(50) NOT NULL,
    CreatedOn date NOT NULL,
    CreatedMonth char(7) NOT NULL,
    PurchasedOn date NULL,
    DepartmentID int NOT NULL REFERENCES dbo.Department(DepartmentID),
    SupplierID int NOT NULL REFERENCES dbo.Supplier(SupplierID),
    AmountCents bigint NOT NULL
);
