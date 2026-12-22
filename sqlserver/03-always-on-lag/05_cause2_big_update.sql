/* DBA Way #03 - Cause 2. Run on the PRIMARY: one large transaction over a slow link.
   Minimum version: SQL Server 2012. LAB ONLY (lab link limited to 20 Mbit/s, see README). */
USE Sales;
UPDATE dbo.Orders SET Notes = CONVERT(char(200), CONCAT(NEWID(), NEWID(), NEWID(), NEWID(), NEWID()));
