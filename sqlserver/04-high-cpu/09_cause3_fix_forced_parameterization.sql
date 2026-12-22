-- Cause 3: literals in the query text. SQL Server 2005+
-- The real fix is in the application: parameters (sp_executesql or prepared statements).
-- This database option is the fix when you can't change the code. It affects the whole database and removes the plans of the
-- database from the cache. Shared plans also bring parameter sniffing (cause 2): test first. To undo: SET PARAMETERIZATION SIMPLE.
ALTER DATABASE Sales SET PARAMETERIZATION FORCED;
