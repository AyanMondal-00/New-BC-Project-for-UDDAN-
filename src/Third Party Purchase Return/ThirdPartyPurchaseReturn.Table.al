table 50464 "Third Party Purchase Return"
{
    Caption = 'Third Party Purchase Return';
    DataClassification = CustomerContent;
    DrillDownPageId = "Third Party Purchase Return";
    LookupPageId = "Third Party Purchase Return";

    fields
    {
        field(1; "Serial No."; Integer)
        {
            Caption = 'Serial No.';
            DataClassification = SystemMetadata;
            Editable = false;
        }

        field(2; "Entry Date"; DateTime)
        {
            Caption = 'Entry Date';
            DataClassification = CustomerContent;

            trigger OnValidate()
            var
                SelectedDate: Date;
                CurrentTime: Time;
            begin
                SelectedDate := DT2Date(Rec."Entry Date");

                if DT2Time(Rec."Entry Date") = 000000T then
                    CurrentTime := DT2Time(CurrentDateTime())
                else
                    CurrentTime := DT2Time(Rec."Entry Date");

                Rec."Entry Date" := CreateDateTime(SelectedDate, CurrentTime);
            end;
        }

        field(3; "Refund Date"; DateTime)
        {
            Caption = 'Refund Date';
            DataClassification = CustomerContent;

            trigger OnValidate()
            var
                SelectedDate: Date;
                CurrentTime: Time;
            begin
                SelectedDate := DT2Date(Rec."Refund Date");

                if DT2Time(Rec."Refund Date") = 000000T then
                    CurrentTime := DT2Time(CurrentDateTime())
                else
                    CurrentTime := DT2Time(Rec."Refund Date");

                Rec."Refund Date" := CreateDateTime(SelectedDate, CurrentTime);
            end;
        }

        field(4; "Bill No."; Text[50])
        {
            Caption = 'Bill No.';
            DataClassification = CustomerContent;
        }

        field(5; "Invoice No."; Text[50])
        {
            Caption = 'Invoice No.';
            DataClassification = CustomerContent;
        }

        field(6; "Return No."; Text[50])
        {
            Caption = 'Return No.';
            DataClassification = CustomerContent;
        }

        field(7; "Airline"; Text[100])
        {
            Caption = 'Airline';
            DataClassification = CustomerContent;
        }

        field(8; "Country"; Text[100])
        {
            Caption = 'Country';
            DataClassification = CustomerContent;
        }

        field(9; "Type"; Text[50])
        {
            Caption = 'Type';
            DataClassification = CustomerContent;
        }

        field(10; "Sector"; Text[100])
        {
            Caption = 'Sector';
            DataClassification = CustomerContent;
        }

        field(11; "PNR"; Text[50])
        {
            Caption = 'PNR';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin
                CheckDuplicatePNR();
                RefreshPostedPurchaseValues();
            end;
        }

        field(12; "Narration"; Text[250])
        {
            Caption = 'Narration';
            DataClassification = CustomerContent;
        }

        field(13; "Pax"; Text[50])
        {
            Caption = 'Pax';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin
                CalculateReturnAmount();
            end;
        }

        field(14; "Rate"; Decimal)
        {
            Caption = 'Rate';
            DataClassification = CustomerContent;
            DecimalPlaces = 0 : 5;
        }

        field(15; "Cost Value"; Decimal)
        {
            Caption = 'COST VALUE';
            DataClassification = CustomerContent;
            DecimalPlaces = 0 : 5;

            trigger OnValidate()
            begin
                CalculateReturnAmount();
            end;
        }

        field(16; "Cancellation Charges"; Decimal)
        {
            Caption = 'Cancellation Charges';
            DataClassification = CustomerContent;
            DecimalPlaces = 0 : 5;

            trigger OnValidate()
            begin
                CalculateReturnAmount();
            end;
        }

        field(17; "Amount"; Decimal)
        {
            Caption = 'Amount';
            DataClassification = CustomerContent;
            DecimalPlaces = 0 : 5;
        }

        field(18; "Travel Date"; DateTime)
        {
            Caption = 'Travel Date';
            DataClassification = CustomerContent;

            trigger OnValidate()
            var
                SelectedDate: Date;
                CurrentTime: Time;
            begin
                SelectedDate := DT2Date(Rec."Travel Date");

                if DT2Time(Rec."Travel Date") = 000000T then
                    CurrentTime := DT2Time(CurrentDateTime())
                else
                    CurrentTime := DT2Time(Rec."Travel Date");

                Rec."Travel Date" := CreateDateTime(SelectedDate, CurrentTime);
            end;
        }

        field(19; "Select"; Boolean)
        {
            Caption = 'Select';
            DataClassification = CustomerContent;
            InitValue = false;
        }

        field(20; "Third Party Purchase Return Inv Created"; Boolean)
        {
            Caption = 'Third Party Purchase Return Invoice Created';
            DataClassification = CustomerContent;
            InitValue = false;
            Editable = false;
        }

        field(21; "AIRIQ Credit Memo No."; Code[20])
        {
            Caption = 'Purchase Credit Memo No.';
            DataClassification = CustomerContent;
            Editable = false;
        }

        field(22; "AIRIQ Vendor Cr. Memo No."; Code[35])
        {
            Caption = 'Vendor Credit Memo No.';
            DataClassification = CustomerContent;
            Editable = false;
        }

        field(23; "AIRIQ Posted Cr. Memo No."; Code[20])
        {
            Caption = 'Posted Purchase Credit Memo No.';
            DataClassification = CustomerContent;
            Editable = false;
        }
    }

    keys
    {
        key(PK; "Serial No.")
        {
            Clustered = true;
        }

        key(ReturnNo; "Return No.")
        {
        }

        key(InvoiceNo; "Invoice No.")
        {
        }

        key(PNRKey; "PNR")
        {
        }
    }

    trigger OnInsert()
    begin
        // Generate Serial No. using BC Standard Number Series.
        // Dynamic Module: TP-PURCHASE-RETURN

        "Serial No." := GetNextSerialNo();

        // PNR Duplicate Validation
        CheckDuplicatePNR();

        RefreshPostedPurchaseValues();

        if Amount = 0 then
            CalculateReturnAmount();

        // Default Entry Date
        if "Entry Date" = 0DT then
            "Entry Date" := CurrentDateTime();

        // Default Status
        "Select" := false;
        "Third Party Purchase Return Inv Created" := false;
    end;

    trigger OnModify()
    begin
        CheckDuplicatePNR();
    end;

    // =============================================
    // STANDARD BC NUMBER SERIES MANAGEMENT
    // DYNAMIC MODULE: TP-PURCHASE-RETURN
    // =============================================

    local procedure GetNextSerialNo(): Integer
    var
        AIRIQSeries: Codeunit "AIRIQ Dynamic No Series";
        ExistingReturn: Record "Third Party Purchase Return";
        NextNoText: Code[20];
        NextNo: Integer;
    begin
        NextNoText := AIRIQSeries.GetNextNo('TP-PURCHASE-RETURN');

        if not Evaluate(NextNo, NextNoText) then
            Error(
                'Dynamic module TP-PURCHASE-RETURN must generate a positive integer within 1 to 2147483647. Received: %1.',
                NextNoText);

        if NextNo <= 0 then
            Error(
                'Dynamic module TP-PURCHASE-RETURN must generate a positive Serial No.');

        if ExistingReturn.Get(NextNo) then
            Error(
                'Third Party Purchase Return Serial No. %1 already exists. Check the Active No. Series for TP-PURCHASE-RETURN.',
                NextNo);

        exit(NextNo);
    end;

    local procedure CheckDuplicatePNR()
    var
        ExistingPurchaseReturn: Record "Third Party Purchase Return";
    begin
        if PNR = '' then
            exit;

        ExistingPurchaseReturn.Reset();
        ExistingPurchaseReturn.SetRange(PNR, PNR);

        ExistingPurchaseReturn.SetFilter(
            "Serial No.",
            '<>%1',
            "Serial No.");

        if ExistingPurchaseReturn.FindFirst() then
            Error(
                'Duplicate PNR detected! PNR %1 already exists. Existing Serial No.: %2.',
                PNR,
                ExistingPurchaseReturn."Serial No.");
    end;

    procedure RefreshPostedPurchaseValues()
    var
        OriginalInvoice: Record "Purch. Inv. Header";
        OriginalLine: Record "Purch. Inv. Line";
        InvoicedQty: Decimal;
    begin
        if FindOriginalPostedInvoice(OriginalInvoice, OriginalLine, InvoicedQty) then
            Rate := OriginalLine."Direct Unit Cost";
    end;

    procedure FindOriginalPostedInvoice(
        var OriginalInvoice: Record "Purch. Inv. Header";
        var OriginalLine: Record "Purch. Inv. Line";
        var InvoicedQty: Decimal): Boolean
    var
        PurchaseSource: Record "Third Party Sample Purchase";
        CandidateHeader: Record "Purch. Inv. Header";
        PostedLine: Record "Purch. Inv. Line";
        SourceInvoiceNo: Code[20];
    begin
        Clear(OriginalInvoice);
        Clear(OriginalLine);
        InvoicedQty := 0;

        if PNR = '' then
            exit(false);

        // Provenance: source staging table identifies the purchase module.
        PurchaseSource.SetRange(PNR, PNR);
        PurchaseSource.SetFilter("Purchase Invoice No.", '<>%1', '');

        if not PurchaseSource.FindSet() then
            exit(false);

        repeat
            SourceInvoiceNo := PurchaseSource."Purchase Invoice No.";

            PostedLine.Reset();
            PostedLine.SetRange(Type, PostedLine.Type::Item);
            PostedLine.SetRange(Description, PNR);
            PostedLine.SetFilter(Quantity, '>0');

            if PostedLine.FindSet() then
                repeat
                    CandidateHeader.Get(PostedLine."Document No.");

                    if ((PurchaseSource."Invoice Posted") and
                        (CandidateHeader."No." = SourceInvoiceNo)) or
                       (CandidateHeader."Pre-Assigned No." = SourceInvoiceNo)
                    then begin

                        if OriginalInvoice."No." = '' then begin
                            OriginalInvoice := CandidateHeader;
                            OriginalLine := PostedLine;
                        end else begin

                            if OriginalInvoice."No." <> CandidateHeader."No." then
                                Error(
                                    'PNR %1 matches multiple posted purchase invoices. A unique invoice is required.',
                                    PNR);

                            if (OriginalLine."No." <> PostedLine."No.") or
                               (OriginalLine."Direct Unit Cost" <> PostedLine."Direct Unit Cost")
                            then
                                Error(
                                    'Posted invoice %1 has inconsistent item or rate for PNR %2.',
                                    CandidateHeader."No.",
                                    PNR);
                        end;
                    end;
                until PostedLine.Next() = 0;

        until PurchaseSource.Next() = 0;

        if OriginalInvoice."No." = '' then
            exit(false);

        PostedLine.Reset();
        PostedLine.SetRange("Document No.", OriginalInvoice."No.");
        PostedLine.SetRange(Type, PostedLine.Type::Item);
        PostedLine.SetRange(Description, PNR);
        PostedLine.SetFilter(Quantity, '>0');

        if PostedLine.FindSet() then
            repeat
                InvoicedQty += PostedLine.Quantity;
            until PostedLine.Next() = 0;

        exit(true);
    end;

    procedure GetNumericPax(): Integer
    var
        PaxCount: Integer;
    begin
        if not Evaluate(PaxCount, Pax) then
            Error(
                'PAX must be a positive whole number for PNR %1.',
                PNR);

        if PaxCount <= 0 then
            Error(
                'PAX must be a positive whole number for PNR %1.',
                PNR);

        exit(PaxCount);
    end;

    local procedure CalculateReturnAmount()
    var
        PaxCount: Integer;
    begin
        if not Evaluate(PaxCount, Pax) then
            exit;

        if PaxCount <= 0 then
            exit;

        Amount := PaxCount * ("Cost Value" - "Cancellation Charges");
    end;
}