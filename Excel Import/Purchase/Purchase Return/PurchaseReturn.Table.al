table 50302 "Purchase Return"
{
    Caption = 'Purchase Return';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Serial No."; Integer)
        {
            Caption = 'Serial No.';
            DataClassification = SystemMetadata;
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

                Rec."Entry Date" :=
                    CreateDateTime(SelectedDate, CurrentTime);
            end;
        }

        field(3; "Purchase Date"; DateTime)
        {
            Caption = 'Purchase Date';
            DataClassification = CustomerContent;

            trigger OnValidate()
            var
                SelectedDate: Date;
                CurrentTime: Time;
            begin
                SelectedDate := DT2Date(Rec."Purchase Date");

                if DT2Time(Rec."Purchase Date") = 000000T then
                    CurrentTime := DT2Time(CurrentDateTime())
                else
                    CurrentTime := DT2Time(Rec."Purchase Date");

                Rec."Purchase Date" :=
                    CreateDateTime(SelectedDate, CurrentTime);
            end;
        }

        field(4; "Voucher Number"; Code[50])
        {
            Caption = 'Voucher Number';
            DataClassification = CustomerContent;
        }

        field(5; Airline; Text[100])
        {
            Caption = 'Airline';
            DataClassification = CustomerContent;
        }

        field(6; "Airline ID"; Code[20])
        {
            Caption = 'Airline ID';
            DataClassification = CustomerContent;
        }

        field(7; "Airline Code"; Code[20])
        {
            Caption = 'Airline Code';
            DataClassification = CustomerContent;
            ObsoleteState = Removed;
            ObsoleteReason = 'Field is no longer used.';
        }

        field(8; Country; Text[50])
        {
            Caption = 'Country';
            DataClassification = CustomerContent;
        }

        field(9; Type; Text[50])
        {
            Caption = 'Type';
            DataClassification = CustomerContent;
        }

        field(10; Sector; Text[200])
        {
            Caption = 'Sector';
            DataClassification = CustomerContent;
        }

        field(11; PNR; Text[10])
        {
            Caption = 'PNR';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin
                RefreshPostedPurchaseValues();
            end;
        }

        field(12; Reference; Text[100])
        {
            Caption = 'Reference';
            DataClassification = CustomerContent;
        }

        field(13; Narration; Text[250])
        {
            Caption = 'Narration';
            DataClassification = CustomerContent;
        }

        // =========================================
        // PAX - AUTOMATIC AMOUNT CALCULATION
        // =========================================

        field(14; Pax; Integer)
        {
            Caption = 'Pax';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin
                CalculateReturnAmount();
            end;
        }

        // =========================================
        // BASE FARE
        // =========================================

        field(15; "Base Fare"; Decimal)
        {
            Caption = 'Base Fare';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin
                CalculateReturnAmount();
            end;
        }

        // =========================================
        // OTHER CHARGES
        // =========================================

        field(16; Others; Decimal)
        {
            Caption = 'Others';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin
                CalculateReturnAmount();
            end;
        }

        // =========================================
        // RATE = BASE FARE + OTHERS
        // =========================================

        field(17; Rate; Decimal)
        {
            Caption = 'Rate';
            DataClassification = CustomerContent;
            Editable = true;
        }

        field(18; Discount; Decimal)
        {
            Caption = 'Discount';
            DataClassification = CustomerContent;
        }

        field(19; "XXLN Charges"; Decimal)
        {
            Caption = 'XXLN Charges';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin
                Rec.Amount :=
                    Rec.Pax * (Rec.Rate - Rec."XXLN Charges");
            end;
        }

        // =========================================
        // AMOUNT = PAX * (RATE - XXLN CHARGES PER PAX)
        // =========================================

        field(20; Amount; Decimal)
        {
            Caption = 'Amount';
            DataClassification = CustomerContent;
            Editable = true;
        }

        field(21; "Travel Date"; DateTime)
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

                Rec."Travel Date" :=
                    CreateDateTime(SelectedDate, CurrentTime);
            end;
        }

        field(22; "Departure Time"; Time)
        {
            Caption = 'Departure Time';
            DataClassification = CustomerContent;
        }

        field(23; "Arrival Time"; Time)
        {
            Caption = 'Arrival Time';
            DataClassification = CustomerContent;
        }

        field(24; "Flight No."; Code[30])
        {
            Caption = 'Flight No';
            DataClassification = CustomerContent;
        }

        field(26; "Cost Revision"; Option)
        {
            Caption = 'Cost Revision';
            OptionMembers = Yes,No;
            DataClassification = CustomerContent;
        }
    }

    keys
    {
        key(PK; "Serial No.")
        {
            Clustered = true;
        }
    }

    // =========================================
    // AUTOMATIC SERIAL NUMBER GENERATION
    // =========================================

    trigger OnInsert()
    begin
        if "Serial No." = 0 then
            "Serial No." := GetNextSerialNo();

        RefreshPostedPurchaseValues();

        if Rate = 0 then
            Rate := "Base Fare" + Others;

        if Amount = 0 then
            Amount := Pax * (Rate - "XXLN Charges");
    end;

    // =========================================
    // RATE AND AMOUNT CALCULATION
    // =========================================

    local procedure CalculateReturnAmount()
    begin
        Rec.Rate := Rec."Base Fare" + Rec.Others;

        Rec.Amount :=
            Rec.Pax * (Rec.Rate - Rec."XXLN Charges");
    end;

    // =========================================
    // REFRESH POSTED PURCHASE INVOICE VALUES
    // =========================================

    procedure RefreshPostedPurchaseValues()
    var
        OriginalInvoice: Record "Purch. Inv. Header";
        OriginalLine: Record "Purch. Inv. Line";
        InvoicedQty: Decimal;
    begin
        if FindOriginalPostedInvoice(
            OriginalInvoice,
            OriginalLine,
            InvoicedQty)
        then
            ApplyPostedPurchaseValues(OriginalLine);
    end;

    // =========================================
    // FIND ORIGINAL POSTED PURCHASE INVOICE
    // USING PNR
    // =========================================

    procedure FindOriginalPostedInvoice(
        var OriginalInvoice: Record "Purch. Inv. Header";
        var OriginalLine: Record "Purch. Inv. Line";
        var InvoicedQty: Decimal): Boolean
    var
        PostedLine: Record "Purch. Inv. Line";
    begin
        Clear(OriginalInvoice);
        Clear(OriginalLine);

        InvoicedQty := 0;

        if PNR = '' then
            exit(false);

        PostedLine.SetRange(
            Type,
            PostedLine.Type::Item);

        PostedLine.SetRange("No.", PNR);

        PostedLine.SetFilter(Quantity, '>0');

        if not PostedLine.FindSet() then
            exit(false);

        OriginalLine := PostedLine;

        OriginalInvoice.Get(
            OriginalLine."Document No.");

        repeat
            if PostedLine."Document No." <>
               OriginalInvoice."No."
            then
                Error(
                    'PNR %1 matches multiple posted purchase invoices (%2 and %3). A unique original invoice is required.',
                    PNR,
                    OriginalInvoice."No.",
                    PostedLine."Document No.");

            if
                (PostedLine."Sample Base Fare" <>
                 OriginalLine."Sample Base Fare") or
                (PostedLine."Sample Other Charges" <>
                 OriginalLine."Sample Other Charges")
            then
                Error(
                    'Posted purchase invoice %1 has different fares for PNR %2. Resolve the conflicting values before continuing.',
                    OriginalInvoice."No.",
                    PNR);

            InvoicedQty += PostedLine.Quantity;

        until PostedLine.Next() = 0;

        exit(true);
    end;

    // =========================================
    // APPLY ORIGINAL POSTED INVOICE VALUES
    // =========================================

    procedure ApplyPostedPurchaseValues(
        OriginalLine: Record "Purch. Inv. Line")
    begin
        "Base Fare" :=
            OriginalLine."Sample Base Fare";

        Others :=
            OriginalLine."Sample Other Charges";

        CalculateReturnAmount();
    end;

    // =========================================
    // STANDARD BC NUMBER SERIES - N-PCM
    // =========================================

    local procedure GetNextSerialNo(): Integer
    var
        NoSeries: Codeunit "No. Series";
        AIRIQSeries: Codeunit "AIRIQ Dynamic No Series";
        PurchaseReturn: Record "Purchase Return";
        NextNoText: Code[20];
        NextNo: Integer;
    begin
        NextNoText :=
            AIRIQSeries.GetNextNo('NORMAL-PURCHASE-RETURN');

        if not Evaluate(NextNo, NextNoText) then
            Error(
                'No. Series N-PR must generate a positive integer within 1 to 2147483647. Received: %1.',
                NextNoText);

        if NextNo <= 0 then
            Error(
                'No. Series N-PR must generate a positive Serial No.');

        if PurchaseReturn.Get(NextNo) then
            Error(
                'Purchase Return Serial No. %1 already exists. Check No. Series N-PR.',
                NextNo);

        exit(NextNo);
    end;
}