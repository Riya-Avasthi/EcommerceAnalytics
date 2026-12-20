USE EcommerceAnalytics;
GO

IF NOT EXISTS(
	SELECT 1 FROM sys.schemas WHERE name = 'dw'
)
BEGIN
	EXEC('CREATE SCHEMA dw');
END;
GO

SELECT name AS SchemaName FROM sys.schemas
WHERE name IN ('stg','dw');
GO