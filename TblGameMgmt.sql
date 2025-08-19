--Declare @templatesql varchar(8000)

DECLARE
	@FromDate	DATE	= '07/01/2025'
	,@ToDate	DATE	= '07/03/2025'
	,@ShowVoidedTransactions Bit	= 0

Declare @sql Nvarchar(MAX)

Declare @templatesql	nvarchar(4000)

Declare @executesql	nvarchar(4000)
Declare @b_IsIGTCTA		Bit = 1
Declare @b_IsBravo		Bit
Declare @SourceSystemId INT = 2
Declare @SqlTemplate    nvarchar(MAX)
Declare @InsertSQL NVarChar(Max)
Declare @LinkedServer NVarchar(50) = '[CTAReplSource]'
Declare @DatabaseName NVarchar(50) = '[RMCTARepl]'

/* Declare source system log variables */
DECLARE @RowCount       INT
DECLARE @ErrorCode      INT
DECLARE @ErrorCodeReturn    INT
DECLARE @ErrorMessage       NVARCHAR(MAX)
DECLARE @IsError        BIT
DECLARE @StartDate      DATETIME
DECLARE @Description        NVARCHAR(MAX)
/* Declare sql string variables*/

DECLARE @OuterSql               NVARCHAR(MAX)
DECLARE @ParameterList          NVARCHAR(MAX)
/* Declare/Set known variables */
DECLARE @errno                  INT = '60000'
DECLARE @CurrentTime            DATETIME = CURRENT_TIMESTAMP
DECLARE @errmsg                 VARCHAR(255)

-- Test T
If	OBJECT_ID('dbo.CasinoMaster') Is Not Null
And OBJECT_ID('dbo.TableFillInfo') Is Not Null
Begin	
	Exec('Select * From TableFillInfo')	
	Return
End


/*
Drop Table #TableFillInfo
Drop table #TransactionDenomBreakDown
*/


IF(OBJECT_ID('TempDB.. #TableFillInfo', 'U') IS NULL)
BEGIN
Create Table #TableFillInfo

	(
		DocumentID		Int Not Null,
		IsExternal		Bit Not Null,
		FillCredit		Varchar(100)	Not Null,
		Station			Varchar(100) Null,
		SerialNumber		BigInt	Null,
		IsVoided		Bit Not Null,
		VoidedDate		SmallDateTime	Null,
		StationType		Varchar(100)	Null,
		BarCode			Varchar(100)	Null,
		TransactionTotal	Money Not Null Default 0.0,
		Date			DateTime	Not Null,
		AccountingDate		SmallDateTime	Not Null,
		TableType		Varchar(10)	Null,
		CashierDesc		Varchar(100)	Null,
		UserIDAssigned		Varchar(100)	Null,
		CurDocTransStatus	int	Null,
		Game			Varchar(50)	Null,
		Shift			Varchar(50)	Null,



		Cage			Varchar(100)	Null,



		C_1			int	Not Null Default 0,



		C_2			int	Not Null Default 0,



		C_5			int	Not Null Default 0,



		C_10			int	Not Null Default 0,



		C_20			int	Not Null Default 0,



		C_50			int	Not Null Default 0,



		C_100			int	Not Null Default 0,



		Cn_01			int	Not Null Default 0,



		Cn_05			int	Not Null Default 0,



		Cn_10			int	Not Null Default 0,



		Cn_25			int	Not Null Default 0,



		Cn_50			int	Not Null Default 0,



		Cn_1			int	Not Null Default 0,



		Chp_25c			int	Not Null Default 0,



		Chp_50c			int	Not Null Default 0,



		Chp_1			int	Not Null Default 0,



		Chp_3			int	Not Null Default 0,



		Chp_5			int	Not Null Default 0,



		Chp_25			int	Not Null Default 0,



		Chp_100			int	Not Null Default 0,



		Chp_500			int	Not Null Default 0,



		Chp_1000		int	Not Null Default 0,



		plq_25			int	Not Null Default 0,



		plq_100			int	Not Null Default 0,



		plq_500			int	Not Null Default 0,



		plq_1000		int	Not Null Default 0



	)



END







if @b_IsIGTCTA = 1



Begin



Select @InsertSQL = N'



Insert #TableFillInfo



(



	DocumentID	,



	IsExternal	,



	FillCredit	,



	Station,



	--SerialNumber,



	IsVoided	,



	VoidedDate	,



	StationType	,



	BarCode		,



	TransactionTotal,



	Date		,



	AccountingDate	,



	TableType	,



	CashierDesc	,



	UserIDAssigned	,



	CurDocTransStatus,



	Game		,



	Shift		,



	Cage



)'







Select @Sql = N'



select	CompletedRecords.DocumentID



	,1



	,CompletedRecords.Description		Type



	,Convert(Varchar(100), '''')		Station



	,Convert(Bit, 0)			IsVoided



	,Convert(DateTime, null)		VoidedDate



	,StationType.Description		StationType



	,CONVERT(CHAR(14), replace(



		    ''*'' + ''FC'' + CONVERT(CHAR(10), SPACE(10-len(CompletedRecords.DocumentID)) + CONVERT(varchar, CompletedRecords.DocumentID)) + ''*''



		, '' '' , ''0''))



	,CompletedRecords.Amount		TransactionTotal



	,CompletedRecords.Date



	,CompletedRecords.AccountingDate



	,CompletedRecords.TableType



	,Convert(Varchar(255), '''') CashierDesc



	,CompletedRecords.UserIDAssigned,



	CompletedRecords.Status CurDocTransStatus,



	PitTableType.Description Game,



	CompletedRecords.[Shift],



	StationType.Description Cage



From	CTA.dbo.View_AllDocumentTrans CompletedRecords (NoLock)



Inner Join CTA.dbo.StationType StationType	(NoLock)	On StationType.StationTypeID = CompletedRecords.StationTypeID



--Inner Join CTA.dbo.Station Station (NoLock)	On Station.LocationID		= CompletedRecords.LocationID



Inner Join CTA.dbo.PitTableType	PitTableType (NoLock)	On PitTableType.TableType	= CompletedRecords.TableType



Where	CompletedRecords.AccountingDate		Between ''' + Convert(Varchar, @FromDate) + ''' and ''' + Convert(Varchar, @ToDate) + '''



And	CompletedRecords.Description		in(''Credit'', ''Fill'')



And	CompletedRecords.StatusDescription	= ''Complete''		-- Status = 6



--And	CompletedRecords.InOut			Is Not Null	-- This was to keep the records unique



And	CompletedRecords.TableType		is not null		-- Eliminates transfers



And	Not Exists	(



			Select	1



			From	CTA.dbo.View_AllDocumentTrans View_AllDocumentTrans (NoLock)



			Where	View_AllDocumentTrans.DocumentID	= CompletedRecords.DocumentID



			And	View_AllDocumentTrans.DocTransID	> CompletedRecords.DocTransID



			And	View_AllDocumentTrans.Description	In (''Credit'', ''Fill'')



			And	View_AllDocumentTrans.StatusDescription	= ''Complete''		-- Status = 6



			)'



End



---------------------------------



/* Execute Sidehatch procedure */



---------------------------------



EXEC dbo.spLoadData_Sidehatch



    @SourceSystemId     = @SourceSystemId



    ,@Sql               = @Sql



    ,@InsertSql         = @InsertSql



    ,@FromDate          = @FromDate



    ,@ToDate            = @ToDate



    ,@IsError           = @IsError OUT



    ,@ErrorCode         = @ErrorCode OUT



    ,@RowCount          = @RowCount OUT



    ,@ErrorMessage      = @ErrorMessage OUT











Create Table #View_AllDocumentTrans



(



	DocumentID Int Not Null,



	StatusDescription Varchar(50) Null,



	[Location] Varchar(50) Null, 



	[Date] SmallDateTime Null



)







Select @InsertSQL = N'



Insert #View_AllDocumentTrans 



(



	DocumentID, 



	StatusDescription,



	[Location], 



	[Date]



)



'







Select @sql = N'



Select 



	DocumentID, 



	StatusDescription,



	[Location], 



	[Date]



From	CTA.dbo.View_AllDocumentTrans CompletedRecords (NoLock)



Where	CompletedRecords.AccountingDate		Between ''' + Convert(Varchar, @FromDate) + ''' and ''' + Convert(Varchar, @ToDate) + '''



And		CompletedRecords.[StatusDescription] IN (''Submitted'', ''Voided'')



'







---------------------------------



/* Execute Sidehatch procedure */



---------------------------------



EXEC dbo.spLoadData_Sidehatch



    @SourceSystemId     = @SourceSystemId



    ,@Sql               = @Sql



    ,@InsertSql         = @InsertSql



    ,@FromDate          = @FromDate



    ,@ToDate            = @ToDate



    ,@IsError           = @IsError OUT



    ,@ErrorCode         = @ErrorCode OUT



    ,@RowCount          = @RowCount OUT



    ,@ErrorMessage      = @ErrorMessage OUT



IF @IsError = 1 GOTO Error







Update	CompletedRecord



Set	Station		= SubmittedRecord.Location



From	#TableFillInfo CompletedRecord



	Inner Join #View_AllDocumentTrans SubmittedRecord On SubmittedRecord.DocumentID = CompletedRecord.DocumentID



Where	SubmittedRecord.StatusDescription = 'Submitted' -- Status = 1







Create Table #DocumentTransaction



(



	DocumentID Int Not Null,



	DocTransID Int Null,



	ShiftID Int Null,



	Authorizer Varchar (50) Null,



	[Status] Int  Null, 



	UserIDAssigned Varchar (100) Null



)







Select @InsertSQL = N'



Insert #DocumentTransaction 



(



	DocumentID, 



	DocTransID,



	ShiftID, 



	[Status],



	UserIDAssigned



)'







Select @sql = N'



Select 



	DocumentID, 



	DocTransID,



	ShiftID,



	[Status],



	UserIDAssigned



From	CTA.dbo.DocumentTransaction DocumentTransaction (NoLock)



Where	DocumentTransaction.AccountingDate	Between ''' + Convert(Varchar, @FromDate) + ''' and ''' + Convert(Varchar, @ToDate) + '''



And		DocumentTransaction.UserIDAssigned IS NOT NULL



'







---------------------------------



/* Execute Sidehatch procedure */



---------------------------------



EXEC dbo.spLoadData_Sidehatch



    @SourceSystemId     = @SourceSystemId



    ,@Sql               = @Sql



    ,@InsertSql         = @InsertSql



    ,@FromDate          = @FromDate



    ,@ToDate            = @ToDate



    ,@IsError           = @IsError OUT



    ,@ErrorCode         = @ErrorCode OUT



    ,@RowCount          = @RowCount OUT



    ,@ErrorMessage      = @ErrorMessage OUT



IF @IsError = 1 GOTO Error







Create Table #Shift



(



	ShiftID Int Null,



	[Description] Varchar(10) Null



)







Select @InsertSQL = N'



Insert #Shift



(



	ShiftID, 



	[Description]



)'







Select @sql = N'



Select 



	ShiftID, 



	[Description]



From	CTA.dbo.[Shift] [Shift] (NoLock)'







---------------------------------



/* Execute Sidehatch procedure */



---------------------------------



EXEC dbo.spLoadData_Sidehatch



    @SourceSystemId     = @SourceSystemId



    ,@Sql               = @Sql



    ,@InsertSql         = @InsertSql



    ,@FromDate          = @FromDate



    ,@ToDate            = @ToDate



    ,@IsError           = @IsError OUT



    ,@ErrorCode         = @ErrorCode OUT



    ,@RowCount          = @RowCount OUT



    ,@ErrorMessage      = @ErrorMessage OUT



IF @IsError = 1 GOTO Error







-- Potawatomie has the shift correct on the original/first doc, but it gets set to All Shifts in later variations, so lets update to



-- the shift from that doc



Update #TableFillInfo



Set	[Shift] = Shft.[Description]



From	#TableFillInfo



	Inner Join #DocumentTransaction As OrgDocTrans (NoLock) On #TableFillInfo.DocumentID = OrgDocTrans.DocumentID



								And OrgDocTrans.DocTransID = 1



	Inner Join #Shift AS Shft (NOLOCK) ON Shft.ShiftID = OrgDocTrans.ShiftID







Update	CompletedRecord



Set	IsVoided	= 1



	,VoidedDate	= VoidedRecord.[Date]



From	#TableFillInfo CompletedRecord



	Inner Join #View_AllDocumentTrans VoidedRecord On VoidedRecord.DocumentID = CompletedRecord.DocumentID



Where	VoidedRecord.StatusDescription = 'Voided'	-- Status = 7







if IsNull(@ShowVoidedTransactions, 0) = 0



	delete #TableFillInfo Where isVoided = 1











Create Table #TransactionDenomBreakDown



(



	--ID			Int Identity,



	DD_DocumentID	Int Not Null,







	-- TenderType 1



	C_1			Int	Default 0.0,



	C_2			Int	Default 0.0,



	C_5			Int	Default 0.0,



	C_10		Int	Default 0.0,



	C_20		Int	Default 0.0,



	C_50		Int	Default 0.0,



	C_100		Int	Default 0.0,







	-- Tender Type 2



	Cn_01		Int	Default 0.0,



	Cn_05		Int	Default 0.0,



	Cn_10		Int	Default 0.0,



	Cn_25		Int	Default 0.0,



	Cn_50		Int	Default 0.0,



	Cn_1		Int	Default 0.0,







	-- TenderType 3



	Chp_25c		Int	Default 0.0,



	Chp_50c		Int	Default 0.0,



	Chp_1		Int	Default 0.0,



	Chp_3		Int	Default 0.0,



	Chp_5		Int	Default 0.0,



	Chp_25		Int	Default 0.0,



	Chp_100		Int	Default 0.0,



	Chp_500		Int	Default 0.0,



	Chp_1000	Int	Default 0.0,



	Chp_5000	Int	Default 0.0,



	TwentyFiveThousandDollarChip Int Default 0.0,



	OneHundredThousandDollarChip Int Default 0.0,



	TwoHundredFiftyThousandDollarChip Int Default 0.0,



	OneMillionDollarChip Int Default 0.0,







	-- TenderType 9



	plq_25		Int	Default 0.0,



	plq_100		Int	Default 0.0,



	plq_500		Int	Default 0.0,



	plq_1000	Int	Default 0.0,







	Chp2_5		Int	Default 0.0,







	NCVChp_25c		Int	Default 0.0,



	NCVChp_50c		Int	Default 0.0,



	NCVChp_1		Int	Default 0.0,



	NCVChp_3		Int	Default 0.0,



	NCVChp_5		Int	Default 0.0,



	NCVChp_10		Int	Default 0.0,



	NCVChp_25		Int	Default 0.0,



	NCVChp_100		Int	Default 0.0,



	NCVChp_500		Int	Default 0.0,



	NCVChp_1000	Int	Default 0.0



)







Create Table #DocumentBreakdown



(



	DocumentID Int Not Null,



	Cnt Varchar(10) Null,



	DenomID Int Null



)







Select @InsertSQL = N'



Insert #DocumentBreakdown



(



	DocumentID, 



	Cnt, 



	DenomID



)'







Select @sql = N'



Select Distinct



	DocumentBreakdown.DocumentID, 



	Cnt, 



	DenomID



From	CTA.dbo.DocumentBreakdown DocumentBreakdown (NoLock)



Inner Join CTA.dbo.View_AllDocumentTrans CompletedRecords (NoLock) On CompletedRecords.DocumentID = DocumentBreakdown.DocumentID



Where	CompletedRecords.AccountingDate		Between ''' + Convert(Varchar, @FromDate) + ''' and ''' + Convert(Varchar, @ToDate) + '''



And	CompletedRecords.Description		in(''Credit'', ''Fill'')



And	CompletedRecords.TableType		is not null		-- Eliminates transfers



'







---------------------------------



/* Execute Sidehatch procedure */



---------------------------------



EXEC dbo.spLoadData_Sidehatch



    @SourceSystemId     = @SourceSystemId



    ,@Sql               = @Sql



    ,@InsertSql         = @InsertSql



    ,@FromDate          = @FromDate



    ,@ToDate            = @ToDate



    ,@IsError           = @IsError OUT



    ,@ErrorCode         = @ErrorCode OUT



    ,@RowCount          = @RowCount OUT



    ,@ErrorMessage      = @ErrorMessage OUT



IF @IsError = 1 GOTO Error







Insert #TransactionDenomBreakDown



(



	DD_DocumentID



)



Select	DocumentID



From	#TableFillinfo



Where	Exists (



	Select	1 



	From	#DocumentBreakdown (NoLock)



	Where	#DocumentBreakdown.DocumentID = #TableFillinfo.DocumentID



			)







Create Table #Denom



(



	DenomID Int Not Null,



	TenderTypeID Int Null,



	[Value] Decimal (19,8) Null



)







Select @InsertSQL = N'



Insert #Denom



(



	DenomID, 



	TenderTypeID,



	[Value]



)'







Select @sql = N'



Select 



	DenomID, 



	TenderTypeID,



	[Value]



From	CTA.dbo.Denom Denom (NoLock)'







---------------------------------



/* Execute Sidehatch procedure */



---------------------------------



EXEC dbo.spLoadData_Sidehatch



    @SourceSystemId     = @SourceSystemId



    ,@Sql               = @Sql



    ,@InsertSql         = @InsertSql



    ,@FromDate          = @FromDate



    ,@ToDate            = @ToDate



    ,@IsError           = @IsError OUT



    ,@ErrorCode         = @ErrorCode OUT



    ,@RowCount          = @RowCount OUT



    ,@ErrorMessage      = @ErrorMessage OUT



IF @IsError = 1 GOTO Error











Select @templatesql = '



Update	#TransactionDenomBreakDown



Set	@@ColumnToUpdate@@ = DocumentBreakdown.Cnt



From	#TableFillinfo



	Inner Join #DocumentBreakdown DocumentBreakdown	(NOLOCK)	On DocumentBreakdown.DocumentID = #TableFillinfo.DocumentID



	Inner Join #Denom	InvItem	(NoLock)	On InvItem.DenomID		= DocumentBreakdown.DenomID 



Where	#TableFillinfo.DocumentID	= #TransactionDenomBreakDown.DD_DocumentID



And	@@DenomFilter@@



And	InvItem.TenderTypeID		= @@TenderTypeID@@'







---------------



-- Cash 1



---------------



Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'C_1')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '1' Else '''CASH''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 1.0')



Select @executesql = Replace(@executesql, '/*AdditionalOASISWhereClause*/', 'And InvItem.Name <> ''Coin''')  -- This clause only exists for IsIGTCTA = 0



--Select @executesql



Execute (@executesql)







Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'C_2')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '1' Else '''CASH''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 2.0')



Select @executesql = Replace(@executesql, '/*AdditionalOASISWhereClause*/', 'And InvItem.Name <> ''Coin''') -- This clause only exists for IsIGTCTA = 0



Execute (@executesql)







Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'C_5')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '1' Else '''CASH''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 5.0')



Select @executesql = Replace(@executesql, '/*AdditionalOASISWhereClause*/', 'And InvItem.Name <> ''Coin''') -- This clause only exists for IsIGTCTA = 0



Execute (@executesql)











Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'C_10')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '1' Else '''CASH''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 10.0')



Select @executesql = Replace(@executesql, '/*AdditionalOASISWhereClause*/', 'And InvItem.Name <> ''Coin''') -- This clause only exists for IsIGTCTA = 0



Execute (@executesql)











Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'C_20')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '1' Else '''CASH''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 20.0')



Select @executesql = Replace(@executesql, '/*AdditionalOASISWhereClause*/', 'And InvItem.Name <> ''Coin''') -- This clause only exists for IsIGTCTA = 0



Execute (@executesql)











Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'C_50')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '1' Else '''CASH''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 50.0')



Select @executesql = Replace(@executesql, '/*AdditionalOASISWhereClause*/', 'And InvItem.Name <> ''Coin''') -- This clause only exists for IsIGTCTA = 0



Execute (@executesql)











Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'C_100')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '1' Else '''CASH''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 100.0')



Select @executesql = Replace(@executesql, '/*AdditionalOASISWhereClause*/', 'And InvItem.Name <> ''Coin''') -- This clause only exists for IsIGTCTA = 0



Execute (@executesql)







--------------- 



-- Coin 2



---------------



Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'Cn_01')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', '2')



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 0.01')







Execute (@executesql)







Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'Cn_05')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', '2')



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 0.05')







Execute (@executesql)







Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'Cn_10')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', '2')



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 0.10')







Execute (@executesql)







Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'Cn_25')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', '2')



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 0.25')







Execute (@executesql)







Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'Cn_50')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', '2')



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 0.50')







Execute (@executesql)







Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'Cn_1')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', '2')



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 1.00')







Execute (@executesql)







---------------



-- Chip 3



---------------







Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'Chp_25c')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '3' Else '''CHIP''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 0.25')



Execute (@executesql)







Declare @50CentTenderType Varchar(20)







/*



If Exists (



	select 1



	From PB_Inventory INV



		Inner Join PB_InventoryItem InvItem ON InvItem.InventoryItem_ID = Inv.InventoryItem_ID



	Where	InvItem.Type = 'TOKEN'



	And		InvItem.Value = 0.50



	)



	Select @50CentTenderType = 'TOKEN' -- McAlester



Else */



	Select @50CentTenderType = 'TOKEN' -- Grant







Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'Chp_50c')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '3' Else '''' + @50CentTenderType + '''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 0.50')



Execute (@executesql)







Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'Chp_1')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '3' Else '''CHIP''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 1.0')



Execute (@executesql)



 



Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'Chp_3')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '3' Else '''CHIP''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 3.0')



Execute (@executesql)







Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'Chp_5')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '3' Else '''CHIP''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 5.0')



Execute (@executesql)







Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'Chp_25')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '3' Else '''CHIP''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 25.0')



Execute (@executesql)







Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'Chp_100')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '3' Else '''CHIP''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 100.0')



Execute (@executesql)







Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'Chp_500')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '3' Else '''CHIP''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 500.0')



Execute (@executesql)







Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'Chp_1000')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '3' Else '''CHIP''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 1000.0')



Execute (@executesql)







Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'Chp_5000')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '3' Else '''CHIP''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 5000.0')



Execute (@executesql)







Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'Chp2_5')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '3' Else '''CHIP''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 2.50')



Execute (@executesql)







Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'TwentyFiveThousandDollarChip')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '3' Else '''CHIP''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 25000.0')



Execute (@executesql)



Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'OneHundredThousandDollarChip')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '3' Else '''CHIP''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 100000.0')



Execute (@executesql)



Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'TwoHundredFiftyThousandDollarChip')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '3' Else '''CHIP''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 250000.0')



Execute (@executesql)



Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'OneMillionDollarChip')



Select @executesql = Replace(@executesql, '@@TenderTypeID@@', Case When @b_IsIGTCTA = 1 Then '3' Else '''CHIP''' End)



Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 1000000.0')



Execute (@executesql)



---------------



-- Plaque 9



---------------



if @b_IsIGTCTA = 1



Begin



	Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'plq_25')



	Select @executesql = Replace(@executesql, '@@TenderTypeID@@', '9')



	Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 25.0')



	Execute (@executesql)







	Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'plq_100')



	Select @executesql = Replace(@executesql, '@@TenderTypeID@@', '9')



	Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 100.0')



	Execute (@executesql)







	Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'plq_500')



	Select @executesql = Replace(@executesql, '@@TenderTypeID@@', '9')



	Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 500.0')



	Execute (@executesql)







	Select @executesql = Replace(@templatesql, '@@ColumnToUpdate@@', 'plq_1000')



	Select @executesql = Replace(@executesql, '@@TenderTypeID@@', '9')



	Select @executesql = Replace(@executesql, '@@DenomFilter@@', 'InvItem.Value			= 1000.0')



	Execute (@executesql)



End







Create Table #DocumentStatus



(



	[Status] Int Not Null,



	Authorizer Varchar(30) Null



)







Select @InsertSQL = N'



Insert #DocumentStatus



(



	[Status], 



	Authorizer



)'







Select @sql = N'



Select 



	[Status], 



	Authorizer



From	CTA.dbo.DocumentStatus DocumentStatus (NoLock)



Where [Status] = 1



'







---------------------------------



/* Execute Sidehatch procedure */



---------------------------------



EXEC dbo.spLoadData_Sidehatch



    @SourceSystemId     = @SourceSystemId



    ,@Sql               = @Sql



    ,@InsertSql         = @InsertSql



    ,@FromDate          = @FromDate



    ,@ToDate            = @ToDate



    ,@IsError           = @IsError OUT



    ,@ErrorCode         = @ErrorCode OUT



    ,@RowCount          = @RowCount OUT



    ,@ErrorMessage      = @ErrorMessage OUT



IF @IsError = 1 GOTO Error







Create Table #AbsUser



(



	FirstName Varchar (50) Null,



	LastName Varchar (50) Null, 



	UserID	Varchar (100) Null



)







Select @InsertSQL = N'



Insert #AbsUser



(



	FirstName, 



	LastName,



	UserID



)'







Select @sql = N'



Select Distinct



	FirstName, 



	LastName,



	UserID



From	CTA.dbo.AbsUser AbsUser (NoLock)



Inner Join CTA.dbo.View_AllDocumentTrans CompletedRecords (NoLock) On CompletedRecords.UserIDAssigned = AbsUser.UserID



Where	CompletedRecords.AccountingDate		Between ''' + Convert(Varchar, @FromDate) + ''' and ''' + Convert(Varchar, @ToDate) + '''



And	CompletedRecords.Description		in(''Credit'', ''Fill'')



And	CompletedRecords.TableType		is not null		-- Eliminates transfers



'







---------------------------------



/* Execute Sidehatch procedure */



---------------------------------



EXEC dbo.spLoadData_Sidehatch



    @SourceSystemId     = @SourceSystemId



    ,@Sql               = @Sql



    ,@InsertSql         = @InsertSql



    ,@FromDate          = @FromDate



    ,@ToDate            = @ToDate



    ,@IsError           = @IsError OUT



    ,@ErrorCode         = @ErrorCode OUT



    ,@RowCount          = @RowCount OUT



    ,@ErrorMessage      = @ErrorMessage OUT



IF @IsError = 1 GOTO Error











if @b_IsIGTCTA = 1



Begin



	Execute ('



	Update #TableFillinfo



	Set	CashierDesc = 



			    CONVERT



			    (



				VARCHAR(255),



			    CASE WHEN #TableFillinfo.CurDocTransStatus = 7 



						THEN 



							/*(



							SELECT Authorizer 



							FROM #DocumentStatus (NOLOCK) WHERE Status = 1



							) + '': '' +*/ ISNULL(#AbsUser.FirstName, SPACE(1)) + '' ''+ ISNULL(#AbsUser.LastName, SPACE(0)) 



			    ELSE



				(



				    isnull



				    (



					(



					    SELECT TOP 1 /*Authorizer + '': '' + */ ISNULL(f.FirstName, SPACE(1)) + '' ''+ ISNULL(f.LastName, SPACE(0)) --+ dbo.fn_AbsUserName (dt1.UserIDAssigned, 1, 1)



					    FROM #DocumentTransaction AS dt1 (NOLOCK)



					    JOIN #DocumentStatus AS dssub (NOLOCK) ON (dssub.Status = dt1.Status)



					    JOIN #AbsUser AS f ON (f.UserID = dt1.UserIDAssigned)



					    WHERE dt1.DocumentID = #TableFillinfo.DocumentID



					    AND dt1.UserIDAssigned IS NOT NULL



					    AND dt1.Status IN (2, 6)



					)



				    -- do this if above is null



				    , ''Unknown'' --(SELECT Authorizer FROM #DocumentStatus (NOLOCK) WHERE Status = CASE WHEN #TableFillinfo.InventoryType IN (9, 12) THEN 2 ELSE 6 END)



				    )



				)



			    END)



	From	#TableFillinfo



	Inner Join #AbsUser	On #AbsUser.userID = #TableFillInfo.UserIDAssigned



	')







	Exec ('



	Update #TableFillInfo



	Set	SerialNumber = Convert(Int, Right(Replace(Replace(BarCode, ''*FC'', ''''), ''*'', ''''), 5))



	Where	TransactionTotal <> 0.0



	')



End











If @IsError = 1



Begin



 ERROR:



	Select @errmsg = 'ERROR: ' + @errmsg + ' ErrorNumber: ' + CONVERT(Varchar(30), @errno)



	Raiserror(@errmsg, 11,  -1)



End



Else



 -- Return the data



 Select #TableFillInfo.DocumentID



	,Convert(bit, 1) IsExternal



	,Case When RTrim(LTrim(#TableFillInfo.FillCredit)) = 'FILL' then 'Fill' else 'Credit' End FillCredit



	,#TableFillInfo.SerialNumber



	,Convert(bit, #TableFillInfo.IsVoided) IsVoided



	,Case When RTrim(LTrim(#TableFillInfo.FillCredit)) = 'FILL' then 'Fill' else 'Credit' End Type



	,RTRIM(LTRIM(#TableFillInfo.Station)) Station



	--,#TableFillInfo.IsVoided



	,#TableFillInfo.VoidedDate



	,#TableFillInfo.StationType



	,#TableFillInfo.BarCode



	,#TableFillInfo.TransactionTotal



	,#TableFillInfo.Date



	,#TableFillInfo.AccountingDate



	,#TableFillInfo.TableType



	,#TableFillInfo.CashierDesc



	,#TableFillInfo.UserIDAssigned



	,#TableFillInfo.CurDocTransStatus



	,#TableFillInfo.Game



	,#TableFillInfo.[Shift]



	,#TableFillInfo.Cage



	



	,DD.*



	,#TableFillInfo.TransactionTotal NCVTransactionTotal -- TODO



 From	#TableFillInfo



	Left Outer Join #TransactionDenomBreakDown	DD On DD.DD_DocumentID = #TableFillInfo.DocumentID



 Where	#TableFillInfo.TransactionTotal <> 0.0



 Order by #TableFillInfo.DocumentID











 -- Select * from #TableFillInfo



--Drop Table #TableFillInfo



--Drop table #TransactionDenomBreakDown



--Drop Table #AbsUser



--Drop Table #Denom



--Drop Table #DocumentBreakdown



--Drop Table #DocumentStatus



--Drop Table #DocumentTransaction



--Drop Table #Shift



--Drop Table #View_AllDocumentTrans







