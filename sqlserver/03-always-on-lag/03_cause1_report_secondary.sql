/* DBA Way #03 - Cause 1, step 1. Run on the SECONDARY: a very long report over dbo.Orders.
   Minimum version: SQL Server 2012, readable secondary (Enterprise edition; Developer in a lab).
   LAB ONLY: this query is designed not to finish. */
USE Sales;
GO
SELECT COUNT_BIG(*)
FROM dbo.Orders AS a
JOIN dbo.Orders AS b ON a.Amount * b.CustomerID > b.OrderID
OPTION (MAXDOP 1);
