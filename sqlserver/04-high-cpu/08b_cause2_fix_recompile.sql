-- Cause 2, permanent fix B: a fresh plan on every execution. SQL Server 2005+
-- Compiling costs CPU on each call: good for a few calls per second, bad for hundreds.
USE Sales;
GO
CREATE OR ALTER PROCEDURE dbo.GetCustomerTotals @CustomerID int
AS
SET NOCOUNT ON;
SELECT COUNT(*) AS orders, SUM(Amount) AS amount, MAX(OrderDate) AS last_order
FROM dbo.Orders
WHERE CustomerID = @CustomerID
OPTION (RECOMPILE);
GO
