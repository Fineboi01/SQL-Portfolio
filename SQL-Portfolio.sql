-- SECTION 1: JOIN QUERIES

-- Query 1: Customers and Their Total Orders
-- Which customers have placed orders, and what is their total order amount?

SELECT 
    p.FirstName,
    p.LastName,
    c.AccountNumber,
    COUNT(soh.SalesOrderID) AS TotalOrders,
    SUM(soh.TotalDue) AS TotalAmountDue
FROM Sales.Customer c
JOIN Person.Person p ON c.PersonID = p.BusinessEntityID
JOIN Sales.SalesOrderHeader soh ON c.CustomerID = soh.CustomerID
GROUP BY p.FirstName, p.LastName, c.AccountNumber
ORDER BY TotalAmountDue DESC;


-- Query 2: Products with Their Category and Subcategory
-- What are all products along with their subcategory and category?

SELECT 
    p.Name AS ProductName,
    p.ListPrice,
    ps.Name AS Subcategory,
    pc.Name AS Category
FROM Production.Product p
JOIN Production.ProductSubcategory ps ON p.ProductSubcategoryID = ps.ProductSubcategoryID
JOIN Production.ProductCategory pc ON ps.ProductCategoryID = pc.ProductCategoryID
ORDER BY pc.Name, ps.Name, p.Name;


-- Query 3: Sales Orders with Employee Information
-- Which employees made sales and how many orders did each close?

SELECT 
    p.FirstName,
    p.LastName,
    e.JobTitle,
    COUNT(soh.SalesOrderID) AS NumberOfOrders,
    SUM(soh.SubTotal) AS TotalSales
FROM HumanResources.Employee e
JOIN Person.Person p ON e.BusinessEntityID = p.BusinessEntityID
JOIN Sales.SalesOrderHeader soh ON e.BusinessEntityID = soh.SalesPersonID
GROUP BY p.FirstName, p.LastName, e.JobTitle
ORDER BY TotalSales DESC;


-- Query 4: Products Never Ordered
-- Which products exist in the catalog but have never been ordered?

SELECT 
    p.ProductID,
    p.Name AS ProductName,
    p.ListPrice,
    p.Color
FROM Production.Product p
LEFT JOIN Sales.SalesOrderDetail sod ON p.ProductID = sod.ProductID
WHERE sod.SalesOrderID IS NULL
ORDER BY p.Name;


-- Query 5: Customers with Their Address Information
-- What are the full names and addresses of all customers?

SELECT 
    p.FirstName,
    p.LastName,
    a.AddressLine1,
    a.City,
    sp.Name AS StateProvince,
    cr.Name AS Country,
    a.PostalCode
FROM Person.Person p
JOIN Person.BusinessEntityAddress bea ON p.BusinessEntityID = bea.BusinessEntityID
JOIN Person.Address a ON bea.AddressID = a.AddressID
JOIN Person.StateProvince sp ON a.StateProvinceID = sp.StateProvinceID
JOIN Person.CountryRegion cr ON sp.CountryRegionCode = cr.CountryRegionCode
ORDER BY cr.Name, sp.Name, a.City;


-- Query 6: Orders with Product Details
-- What products were included in each order and at what price?

SELECT 
    soh.SalesOrderNumber,
    soh.OrderDate,
    p.Name AS ProductName,
    sod.OrderQty,
    sod.UnitPrice,
    sod.LineTotal
FROM Sales.SalesOrderHeader soh
JOIN Sales.SalesOrderDetail sod ON soh.SalesOrderID = sod.SalesOrderID
JOIN Production.Product p ON sod.ProductID = p.ProductID
ORDER BY soh.OrderDate DESC, soh.SalesOrderNumber;


-- Query 7: Employees and Their Departments
-- Which department does each employee work in, and since when?

SELECT 
    p.FirstName,
    p.LastName,
    e.JobTitle,
    d.Name AS Department,
    d.GroupName AS DepartmentGroup,
    edh.StartDate
FROM HumanResources.Employee e
JOIN Person.Person p ON e.BusinessEntityID = p.BusinessEntityID
JOIN HumanResources.EmployeeDepartmentHistory edh ON e.BusinessEntityID = edh.BusinessEntityID
JOIN HumanResources.Department d ON edh.DepartmentID = d.DepartmentID
WHERE edh.EndDate IS NULL   
ORDER BY d.Name, p.LastName;


-- Query 8: Top Selling Products by Revenue
-- Which products have generated the most revenue overall?

SELECT 
    p.Name AS ProductName,
    pc.Name AS Category,
    SUM(sod.OrderQty) AS TotalUnitsSold,
    SUM(sod.LineTotal) AS TotalRevenue
FROM Production.Product p
JOIN Sales.SalesOrderDetail sod ON p.ProductID = sod.ProductID
JOIN Production.ProductSubcategory ps ON p.ProductSubcategoryID = ps.ProductSubcategoryID
JOIN Production.ProductCategory pc ON ps.ProductCategoryID = pc.ProductCategoryID
GROUP BY p.Name, pc.Name
ORDER BY TotalRevenue DESC;



-- SECTION 2: SUBQUERY QUERIES

-- Query 9: Customers Who Spent More Than Average
-- Which customers have a total spend above the overall customer average?

SELECT 
    p.FirstName,
    p.LastName,
    c.AccountNumber,
    SUM(soh.TotalDue) AS TotalSpend
FROM Sales.Customer c
JOIN Person.Person p ON c.PersonID = p.BusinessEntityID
JOIN Sales.SalesOrderHeader soh ON c.CustomerID = soh.CustomerID
GROUP BY p.FirstName, p.LastName, c.AccountNumber
HAVING SUM(soh.TotalDue) > (
    SELECT AVG(CustomerTotal)
    FROM (
        SELECT CustomerID, SUM(TotalDue) AS CustomerTotal
        FROM Sales.SalesOrderHeader
        GROUP BY CustomerID
    ) AS CustomerSums
)
ORDER BY TotalSpend DESC;


-- Query 10: Products Priced Above Their Category Average
-- Which products are more expensive than the average price in their category?

SELECT 
    p.Name AS ProductName,
    pc.Name AS Category,
    p.ListPrice,
    (
        SELECT AVG(p2.ListPrice)
        FROM Production.Product p2
        JOIN Production.ProductSubcategory ps2 ON p2.ProductSubcategoryID = ps2.ProductSubcategoryID
        WHERE ps2.ProductCategoryID = pc.ProductCategoryID
    ) AS CategoryAvgPrice
FROM Production.Product p
JOIN Production.ProductSubcategory ps ON p.ProductSubcategoryID = ps.ProductSubcategoryID
JOIN Production.ProductCategory pc ON ps.ProductCategoryID = pc.ProductCategoryID
WHERE p.ListPrice > (
    SELECT AVG(p2.ListPrice)
    FROM Production.Product p2
    JOIN Production.ProductSubcategory ps2 ON p2.ProductSubcategoryID = ps2.ProductSubcategoryID
    WHERE ps2.ProductCategoryID = pc.ProductCategoryID
)
ORDER BY pc.Name, p.ListPrice DESC;


-- Query 11: Employees Who Earn More Than Their Department Average
-- Which employees have a pay rate higher than the average in their department?

SELECT 
    p.FirstName,
    p.LastName,
    d.Name AS Department,
    eph.Rate AS HourlyRate
FROM HumanResources.Employee e
JOIN Person.Person p ON e.BusinessEntityID = p.BusinessEntityID
JOIN HumanResources.EmployeeDepartmentHistory edh ON e.BusinessEntityID = edh.BusinessEntityID
JOIN HumanResources.Department d ON edh.DepartmentID = d.DepartmentID
JOIN HumanResources.EmployeePayHistory eph ON e.BusinessEntityID = eph.BusinessEntityID
WHERE edh.EndDate IS NULL
  AND eph.RateChangeDate = (
      SELECT MAX(eph2.RateChangeDate)
      FROM HumanResources.EmployeePayHistory eph2
      WHERE eph2.BusinessEntityID = e.BusinessEntityID
  )
  AND eph.Rate > (
      SELECT AVG(eph3.Rate)
      FROM HumanResources.EmployeePayHistory eph3
      JOIN HumanResources.EmployeeDepartmentHistory edh3 
          ON eph3.BusinessEntityID = edh3.BusinessEntityID
      WHERE edh3.DepartmentID = edh.DepartmentID
        AND edh3.EndDate IS NULL
  )
ORDER BY d.Name, eph.Rate DESC;


-- Query 12: Most Recent Order for Each Customer
-- What was the last order date for each customer who has placed an order?

SELECT 
    p.FirstName,
    p.LastName,
    c.AccountNumber,
    soh.SalesOrderNumber,
    soh.OrderDate AS MostRecentOrderDate,
    soh.TotalDue
FROM Sales.SalesOrderHeader soh
JOIN Sales.Customer c ON soh.CustomerID = c.CustomerID
JOIN Person.Person p ON c.PersonID = p.BusinessEntityID
WHERE soh.OrderDate = (
    SELECT MAX(soh2.OrderDate)
    FROM Sales.SalesOrderHeader soh2
    WHERE soh2.CustomerID = soh.CustomerID
)
ORDER BY soh.OrderDate DESC;


-- Query 13: Products That Have Never Been in a Purchase Order
-- Which products have never been purchased from vendors?

SELECT 
    p.ProductID,
    p.Name AS ProductName,
    p.ListPrice
FROM Production.Product p
WHERE p.ProductID NOT IN (
    SELECT DISTINCT pod.ProductID
    FROM Purchasing.PurchaseOrderDetail pod
)
ORDER BY p.Name;


-- Query 14: Sales Territories with Above-Average Sales
-- Which territories exceeded the average territory sales?

SELECT 
    st.Name AS Territory,
    st.CountryRegionCode,
    SUM(soh.TotalDue) AS TotalSales
FROM Sales.SalesTerritory st
JOIN Sales.SalesOrderHeader soh ON st.TerritoryID = soh.TerritoryID
GROUP BY st.Name, st.CountryRegionCode
HAVING SUM(soh.TotalDue) > (
    SELECT AVG(TerritorySales)
    FROM (
        SELECT TerritoryID, SUM(TotalDue) AS TerritorySales
        FROM Sales.SalesOrderHeader
        GROUP BY TerritoryID
    ) AS TerritoryTotals
)
ORDER BY TotalSales DESC;


-- Query 15: Vendors Supplying the Most Product Types
-- Which vendors supply the widest variety of products?

SELECT 
    v.Name AS VendorName,
    v.CreditRating,
    (
        SELECT COUNT(DISTINCT pod.ProductID)
        FROM Purchasing.PurchaseOrderDetail pod
        JOIN Purchasing.PurchaseOrderHeader poh ON pod.PurchaseOrderID = poh.PurchaseOrderID
        WHERE poh.VendorID = v.BusinessEntityID
    ) AS UniqueProductsSupplied
FROM Purchasing.Vendor v
WHERE (
    SELECT COUNT(DISTINCT pod.ProductID)
    FROM Purchasing.PurchaseOrderDetail pod
    JOIN Purchasing.PurchaseOrderHeader poh ON pod.PurchaseOrderID = poh.PurchaseOrderID
    WHERE poh.VendorID = v.BusinessEntityID
) > 0
ORDER BY UniqueProductsSupplied DESC;


-- SECTION 3: COMBINED JOIN + SUBQUERY QUERIES


-- Query 16: High-Value Orders with Full Customer and Product Detail
-- What are the top 10 highest-value orders and what did they contain?


SELECT TOP 10
    soh.SalesOrderNumber,
    soh.OrderDate,
    p.FirstName + ' ' + p.LastName AS CustomerName,
    st.Name AS Territory,
    soh.TotalDue,
    (
        SELECT COUNT(*)
        FROM Sales.SalesOrderDetail sod2
        WHERE sod2.SalesOrderID = soh.SalesOrderID
    ) AS NumberOfLineItems
FROM Sales.SalesOrderHeader soh
JOIN Sales.Customer c ON soh.CustomerID = c.CustomerID
JOIN Person.Person p ON c.PersonID = p.BusinessEntityID
JOIN Sales.SalesTerritory st ON soh.TerritoryID = st.TerritoryID
ORDER BY soh.TotalDue DESC;


-- Query 17: Products with Inventory Below Reorder Point
-- Which products need restocking based on their inventory level?

SELECT 
    p.Name AS ProductName,
    p.SafetyStockLevel,
    p.ReorderPoint,
    (
        SELECT SUM(pi.Quantity)
        FROM Production.ProductInventory pi
        WHERE pi.ProductID = p.ProductID
    ) AS CurrentStock,
    pc.Name AS Category
FROM Production.Product p
JOIN Production.ProductSubcategory ps ON p.ProductSubcategoryID = ps.ProductSubcategoryID
JOIN Production.ProductCategory pc ON ps.ProductCategoryID = pc.ProductCategoryID
WHERE (
    SELECT ISNULL(SUM(pi.Quantity), 0)
    FROM Production.ProductInventory pi
    WHERE pi.ProductID = p.ProductID
) < p.ReorderPoint
ORDER BY CurrentStock ASC;


-- Query 18: Sales Performance by Salesperson Compared to Territory Average
-- How does each salesperson's performance compare to their territory's average?

SELECT 
    p.FirstName + ' ' + p.LastName AS SalesPerson,
    st.Name AS Territory,
    SUM(soh.TotalDue) AS PersonTotalSales,
    (
        SELECT AVG(PersonSales)
        FROM (
            SELECT soh2.SalesPersonID, SUM(soh2.TotalDue) AS PersonSales
            FROM Sales.SalesOrderHeader soh2
            WHERE soh2.TerritoryID = st.TerritoryID
            GROUP BY soh2.SalesPersonID
        ) AS TerritoryPersonSales
    ) AS TerritoryAvgSalesPerPerson
FROM Sales.SalesOrderHeader soh
JOIN Sales.SalesTerritory st ON soh.TerritoryID = st.TerritoryID
JOIN HumanResources.Employee e ON soh.SalesPersonID = e.BusinessEntityID
JOIN Person.Person p ON e.BusinessEntityID = p.BusinessEntityID
WHERE soh.SalesPersonID IS NOT NULL
GROUP BY p.FirstName, p.LastName, st.Name, st.TerritoryID
ORDER BY st.Name, PersonTotalSales DESC;
