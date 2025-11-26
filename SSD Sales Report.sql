-- ===========================================
-- SALES REGISTER (INVOICE + CREDIT NOTE)
-- Includes GST aggregation and customer type mapping
-- ===========================================
 
WITH GSTData AS (
    SELECT DISTINCT
        [Document No_],
        [No_] AS [iteamNo],
		
        MAX(CASE WHEN [GST Component Code] = 'CGST' THEN [GST _] ELSE 0 END) AS [CGST%],
        SUM(CASE WHEN [GST Component Code] = 'CGST' THEN [GST Amount] ELSE 0 END) AS [CGST Amount],
        MAX(CASE WHEN [GST Component Code] = 'SGST' THEN [GST _] ELSE 0 END) AS [SGST%],
        SUM(CASE WHEN [GST Component Code] = 'SGST' THEN [GST Amount] ELSE 0 END) AS [SGST Amount],
        MAX(CASE WHEN [GST Component Code] = 'IGST' THEN [GST _] ELSE 0 END) AS [IGST%],
        SUM(CASE WHEN [GST Component Code] = 'IGST' THEN [GST Amount] ELSE 0 END) AS [IGST Amount],
        MAX([GST Customer Type]) AS [GST Customer Type]
    FROM [SSD Live$Detailed GST Ledger Entry$db643212-b7fb-4dd4-b5a8-cb44ac714461]
    GROUP BY [Document No_], [No_]

)
 
-- ===========================================
-- SALES INVOICE SECTION
-- ===========================================
SELECT DISTINCT
    'Sales Invoice' AS [Sales Type],
    SIH.[Location Code] AS [Store’s Code],
    Loc.[Name] AS [Store’s Name],
    'Invoice' AS [Sales Type],
    SIHext.[Payment Method$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS [Payment Method],
    SIH.[No_] AS [Invoice/Credit Note No.],
    NULL AS [Original Invoice No.],
    SIH.[Sell-to Customer No_] AS [Customer Code],
    SIH.[Bill-to Name] AS [Billing Customer Name],
    SIH.[Ship-to Name] AS [Shipping Customer Name],
    SIHext.[Customer GST Reg_ No_$db643212-b7fb-4dd4-b5a8-cb44ac714461] AS [Customer GST No.],
    CTRY.[Name] AS [Shipping Country],
    ST.[Description] AS [Shipping State Name],
    SIH.[Posting Date] AS [Date of Invoice],
    CASE GSTD.[GST Customer Type]
        WHEN 0 THEN 'Null'
        WHEN 1 THEN 'Registered'
        WHEN 2 THEN 'Unregistered'
        WHEN 3 THEN 'Export'
        WHEN 4 THEN 'Deemed Export'
        WHEN 5 THEN 'Exempted'
        WHEN 6 THEN 'SEZ Development'
        WHEN 7 THEN 'SEZ Unit'
        ELSE 'Unknown'
    END AS [Customer Type],
    SILext.[Sales Person$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS [Associate Name],
    SILext.[order_id$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS [Order ID],
    SILext.[order_detail_id$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS [Order Detail ID],
    SIH.[Order Date] AS [Customer Order Date],
    ITM.[No_] AS [Bar Code],
    ITM.[No_ 2] AS [Old AZA Code],
    SIL.[Description] AS [Item Description],
    CAT.[Category Name],
    ITMST.[sub_category_name] AS [Sub Category Name],
    ITMST.[sub_sub_category_name] AS [Sub-Sub Category Name],
    Null AS [Purchase Type],
    VENext.[Parent Designer$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS [Parent Designer ID],
    VENext.[Parent Designer Name$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS [Parent Designer Name],
    ITMext.[Designer Code$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS [Designer Code],
    ITMext.[designerID$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS [designerID],
    Null AS [Designer Name],
    VENext.[Vendor Abbrevation$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS [Vendor Abbrevation],
    SILext.[HSN_SAC Code$db643212-b7fb-4dd4-b5a8-cb44ac714461] AS [HSN Code],
    ST.[Code] AS [Shipping State],
    SIH.[Ship-to Address] AS [Shipping Customer Address],
    SIL.[Quantity],
    SIH.[Currency Code],
    PL.[Order No_] AS [PO No.],
    CASE 
        WHEN SIH.[Currency Code] <> '' THEN 
            ROUND(PL.[Direct Unit Cost] / NULLIF(SIH.[Currency Factor], 0), 2)
        ELSE
	PL.[Direct Unit Cost] END AS [Cost],
    Null AS [Cost Inclusive GST],
    Null AS [MRP Inclusive GST],
    CASE 
        WHEN SIH.[Currency Code] <> '' THEN ROUND(SIL.[Unit Price], 1)
        ELSE 0
    END AS [Unit Price Foreign],

    -- Unit Price in INR
    CASE 
        WHEN SIH.[Currency Code] <> '' THEN 
            ROUND(SIL.[Unit Price] / NULLIF(SIH.[Currency Factor], 0), 2)
        ELSE
            SIL.[Unit Price]
    END AS [Unit Price INR],
    SIL.[Line Discount Amount] AS [Discount-FCY],
    (SIL.[Line Discount Amount]) AS [Discount in INR],
    SIL.[Amount] AS [Taxable Value-FCY],
    
	CASE 
        WHEN SIH.[Currency Code] <> '' THEN 
            ROUND(SIL.[Amount] / NULLIF(SIH.[Currency Factor], 0), 2)
        ELSE
            SIL.[Amount]
    END AS [Taxable Value in INR],
    
    GSTD.[CGST%],
    GSTD.[CGST Amount]*-1 AS [CGST Amount],
    GSTD.[SGST%],
    GSTD.[SGST Amount]*-1 AS [SGST Amount],
    GSTD.[IGST%],
    GSTD.[IGST Amount]*-1 AS [IGST Amount],
    SILext.[duties_and_taxes$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS [Duties and Taxes],

    (GSTD.[CGST Amount] + GSTD.[SGST Amount] + GSTD.[IGST Amount]) AS [Total GST Amount],
 CASE 
        WHEN SIH.[Currency Code] <> '' THEN 
            ROUND(SIL.[Amount] / NULLIF(SIH.[Currency Factor], 0), 2)
        ELSE
            ROUND(
                SIL.[Amount] 
                + ISNULL(GSTD.[CGST Amount], 0) * -1 
                + ISNULL(GSTD.[SGST Amount], 0) * -1 
                + ISNULL(GSTD.[IGST Amount], 0) * -1,
            2)
    END AS [Value Inclusive of Tax INR],

    -- Total Invoice Amount INR
    CASE 
        WHEN SIH.[Currency Code] <> '' THEN 
            ROUND(SIL.[Amount] / NULLIF(SIH.[Currency Factor], 0), 2)
        ELSE
            ROUND(
                SIL.[Amount] 
                + ISNULL(GSTD.[CGST Amount], 0) * -1 
                + ISNULL(GSTD.[SGST Amount], 0) * -1 
                + ISNULL(GSTD.[IGST Amount], 0) * -1
                + ISNULL(SILext.[duties_and_taxes$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1], 0),
            2)
    END AS [Total Invoice Amount INR]
FROM [SSD Live$Sales Invoice Header$437dbf0e-84ff-417a-965d-ed2bb9650972] AS SIH
LEFT JOIN [SSD Live$Sales Invoice Line$437dbf0e-84ff-417a-965d-ed2bb9650972] AS SIL
    ON SIL.[Document No_] = SIH.[No_]
	LEFT JOIN [SSD Live$Item$437dbf0e-84ff-417a-965d-ed2bb9650972] AS ITM
    ON SIL.[No_] = ITM.[No_]
LEFT JOIN GSTData AS GSTD
    ON SIL.[Document No_] = GSTD.[Document No_] and SIL.[No_] = GSTD.[iteamNo]
LEFT JOIN [SSD Live$Location$437dbf0e-84ff-417a-965d-ed2bb9650972] AS Loc
    ON SIH.[Location Code] = Loc.[Code]
LEFT JOIN [SSD Live$Country_Region$437dbf0e-84ff-417a-965d-ed2bb9650972] AS CTRY
    ON SIH.[Ship-to Country_Region Code] = CTRY.[Code]
LEFT JOIN [SSD Live$Sales Invoice Header$437dbf0e-84ff-417a-965d-ed2bb9650972$ext] AS SIHext
    ON SIL.[Document No_] = SIHext.[No_]
LEFT JOIN [SSD Live$State$d3c551dd-5903-4194-b153-04ced9d29a2c] AS ST
    ON ST.[Code] = SIHext.[GST Ship-to State Code$db643212-b7fb-4dd4-b5a8-cb44ac714461]

LEFT JOIN [SSD Live$Item$437dbf0e-84ff-417a-965d-ed2bb9650972$ext] AS ITMext
    ON SIL.[No_] = ITMext.[No_]
LEFT JOIN [SSD Live$Vendor$437dbf0e-84ff-417a-965d-ed2bb9650972$ext] AS VENext
    ON ITMext.[No_] = VENext.[No_]
LEFT JOIN [SSD Live$AZA Item Category Master$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS CAT
    ON ITM.[Item Category Code] = CAT.[Category Code]
LEFT JOIN [SSD Live$SSD Item Stagging$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS ITMST
    ON ITM.[No_] = ITMST.[bar_code]
	AND ITMST.[sub_category_name] IS NOT NULL
    AND LTRIM(RTRIM(ITMST.[sub_category_name])) <> ''
LEFT JOIN (
    SELECT DISTINCT [No_], 
           MAX([Order No_]) AS [Order No_], 
           MAX([Direct Unit Cost]) AS [Direct Unit Cost]
    FROM [SSD Live$Purchase Line$437dbf0e-84ff-417a-965d-ed2bb9650972]
    GROUP BY [No_]
) AS PL
    ON PL.[No_] = ITM.[No_]

LEFT JOIN [SSD Live$Sales Invoice Line$437dbf0e-84ff-417a-965d-ed2bb9650972$ext] AS SILext
    ON SIL.[Document No_] = SILext.[Document No_]
   AND SIL.[Line No_] = SILext.[Line No_]
 WHERE SIH.[Posting Date] >= '2025-10-01T00:00:00'
      AND SIH.[Posting Date] <  '2025-10-31T00:00:00'

UNION ALL
 
-- ===========================================
-- CREDIT NOTE SECTION
-- ===========================================
SELECT DISTINCT
    'Credit Note' AS [Sales Type],
    SCMH.[Location Code],
    Loc.[Name],
    'Credit Note' AS [Sale Type],
    SCIHext.[Payment Method$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS[Payment Method],
    SCMH.[No_],
    SIH.[No_] AS [Original Invoice No.],
    SCMH.[Sell-to Customer No_],
    SCMH.[Bill-to Name],
    SCMH.[Ship-to Name],
    SCIHext.[Customer GST Reg_ No_$db643212-b7fb-4dd4-b5a8-cb44ac714461] As [GST Registration No_],
    CTRY.[Name],
    ST.[Description],
    SCMH.[Posting Date],
    CASE GSTD.[GST Customer Type]
        WHEN 0 THEN 'Null'
        WHEN 1 THEN 'Registered'
        WHEN 2 THEN 'Unregistered'
        WHEN 3 THEN 'Export'
        WHEN 4 THEN 'Deemed Export'
        WHEN 5 THEN 'Exempted'
        WHEN 6 THEN 'SEZ Development'
        WHEN 7 THEN 'SEZ Unit'
        ELSE 'Unknown'
    END AS [Customer Type],
    AZASL.[Sales Person$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS [Associate Name],
    SCLext.[order_id$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS [Order ID],
    SCLext.[order_detail_id$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS [Order Detail ID],
    SIH.[Order Date],
    ITM.[No_] AS [Bar Code],
    ITM.[No_ 2] AS [Old AZA Code],
    SCL.[Description],
    CAT.[Category Name],
    ITMST.[sub_category_name] AS [Sub Category Name],
    ITMST.[sub_sub_category_name] AS [Sub-Sub Category Name],
    Null AS [Purchase Type],
    VENext.[Parent Designer$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS [Parent Designer],
    VENext.[Parent Designer Name$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS [Parent Designer Name],
    ITMext.[Designer Code$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS [Designer Code],
    ITMext.[designerID$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS [designerID],
    Null AS [Designer Name],
    VENext.[Vendor Abbrevation$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS [Vendor Abbrevation],
    SCLext.[HSN_SAC Code$db643212-b7fb-4dd4-b5a8-cb44ac714461] AS [HSN_SAC Code],
    ST.[Code],
    SCMH.[Ship-to Address],
    SCL.[Quantity],
    SCMH.[Currency Code],
    PL.[Order No_],
    PL.[Direct Unit Cost],
    (PL.[Direct Unit Cost] + ISNULL(GSTD.[CGST Amount] + GSTD.[SGST Amount] + GSTD.[IGST Amount],0)),
    Null AS [MRP Inclusive GST],
    CASE 
        WHEN SCMH.[Currency Code] <> '' THEN ROUND(SCL.[Unit Price], 1)
        ELSE 0
    END AS [Unit Price Foreign],

    -- Unit Price in INR
    CASE 
        WHEN SCMH.[Currency Code] <> '' THEN 
            ROUND(SCL.[Unit Price] / NULLIF(SCMH.[Currency Factor], 0), 2)
        ELSE
            SCL.[Unit Price]
    END AS [Unit Price INR],
    SCL.[Line Discount Amount],
    (SCL.[Line Discount Amount]),
    CASE 
        WHEN SCMH.[Currency Code] <> '' THEN 
            ROUND(SCL.[Amount] / NULLIF(SCMH.[Currency Factor], 0), 2)
        ELSE
            SCL.[Amount]
    END AS [Taxable Value in INR],

    (SCL.[Amount]),
    GSTD.[CGST%],
    GSTD.[CGST Amount]*-1 AS [CGST Amount],
    GSTD.[SGST%],
    GSTD.[SGST Amount]*-1 AS [SGST Amount],
    GSTD.[IGST%],
    GSTD.[IGST Amount]*-1 AS [IGST Amount],
	
   SCLext.[duties_and_taxes$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS [Duties and Taxes],

    (GSTD.[CGST Amount] - GSTD.[SGST Amount] - GSTD.[IGST Amount]) AS [Total GST Amount],
    CASE 
        WHEN SCMH.[Currency Code] <> '' THEN 
            ROUND(SCL.[Amount] / NULLIF(SCMH.[Currency Factor], 0), 2)
        ELSE
            ROUND(
                SCL.[Amount] 
                + (ISNULL(GSTD.[CGST Amount], 0) * -1)
                + (ISNULL(GSTD.[SGST Amount], 0) * -1)
                + (ISNULL(GSTD.[IGST Amount], 0) * -1),
            2)
    END AS [Value Inclusive of Tax INR],

    -- Total Invoice Amount INR
    CASE 
        WHEN SCMH.[Currency Code] <> '' THEN 
            ROUND(SCL.[Amount] / NULLIF(SCMH.[Currency Factor], 0), 2)
        ELSE
            ROUND(
                SCL.[Amount] 
                + (ISNULL(GSTD.[CGST Amount], 0) * -1)
                + (ISNULL(GSTD.[SGST Amount], 0) * -1)
                + (ISNULL(GSTD.[IGST Amount], 0) * -1)
                + ISNULL(SCLext.[duties_and_taxes$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1], 0),
            2)
    END AS [Total Invoice Amount INR]

FROM [SSD Live$Sales Cr_Memo Header$437dbf0e-84ff-417a-965d-ed2bb9650972] AS SCMH
LEFT JOIN [SSD Live$Sales Cr_Memo Line$437dbf0e-84ff-417a-965d-ed2bb9650972] AS SCL
    ON SCMH.[NO_] = SCL.[Document No_]
LEFT JOIN GSTData AS GSTD
    ON SCL.[Document No_] = GSTD.[Document No_] and SCL.[No_] = GSTD.[iteamNo]
LEFT JOIN [SSD Live$Sales Invoice Header$437dbf0e-84ff-417a-965d-ed2bb9650972] AS SIH
    ON SCMH.[Applies-to Doc_ No_] = SIH.[No_]
LEFT JOIN [SSD Live$Sales Invoice Line$437dbf0e-84ff-417a-965d-ed2bb9650972$ext] AS AZASL
    ON SCL.[Document No_] = AZASL.[Document No_]
LEFT JOIN [SSD Live$Location$437dbf0e-84ff-417a-965d-ed2bb9650972] AS Loc
    ON SCMH.[Location Code] = Loc.[Code]
LEFT JOIN [SSD Live$Country_Region$437dbf0e-84ff-417a-965d-ed2bb9650972] AS CTRY
    ON SCMH.[Ship-to Country_Region Code] = CTRY.[Code]
LEFT JOIN [SSD Live$Sales Cr_Memo Header$437dbf0e-84ff-417a-965d-ed2bb9650972$ext] AS SCMHext
    ON SCL.[Document No_] = SCMHext.[No_]
LEFT JOIN [SSD Live$State$d3c551dd-5903-4194-b153-04ced9d29a2c] AS ST
    ON SCMHext.[GST Ship-to State Code$db643212-b7fb-4dd4-b5a8-cb44ac714461] = ST.[Code]
LEFT JOIN [SSD Live$Item$437dbf0e-84ff-417a-965d-ed2bb9650972] AS ITM
    ON SCL.[No_] = ITM.[No_]
LEFT JOIN [SSD Live$Item$437dbf0e-84ff-417a-965d-ed2bb9650972$ext] AS ITMext
    ON SCL.[No_] = ITMext.[No_]
LEFT JOIN [SSD Live$Vendor$437dbf0e-84ff-417a-965d-ed2bb9650972$ext] AS VENext
    ON ITMext.[No_] = VENext.[No_]

LEFT JOIN [SSD Live$AZA Item Category Master$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS CAT
    ON ITM.[Item Category Code] = CAT.[Category Code]
LEFT JOIN [SSD Live$SSD Item Stagging$9dc8b8b4-b3b3-4394-a812-fc9c3a2841d1] AS ITMST
    ON ITM.[No_] = ITMST.[bar_code]
	AND ITMST.[sub_category_name] IS NOT NULL
    AND LTRIM(RTRIM(ITMST.[sub_category_name])) <> ''
LEFT JOIN (
    SELECT DISTINCT [No_], 
           MAX([Order No_]) AS [Order No_], 
           MAX([Direct Unit Cost]) AS [Direct Unit Cost]
    FROM [SSD Live$Purchase Line$437dbf0e-84ff-417a-965d-ed2bb9650972]
    GROUP BY [No_]
) AS PL
    ON PL.[No_] = ITM.[No_]
LEFT JOIN [SSD Live$Sales Invoice Header$437dbf0e-84ff-417a-965d-ed2bb9650972$ext] AS SCIHext
    ON AZASL.[Document No_] = SCIHext.[No_]

LEFT JOIN [SSD Live$Sales Cr_Memo Line$437dbf0e-84ff-417a-965d-ed2bb9650972$ext] AS SCLext
    ON SCL.[Document No_] = SCLext.[Document No_]
	 AND SCL.[Line No_] = SCLext.[Line No_]
	
	WHERE SCMH.[Posting Date] >= '2025-10-01T00:00:00'
      AND SCMH.[Posting Date] <  '2025-10-31T00:00:00';
