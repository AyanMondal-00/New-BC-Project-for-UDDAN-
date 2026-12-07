codeunit 50500 "AIRIQ TP Purch Return Create"
{
    Permissions =
        tabledata "Third Party Purchase Return" = rm,
        tabledata "Purchase Header" = rim,
        tabledata "Purchase Line" = rim;

    [CommitBehavior(CommitBehavior::Error)]
    procedure Create(
        SerialNo: Integer;
        var Header: Record "Purchase Header")
    var
        Source: Record "Third Party Purchase Return";
        Vendor: Record Vendor;
        OriginalInvoice: Record "Purch. Inv. Header";
        OriginalLine: Record "Purch. Inv. Line";
        InvoicedQty: Decimal;
        Item: Record Item;
        Line: Record "Purchase Line";
        Setup: Record "Purchases & Payables Setup";
        PostingSetup: Record "General Posting Setup";
        CancellationAccount: Record "G/L Account";
        CancellationLine: Record "Purchase Line";
        AIRIQSeries: Codeunit "AIRIQ Dynamic No Series";
        GrossAmount: Decimal;
        ExpectedAmount: Decimal;
        AmountPrecision: Decimal;
    begin
        // =========================================
        // LOCK SOURCE AND CHECK DUPLICATE
        // =========================================

        Source.LockTable();

        if not Source.Get(SerialNo) then
            Error(
                'Purchase Return %1 no longer exists.',
                SerialNo);

        CheckDuplicate(Source);

        Source.TestField(Airline);
        Source.TestField(PNR);
        Source.TestField("Refund Date");

        // =========================================
        // FIND ORIGINAL POSTED PURCHASE INVOICE
        // =========================================

        if not Source.FindOriginalPostedInvoice(
            OriginalInvoice,
            OriginalLine,
            InvoicedQty)
        then
            Error(
                'No posted purchase invoice found for PNR %1.',
                Source.PNR);

        if Source.GetNumericPax() > InvoicedQty then
            Error(
                'Return PAX %1 exceeds original invoiced quantity %2 for PNR %3 on invoice %4.',
                Source.GetNumericPax(),
                InvoicedQty,
                Source.PNR,
                OriginalInvoice."No.");

        Source.Rate := OriginalLine."Direct Unit Cost";

        // =========================================
        // SOURCE FINANCIAL VALIDATIONS
        // =========================================

        if (Source.GetNumericPax() <= 0) or
           (Source."Cost Value" < 0) or
           (Source.Amount <= 0)
        then
            Error(
                'Purchase Return %1 requires positive Pax and Amount, and a nonnegative Cost Value.',
                SerialNo);

        if Source."Cancellation Charges" < 0 then
            Error(
                'Purchase Return %1: Cancellation Charges cannot be negative.',
                SerialNo);

        // =========================================
        // VENDOR MATCHING
        // =========================================

        Vendor.Get(
            OriginalInvoice."Buy-from Vendor No.");

        // Vendor is resolved from original posted invoice; airline is metadata.

        Vendor.TestField("Vendor Posting Group");
        Vendor.TestField("Gen. Bus. Posting Group");

        Vendor.TestField(
            Blocked,
            Vendor.Blocked::" ");

        // =========================================
        // ITEM MATCHING BY PNR
        // =========================================

        Item.Get(OriginalLine."No.");

        Item.TestField(Blocked, false);

        Item.TestField(
            "Gen. Prod. Posting Group");

        if not PostingSetup.Get(
            Vendor."Gen. Bus. Posting Group",
            Item."Gen. Prod. Posting Group")
        then
            Error(
                'General Posting Setup is missing for business group %1 and product group %2.',
                Vendor."Gen. Bus. Posting Group",
                Item."Gen. Prod. Posting Group");

        PostingSetup.TestField(
            "Purch. Credit Memo Account");

        // =========================================
        // PURCHASE SETUP
        // =========================================

        Setup.Get();

        Setup.TestField(
            "Credit Memo Nos.");

        Setup.TestField(
            "Posted Credit Memo Nos.");

        Setup.TestField(
            "Purchase Cancellation G/L");

        CancellationAccount.Get(
            Setup."Purchase Cancellation G/L");

        CancellationAccount.TestField(
            "Direct Posting",
            true);
        CancellationAccount.TestField("Gen. Prod. Posting Group");

        CancellationAccount.TestField(
            Blocked,
            false);

        CancellationAccount.TestField(
            "Account Type",
            CancellationAccount."Account Type"::Posting);

        // =========================================
        // CREATE PURCHASE CREDIT MEMO HEADER
        // STANDARD BC NO. SERIES - AIRIQ-AQPR
        // =========================================

        Clear(Header);
        Header.Init();

        Header."Document Type" :=
            Header."Document Type"::"Credit Memo";
        Header.Validate("Purchase Return Type", Header."Purchase Return Type"::"Third Party Purchase Return");

        // Former hardcoded AIRIQ-AQPR. Configure the active code in AIRIQ No. Series Setup.
        Header."No." := AIRIQSeries.GetNextNo('TP-PURCHASE-CREDIT-MEMO');
        Header."No. Series" := AIRIQSeries.GetSeriesCode('TP-PURCHASE-CREDIT-MEMO');

        Header.Insert(true);

        // =========================================
        // VENDOR AND DATE MAPPING
        // =========================================

        Header.Validate(
            "Buy-from Vendor No.",
            Vendor."No.");

        Header.Validate(
            "Document Date",
            DT2Date(Source."Refund Date"));

        Header.Validate(
            "Pay-to Vendor No.",
            OriginalInvoice."Pay-to Vendor No.");

        Header.Validate(
            "Currency Code",
            OriginalInvoice."Currency Code");

        Header.Validate(
            "Location Code",
            'SILIGURI');

        // =========================================
        // ORIGINAL POSTED PURCHASE INVOICE LINK
        // =========================================

        Header."AIRIQ Original Purch Invoice" :=
            OriginalInvoice."No.";

        LinkOpenInvoice(
            Header,
            OriginalInvoice);

        // Posting Date remains the standard BC Work Date.

        // =========================================
        // CUSTOM HEADER FIELD MAPPING
        // =========================================

        Header."AIRIQ TP PR Serial" :=
            Source."Serial No.";
        Header."AIRIQ Refund Date" := Source."Refund Date";
        Header."AIRIQ Return Bill No." := Source."Bill No.";
        Header."AIRIQ Return Invoice No." := Source."Invoice No.";
        Header."AIRIQ Purch Return No." := Source."Return No.";

        Header."AIRIQ Narration" :=
            Source."Narration";

        // =========================================
        // FIXED VENDOR CREDIT MEMO NUMBER
        // REUSE AIRIQ-AQPR GENERATED DOCUMENT NO.
        // NO SECOND NUMBER SERIES CONSUMPTION
        // =========================================

        Header.Validate(
            "Vendor Cr. Memo No.",
            Header."No.");

        Header.Modify(true);

        // =========================================
        // CALCULATE PURCHASE RETURN AMOUNT
        // =========================================

        AmountPrecision :=
            GetAmountPrecision(Header);

        GrossAmount :=
            Round(
                Source.GetNumericPax() * Source."Cost Value",
                AmountPrecision);

        if Round(
            Source.GetNumericPax() * Source."Cancellation Charges",
            AmountPrecision) > GrossAmount
        then
            Error(
                'Purchase Return %1: Cancellation Charges %2 cannot exceed Gross Amount %3.',
                SerialNo,
                Source.GetNumericPax() * Source."Cancellation Charges",
                GrossAmount);

        ExpectedAmount :=
            Round(
                GrossAmount -
                Round(
                    Source.GetNumericPax() * Source."Cancellation Charges",
                    AmountPrecision),
                AmountPrecision);

        if ExpectedAmount <>
           Round(Source.Amount, AmountPrecision)
        then
            Error(
                'Purchase Return %1: Source Amount %2 does not match calculated Amount %3. Formula: Pax x (Cost Value - Cancellation Charges per Pax).',
                SerialNo,
                Source.Amount,
                ExpectedAmount);

        // =========================================
        // CREATE PURCHASE CREDIT MEMO ITEM LINE
        // =========================================

        Line.Init();

        Line."Document Type" :=
            Header."Document Type";

        Line."Document No." :=
            Header."No.";

        Line."Line No." := 10000;

        Line.Validate(
            Type,
            Line.Type::Item);

        Line.Validate(
            "No.",
            Item."No.");

        Line.Validate(
            "Location Code",
            'SILIGURI');

        // One Item Line with total PAX.

        Line.Validate(
            Quantity,
            Source.GetNumericPax());

        // Direct Unit Cost = manually entered Cost Value per PAX.

        Line.Validate(
            "Direct Unit Cost",
            Source."Cost Value");

        Line.Validate(
            "Line Discount %",
            0);

        Line.Validate(
            "Allow Invoice Disc.",
            false);

        // No GST on Item Line.

        ClearLineGST(Line);

        // =========================================
        // AIRIQ CUSTOM ITEM LINE FIELD MAPPING
        // =========================================

        Line."AIRIQ PNR" := Source.PNR;
        Line."AIRIQ Refund Date" := Source."Refund Date";
        Line."AIRIQ Cost Value" := Source."Cost Value";
        Line."Sample Purchase Date" := OriginalLine."Sample Purchase Date";

        Line."Sample Sector" :=
            Source."Sector";

        Line."AIRIQ Country" := Source.Country;

        Line."Sample Flight Type" :=
            Source."Type";

        Line."AIRIQ Pax" :=
            Source.GetNumericPax();

        Line."AIRIQ Rate" :=
            Source."Rate";

        Line."AIRIQ XXLN Charges" :=
            Source."Cancellation Charges";

        Line."AIRIQ Return Amount" :=
            Source."Amount";

        Line."Sample Travel Date" :=
            Source."Travel Date";

        Line."Sample Entry Date" :=
            Source."Entry Date";

        Line."Sample Airline" :=
            Source.Airline;

        // Insert after all calculations and mappings.

        Line.Insert(true);

        // =========================================
        // CREATE CANCELLATION G/L ACCOUNT LINE
        // =========================================

        AddCancellationLine(
            Header,
            Source,
            CancellationAccount,
            CancellationLine);

        // =========================================
        // FINAL CREDIT MEMO AMOUNT VALIDATION
        // =========================================

        Line.Get(
            Header."Document Type",
            Header."No.",
            10000);

        CancellationLine.Get(
            Header."Document Type",
            Header."No.",
            20000);

        if Round(
            Line."Line Amount" +
            CancellationLine."Line Amount",
            AmountPrecision) <>
            Round(Source.Amount, AmountPrecision)
        then
            Error(
                'Purchase Return %1: combined BC line amount %2 differs from source amount %3.',
                SerialNo,
                Line."Line Amount" +
                CancellationLine."Line Amount",
                Source.Amount);

        // =========================================
        // UPDATE PURCHASE RETURN SOURCE
        // =========================================

        Source."Third Party Purchase Return Inv Created" := true;

        Source."AIRIQ Credit Memo No." :=
            Header."No.";

        Source."AIRIQ Vendor Cr. Memo No." :=
            Header."Vendor Cr. Memo No.";

        Source."Select" := false;
        Source.Modify(true);
    end;

    // =============================================
    // LINK ORIGINAL POSTED PURCHASE INVOICE
    // USING STANDARD BC APPLICATION FIELDS
    // =============================================

    local procedure LinkOpenInvoice(
        var Header: Record "Purchase Header";
        OriginalInvoice: Record "Purch. Inv. Header")
    var
        VendorEntry: Record "Vendor Ledger Entry";
    begin
        VendorEntry.SetRange(
            "Vendor No.",
            OriginalInvoice."Pay-to Vendor No.");

        VendorEntry.SetRange(
            "Document Type",
            VendorEntry."Document Type"::Invoice);

        VendorEntry.SetRange(
            "Document No.",
            OriginalInvoice."No.");

        VendorEntry.SetRange(
            Open,
            true);

        // Paid or closed invoices retain the
        // custom original invoice reference.
        // Do not force application to a closed entry.

        if not VendorEntry.FindFirst() then
            exit;

        if VendorEntry.Count() <> 1 then
            Error(
                'Original purchase invoice %1 has multiple open vendor ledger entries.',
                OriginalInvoice."No.");

        Header.Validate(
            "Applies-to Doc. Type",
            Header."Applies-to Doc. Type"::Invoice);

        Header.Validate(
            "Applies-to Doc. No.",
            OriginalInvoice."No.");
    end;

    // =============================================
    // CANCELLATION G/L ACCOUNT LINE
    // =============================================

    local procedure AddCancellationLine(
        Header: Record "Purchase Header";
        Source: Record "Third Party Purchase Return";
        Account: Record "G/L Account";
        var Line: Record "Purchase Line")
    begin
        Clear(Line);
        Line.Init();

        Line."Document Type" :=
            Header."Document Type";

        Line."Document No." :=
            Header."No.";

        Line."Line No." := 20000;

        Line.Validate(
            Type,
            Line.Type::"G/L Account");

        Line.Validate(
            "No.",
            Account."No.");

        Line.Validate(
            "Location Code",
            'SILIGURI');

        Line.Validate(
            "Unit of Measure Code",
            'PAX');

        // Negative Quantity = Negative PAX.

        Line.Validate(
            Quantity,
            -Source.GetNumericPax());

        // Cancellation Charge per PAX.
        // Do not divide by PAX.

        Line.Validate(
            "Direct Unit Cost",
            Source."Cancellation Charges");

        Line.Validate(
            "Line Discount %",
            0);

        Line.Validate(
            "Allow Invoice Disc.",
            false);

        // No GST on Cancellation G/L Line.

        ClearLineGST(Line);

        // Do not copy any staging custom metadata
        // to the Cancellation G/L Account Line.

        Line.Insert(true);
    end;

    // =============================================
    // REMOVE GST CLASSIFICATION FROM LINE
    // =============================================

    local procedure ClearLineGST(
        var Line: Record "Purchase Line")
    begin
        Line.Validate(
            "GST Group Code",
            '');

        Line.Validate(
            "HSN/SAC Code",
            '');
    end;

    // =============================================
    // CURRENCY AMOUNT ROUNDING PRECISION
    // =============================================

    local procedure GetAmountPrecision(
        Header: Record "Purchase Header"): Decimal
    var
        Currency: Record Currency;
    begin
        Currency.Initialize(
            Header."Currency Code");

        exit(
            Currency."Amount Rounding Precision");
    end;

    // =============================================
    // DUPLICATE CREDIT MEMO PROTECTION
    // =============================================

    local procedure CheckDuplicate(
        Source: Record "Third Party Purchase Return")
    var
        Header: Record "Purchase Header";
        Posted: Record "Purch. Cr. Memo Hdr.";
    begin
        // Check existing posted credit memo.

        Posted.SetRange(
            "AIRIQ TP PR Serial",
            Source."Serial No.");

        if Posted.FindFirst() then
            Error(
                'Purchase Return %1 already has posted Purchase Credit Memo %2.',
                Source."Serial No.",
                Posted."No.");

        // Check existing unposted credit memo.

        Header.SetRange(
            "Document Type",
            Header."Document Type"::"Credit Memo");

        Header.SetRange(
            "AIRIQ TP PR Serial",
            Source."Serial No.");

        if Header.FindFirst() then
            Error(
                'Purchase Return %1 already has unposted Purchase Credit Memo %2.',
                Source."Serial No.",
                Header."No.");

        // Check existing Vendor Credit Memo Number.

        if Source."AIRIQ Vendor Cr. Memo No." <> '' then begin

            Posted.Reset();

            Posted.SetRange(
                "Vendor Cr. Memo No.",
                Source."AIRIQ Vendor Cr. Memo No.");

            if Posted.FindFirst() then
                Error(
                    'Purchase Return %1 is linked to posted Purchase Credit Memo %2.',
                    Source."Serial No.",
                    Posted."No.");

            Header.SetRange(
                "AIRIQ TP PR Serial");

            Header.SetRange(
                "Vendor Cr. Memo No.",
                Source."AIRIQ Vendor Cr. Memo No.");

            if Header.FindFirst() then
                Error(
                    'Purchase Return %1 is linked to Purchase Credit Memo %2.',
                    Source."Serial No.",
                    Header."No.");
        end;

        // Prevent recreation of an already used source.

        if Source."Third Party Purchase Return Inv Created" or
           (Source."AIRIQ Credit Memo No." <> '') or
           (Source."AIRIQ Posted Cr. Memo No." <> '')
        then
            Error(
                'Purchase Return %1 was already used for Purchase Credit Memo %2 (posted: %3). The link is retained even if a draft was deleted; contact your administrator.',
                Source."Serial No.",
                Source."AIRIQ Credit Memo No.",
                Source."AIRIQ Posted Cr. Memo No.");
    end;
}