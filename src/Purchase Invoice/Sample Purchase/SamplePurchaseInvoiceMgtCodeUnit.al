codeunit 50336 "Sample Purchase Invoice Mngt"
{
    Permissions =
        tabledata "Purchase Header" = rimd,
        tabledata "Purchase Line" = rimd,
        tabledata "Purch. Inv. Header" = r,
        tabledata "Purch. Inv. Line" = r,
        tabledata "Sample Purchase" = rimd;

    procedure CreatePurchaseInvoices()
    var
        SamplePurchase: Record "Sample Purchase";
    begin
        CreatePurchaseInvoices(SamplePurchase);
    end;

    procedure CreatePurchaseInvoices(var SelectedSamplePurchase: Record "Sample Purchase")
    var
        ProcessRec: Record "Sample Purchase";
        FreshRec: Record "Sample Purchase";
        CreatedCount: Integer;
        UpdatedCount: Integer;
        UnchangedCount: Integer;
        PostedSkippedCount: Integer;
        ErrorCount: Integer;
        ErrorDetails: Text;
        ExistingInvoiceNo: Code[20];
        RevisionTracking: Codeunit "AIRIQ Cost Revision Tracking";
    begin
        ProcessRec.Copy(SelectedSamplePurchase);
        if ProcessRec.IsEmpty() then begin
            Message('No Sample Purchase records selected.');
            exit;
        end;

        if ProcessRec.FindSet() then
            repeat
                if FreshRec.Get(ProcessRec."Serial No.") then begin
                    FreshRec.LockTable();
                    FreshRec.Get(ProcessRec."Serial No.");
                    ExistingInvoiceNo := '';

                    if FreshRec.HasPostedPurchaseInvoice() then begin
                        PostedSkippedCount += 1;
                    end else if (FreshRec."Purchase Invoice No." <> '') and
                                PurchHeaderExists(FreshRec."Purchase Invoice No.") then begin
                        if FreshRec."Cost Revision" then begin
                            UpdateDraftInvoicePrice(FreshRec, FreshRec."Purchase Invoice No.");
                            FreshRec."Cost Revision" := false;
                            FreshRec."Select" := false;
                            FreshRec.Modify(true);
                            UpdatedCount += 1;
                            Commit();
                        end else
                            UnchangedCount += 1;
                    end else if PNRInvoiceExists(FreshRec.PNR, ExistingInvoiceNo) then begin
                        // PNR may be in another draft or a posted document.
                        if (ExistingInvoiceNo <> '') and PurchHeaderExists(ExistingInvoiceNo) then begin
                            FreshRec."Purchase Invoice No." := ExistingInvoiceNo;
                            if FreshRec."Cost Revision" then begin
                                UpdateDraftInvoicePrice(FreshRec, ExistingInvoiceNo);
                                FreshRec."Cost Revision" := false;
                                FreshRec."Select" := false;
                                FreshRec.Modify(true);
                                UpdatedCount += 1;
                            end else begin
                                FreshRec."Select" := false;
                                FreshRec.Modify(true);
                                UnchangedCount += 1;
                            end;
                            Commit();
                        end else
                            PostedSkippedCount += 1;
                    end else begin
                        if CreateSinglePurchaseInvoice(FreshRec, ErrorDetails) then begin
                            // Opening is based on the first successfully created draft invoice.
                            RevisionTracking.RecordInvoiceOpening(FreshRec);
                            FreshRec."Cost Revision" := false;
                            FreshRec."Select" := false;
                            FreshRec.Modify(true);
                            CreatedCount += 1;
                            Commit();
                        end else
                            ErrorCount += 1;
                    end;
                end;
            until ProcessRec.Next() = 0;

        Message(
            'Purchase Invoice Summary:\New invoices created: %1\Existing draft invoices price-updated: %2\Unchanged: %3\Posted/closed skipped: %4\Failed: %5%6',
            CreatedCount, UpdatedCount, UnchangedCount, PostedSkippedCount,
            ErrorCount, ErrorDetails);
    end;

    local procedure UpdateDraftInvoicePrice(var Purchase: Record "Sample Purchase"; InvoiceNo: Code[20])
    var
        Line: Record "Purchase Line";
        OldPurchase: Record "Sample Purchase";
        RevisionTracking: Codeunit "AIRIQ Cost Revision Tracking";
    begin
        Line.LockTable();
        Line.SetRange("Document Type", Line."Document Type"::Invoice);
        Line.SetRange("Document No.", InvoiceNo);
        Line.SetRange(Description, Purchase.PNR);
        if not Line.FindFirst() then
            Error('Draft purchase invoice %1 has no line for PNR %2.', InvoiceNo, Purchase.PNR);
        if Line.Next() <> 0 then
            Error('Draft invoice %1 has multiple lines for PNR %2; cannot update ambiguously.', InvoiceNo, Purchase.PNR);
        Line.FindFirst();

        // Old invoice values are used only for a pre-upgrade invoice without history.
        OldPurchase := Purchase;
        OldPurchase."Base Fare" := Line."Sample Base Fare";
        OldPurchase."Other Charges" := Line."Sample Other Charges";
        OldPurchase."Total Pax" := Round(Line.Quantity, 1, '=');
        OldPurchase.Rate := Line."Direct Unit Cost";
        OldPurchase."Total Amount" := Line."Line Amount";

        if Purchase."Total Pax" <= 0 then
            Error('Pax must be positive for PNR %1.', Purchase.PNR);
        if Purchase."Base Fare" < 0 then
            Error('Base Fare cannot be negative for PNR %1.', Purchase.PNR);
        if Purchase."Other Charges" < 0 then
            Error('Other Charges cannot be negative for PNR %1.', Purchase.PNR);

        Line.Validate(Quantity, Purchase."Total Pax");
        // Match the original invoice creation price rule.
        if Purchase."Other Charges" <> 0 then begin
            Line.Validate("Direct Unit Cost", Purchase."Base Fare" + Purchase."Other Charges");
            Line.Validate("Line Amount", (Purchase."Base Fare" + Purchase."Other Charges") * Purchase."Total Pax");
        end else
            Line.Validate("Direct Unit Cost", Purchase.Rate);

        Line."Sample Base Fare" := Purchase."Base Fare";
        Line."Sample Other Charges" := Purchase."Other Charges";
        Line."Sample Rate" := Purchase.Rate;
        Line.Modify(true);

        // SAME transaction as the invoice line and staging flag update.
        RevisionTracking.RecordInvoiceUpdate(OldPurchase, Purchase);
    end;

    local procedure CreateSinglePurchaseInvoice(
        var ProcessRec: Record "Sample Purchase";
        var ErrorDetails: Text): Boolean
    var
        PurchHeader: Record "Purchase Header";
    begin
        exit(CreateSinglePurchaseInvoiceInternal(ProcessRec, ErrorDetails, PurchHeader, true));
    end;

    local procedure CreateSinglePurchaseInvoiceInternal(
        var ProcessRec: Record "Sample Purchase";
        var ErrorDetails: Text;
        var PurchHeader: Record "Purchase Header";
        UpdateSourceRec: Boolean): Boolean
    var
        PurchLine: Record "Purchase Line";
        Vendor: Record Vendor;
        Item: Record Item;
        AIRIQInvoiceNoMgt: Codeunit "AIRIQ Invoice No. Mgt";
        AIRIQSeries: Codeunit "AIRIQ Dynamic No Series";
    begin
        // -------------------------
        // Vendor lookup
        // -------------------------
        Clear(Vendor);

        if ProcessRec."Supplier ID" <> '' then
            if Vendor.Get(ProcessRec."Supplier ID") then;

        if Vendor."No." = '' then begin
            Clear(Vendor);
            Vendor.SetRange(Name, ProcessRec.Airline);

            if not Vendor.FindFirst() then begin
                ErrorDetails +=
                    StrSubstNo(
                        '\- Serial No. %1: Vendor not found for Airline "%2" / Supplier ID "%3".',
                        ProcessRec."Serial No.",
                        ProcessRec.Airline,
                        ProcessRec."Supplier ID");

                exit(false);
            end;
        end;

        // -------------------------
        // Item lookup
        // -------------------------
        Clear(Item);
        Item.SetRange(Description, ProcessRec.PNR);

        if not Item.FindFirst() then begin
            ErrorDetails +=
                StrSubstNo(
                    '\- Serial No. %1: Item not found for PNR "%2". Please run "Create Items" first.',
                    ProcessRec."Serial No.",
                    ProcessRec.PNR);

            exit(false);
        end;

        // -------------------------
        // Validation
        // -------------------------
        if ProcessRec."Total Pax" <= 0 then begin
            ErrorDetails +=
                StrSubstNo(
                    '\- Serial No. %1: Total Pax must be greater than 0.',
                    ProcessRec."Serial No.");

            exit(false);
        end;

        if ProcessRec.Rate < 0 then begin
            ErrorDetails +=
                StrSubstNo(
                    '\- Serial No. %1: Rate cannot be negative.',
                    ProcessRec."Serial No.");

            exit(false);
        end;

        if ProcessRec."Other Charges" < 0 then begin
            ErrorDetails +=
                StrSubstNo(
                    '\- Serial No. %1: Other Charges cannot be negative.',
                    ProcessRec."Serial No.");

            exit(false);
        end;

        // =========================================================
        // IMPORTANT:
        // Create a completely fresh Purchase Header for every row.
        // =========================================================
        Clear(PurchHeader);
        PurchHeader.Init();

        PurchHeader."Document Type" :=
            PurchHeader."Document Type"::Invoice;

        PurchHeader.Validate(
            "Buy-from Vendor No.",
            Vendor."No.");

        PurchHeader.Validate(
            "Vendor Invoice No.",
            AIRIQInvoiceNoMgt.GetNextInvoiceNo());

        PurchHeader.Validate("Purchase Type", PurchHeader."Purchase Type"::"Normal Purchase");

        // Dynamic unposted document number. Posting number is resolved during posting.
        PurchHeader."No." := AIRIQSeries.GetNextNo('NORMAL-PURCHASE-INVOICE');
        PurchHeader."No. Series" := AIRIQSeries.GetSeriesCode('NORMAL-PURCHASE-INVOICE');
        PurchHeader.Insert(true);

        // =========================================================
        // Create Purchase Line
        // =========================================================
        Clear(PurchLine);
        PurchLine.Init();

        PurchLine."Document Type" :=
            PurchHeader."Document Type";

        PurchLine."Document No." :=
            PurchHeader."No.";

        PurchLine."Line No." := 10000;

        PurchLine.Validate(
            Type,
            PurchLine.Type::Item);

        PurchLine.Validate(
            "No.",
             ProcessRec.PNR);

        PurchLine.Description :=
            ProcessRec.PNR;

        PurchLine.Validate
        ("Location Code", 'SILIGURI');

        PurchLine.Validate(
            Quantity,
            ProcessRec."Total Pax");

        PurchLine.Validate(
            "Direct Unit Cost",
            ProcessRec.Rate);

        // AIRIQ custom fields
        PurchLine."Sample Purchase Date" :=
            ProcessRec."Purchase Date";

        PurchLine."Sample Entry Date" :=
            ProcessRec."Entry Date";

        PurchLine."Sample Travel Date" :=
            ProcessRec."Travel Date";

        PurchLine."Sample Airline" :=
            ProcessRec.Airline;

        PurchLine."Sample Sector" :=
            ProcessRec.Sector;

        PurchLine."Sample Flight Type" :=
            ProcessRec.Type;

        PurchLine."Sample Supplier ID" :=
            ProcessRec."Supplier ID";

        PurchLine."Sample Base Fare" :=
            ProcessRec."Base Fare";

        PurchLine."Sample Other Charges" :=
            ProcessRec."Other Charges";

        PurchLine."Sample Rate" := ProcessRec.Rate;

        PurchLine.Insert(true);

        // =========================================================
        // Required formula:
        // Line Amount = (Total Pax × Rate) + (Total Pax x Other Charges)= Line Amount Excl. VAT
        // =========================================================
        if ProcessRec."Other Charges" <> 0 then begin
            PurchLine.Get(
                PurchLine."Document Type",
                PurchLine."Document No.",
                PurchLine."Line No.");

            // Quantity = Total Pax
            PurchLine.Validate(
                Quantity,
                ProcessRec."Total Pax");

            // Direct Unit Cost Excl. VAT = Base Fare + Other Charges
            PurchLine.Validate(
                "Direct Unit Cost",
                ProcessRec."Base Fare" + ProcessRec."Other Charges");

            // Line Amount Excl. VAT = Direct Unit Cost * Total Pax
            PurchLine.Validate(
                "Line Amount",
                (ProcessRec."Base Fare" + ProcessRec."Other Charges") *
                ProcessRec."Total Pax");

            PurchLine.Modify(true);
        end;

        if UpdateSourceRec then begin
            // -------------------------
            // Source record update
            // -------------------------
            ProcessRec."Purchase Invoice No." :=
                PurchHeader."No.";

            ProcessRec."Select" := false;

            ProcessRec.Modify(true);
        end;

        exit(true);
    end;

    local procedure PurchHeaderExists(DocNo: Code[20]): Boolean
    var
        PurchHeader: Record "Purchase Header";
    begin
        if DocNo = '' then
            exit(false);
        exit(PurchHeader.Get(PurchHeader."Document Type"::Invoice, DocNo));
    end;

    local procedure PNRInvoiceExists(
        PNR: Text[10];
        var ExistingInvoiceNo: Code[20]): Boolean
    var
        PurchLine: Record "Purchase Line";
        PurchInvLine: Record "Purch. Inv. Line";
        SamplePurchase: Record "Sample Purchase";
    begin
        ExistingInvoiceNo := '';

        if PNR = '' then
            exit(false);

        // ---------------------------------------------------------
        // 1. Source Sample Purchase history
        // ---------------------------------------------------------
        SamplePurchase.Reset();
        SamplePurchase.SetRange(PNR, PNR);
        SamplePurchase.SetFilter(
            "Purchase Invoice No.",
            '<>%1',
            '');

        if SamplePurchase.FindFirst() then begin
            ExistingInvoiceNo :=
                SamplePurchase."Purchase Invoice No.";

            exit(true);
        end;

        // ---------------------------------------------------------
        // 2. Open Purchase Invoice Lines
        // ---------------------------------------------------------
        PurchLine.Reset();
        PurchLine.SetRange(
            "Document Type",
            PurchLine."Document Type"::Invoice);

        PurchLine.SetRange(
            Description,
            PNR);

        if PurchLine.FindFirst() then begin
            ExistingInvoiceNo :=
                PurchLine."Document No.";

            exit(true);
        end;

        // ---------------------------------------------------------
        // 3. Posted Purchase Invoice Lines
        // ---------------------------------------------------------
        PurchInvLine.Reset();
        PurchInvLine.SetRange(
            Description,
            PNR);

        if PurchInvLine.FindFirst() then begin
            ExistingInvoiceNo :=
                PurchInvLine."Document No.";

            exit(true);
        end;

        exit(false);
    end;
}