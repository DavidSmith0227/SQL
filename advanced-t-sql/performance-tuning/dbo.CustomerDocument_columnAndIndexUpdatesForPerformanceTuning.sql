SET NOEXEC OFF;
SET ANSI_NULL_DFLT_ON ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET XACT_ABORT ON;


/*USE ?;*/

/******************************************************************************
Object:      [dbo].[entityDocument]
Description: Recreate the [documentName], [entityName], [processDate] and [categoryId]
             computed columns, with the two names as VARCHAR(300) instead of VARCHAR(MAX).
			 Add [categoryId] as a column.
			 Add nonclustered indexes on [entityId], [entityName] and [processDate].
Notes:
    - All four columns are PERSISTED computed columns (stored on disk).
    - Values longer than 300 characters are intentionally truncated.
    - The underlying JSON stored in [documentMetadataJSON] is not modified.
    - The script drops and recreates its own three indexes, so it can be rerun.
      Any other index or schema-bound object on these columns must be removed
      first and recreated afterward.

******************************************************************************/

GO
    /* Indexes must be dropped before the columns they depend on. */
    DROP INDEX IF EXISTS [IX_entityDocument_entityId] ON [dbo].[entityDocument];
    DROP INDEX IF EXISTS [IX_entityDocument_entityName] ON [dbo].[entityDocument];
    DROP INDEX IF EXISTS [IX_entityDocument_processDate] ON [dbo].[entityDocument];

    /* IF EXISTS applies to one column at a time, so it is repeated. */
    ALTER TABLE [dbo].[entityDocument]
        DROP COLUMN IF EXISTS [documentName],
             COLUMN IF EXISTS [entityName],
             COLUMN IF EXISTS [processDate],
             COLUMN IF EXISTS [categoryId];

    ALTER TABLE [dbo].[entityDocument]
        ADD
            [documentName] AS
				TRIM((CONVERT(
						VARCHAR(300),
						LEFT(JSON_VALUE([documentMetadataJSON], '$.documentname'),300)
						))
				) PERSISTED,
            [entityName] AS
				TRIM((CONVERT(
						VARCHAR(300),
						LEFT(JSON_VALUE([documentMetadataJSON], '$.entityname'),300)
						))
				) PERSISTED,
				[processDate] AS
				(
					CASE
						WHEN ISJSON([documentMetadataJSON]) = 1
						THEN
							COALESCE
							(
								-- ISO format: yyyy-mm-dd
								TRY_CONVERT
								(
									DATE,
									JSON_VALUE([documentMetadataJSON], '$.processDate'),
									126
								),

								-- US format: mm/dd/yyyy
								TRY_CONVERT
								(
									DATE,
									JSON_VALUE([documentMetadataJSON], '$.processDate'),
									101
								),

								-- Unix epoch milliseconds
								CASE
									WHEN TRY_CONVERT
										 (
											 BIGINT,
											 JSON_VALUE([documentMetadataJSON], '$.processDate')
										 ) IS NOT NULL
									THEN DATEADD
										 (
											 DAY,
											 TRY_CONVERT
											 (
												 BIGINT,
												 JSON_VALUE([documentMetadataJSON], '$.processDate')
											 ) / 86400000,
											 CONVERT(date, '19700101', 112)
										 )
								END
							)
					END
				) PERSISTED,
			[categoryId] AS TRY_CONVERT(INT, JSON_VALUE([documentMetadataJSON], '$.categoryId')) PERSISTED
			;
GO


/* Create separate nonclustered indexes for targeted lookups. */
/* ================================================================= */
	CREATE NONCLUSTERED INDEX [IX_entityDocument_entityId] ON [dbo].[entityDocument]
	(
	 [entityId] ASC
	)
	INCLUDE([documentId],[documentMetadataJSON],[processDate]) WITH (PAD_INDEX = OFF, STATISTICS_NORECOMPUTE = OFF, SORT_IN_TEMPDB = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, OPTIMIZE_FOR_SEQUENTIAL_KEY = OFF) ON [PRIMARY]
	GO


/* ================================================================= */
	CREATE NONCLUSTERED INDEX [IX_entityDocument_entityName]
	ON [dbo].[entityDocument] ([entityName] ASC);

	GO

/* ================================================================= */
	CREATE NONCLUSTERED INDEX [IX_entityDocument_processDate]
	ON [dbo].[entityDocument] ([processDate])
		INCLUDE([categoryId])
	GO



