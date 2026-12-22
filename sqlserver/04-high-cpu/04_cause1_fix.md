# Cause 1: fix the type where the parameter is declared

| Client | Fix |
|---|---|
| .NET | `cmd.Parameters.Add("@code", SqlDbType.VarChar, 20).Value = code;` instead of `AddWithValue` |
| JDBC (Microsoft driver) | `sendStringParametersAsUnicode=false` in the connection string. It affects every string parameter: check the columns that really are `nvarchar` |
| Python (pyodbc) | `cursor.setinputsizes([(pyodbc.SQL_VARCHAR, 20, 0)])` (used in this lab) |
| Stored procedure or T-SQL you control | `WHERE TrackingCode = CONVERT(varchar(20), @code)`: converts the parameter, not the column |

Changing the column to `nvarchar` also works, but it rewrites the table and its indexes and takes a schema lock: plan a maintenance window.
