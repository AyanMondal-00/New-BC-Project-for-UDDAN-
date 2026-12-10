AIRIQ CMF / TFEE Calculator — PLB/MLB-equivalent UI and posted purchase mapping

Source: AIR IQ(1).zip and AIRIQ_MLB_Calculator_PLB_Equivalent.zip.

REPLACE these existing project files:
  src/AirLine calculator/CMFTFFE.Table.al  <- CMFTFFE.Table.al
  src/AirLine calculator/CMFTFFE.Page.al   <- CMFTFFE.Page.al

ADD folder CMF_TFEE_Calculator with all remaining files:
  AIRIQCMFTFEECalculator.Page.al          Page 50780
  AIRIQCMFTFEECalculator.ControlAddIn.al
  AIRIQCMFTFEEPostedMapping.Codeunit.al   Codeunit 50781
  CMFTFEECalculatorAddIn/main.js, startup.js, styles.css

Existing Table 50432 and Page 50433 reused. Their fields match the current MLB 17-field statement structure, with CMF / TFEE numbering.

Posted mapping: Vendor No. + selected booking/travel/combined dates; Purchase = posted purchase invoice; Return = posted purchase credit memo; Both = Purchase minus Return. Base fare and Other Charges amounts use existing Quantity / AIRIQ Pax aggregation convention.

Commission percentage comes from Vendor."CMF/TFEE". Original UI controls, GST/TDS, return reversal, preview statement retained. No write to statement table from calculator (preview only).

IMPORTANT: existing deployed Table 50432 has different schema from these replacement fields. Direct publish might encounter destructive schema-sync errors. Test only on sandbox; use supported migration/reinstall after reviewing data and dependent objects. Do NOT force sync in production.

JavaScript syntax verified with node --check. AL compile and live BC data verification not performed. Existing PLB and MLB files untouched.
