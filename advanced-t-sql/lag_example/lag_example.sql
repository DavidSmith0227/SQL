USE ProdRecordsTracking;
GO

SELECT
    dbo.Records.EntityId,
    dbo.Records.BatchId,
    dbo.Records.ConfigId,
    dbo.Records.ProcessDate,
    LAG(dbo.Records.ProcessDate) OVER (PARTITION BY dbo.Records.EntityId ORDER BY dbo.Records.ProcessDate) AS PreviousProcessDate,
    DATEDIFF(
			DAY, 
			LAG(dbo.Records.ProcessDate) OVER (PARTITION BY dbo.Records.EntityId ORDER BY dbo.Records.ProcessDate),
			dbo.Records.ProcessDate
		) AS DaysSincePreviousCommunication

FROM dbo.Records
ORDER BY
    dbo.Records.EntityId,
    dbo.Records.ProcessDate;