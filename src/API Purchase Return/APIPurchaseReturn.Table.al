table 50476 "API Purchase Return"
{
    Caption = 'API Purchase Return';
    DataClassification = CustomerContent;
    DrillDownPageId = "API Purchase Return";
    LookupPageId = "API Purchase Return";

    fields
    {
        field(1; "Serial No."; Code[20])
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

                Rec."Entry Date" :=
                    CreateDateTime(SelectedDate, CurrentTime);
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

                Rec."Refund Date" :=
                    CreateDateTime(SelectedDate, CurrentTime);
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
        }

        field(16; "Cancellation Charges"; Decimal)
        {
            Caption = 'Cancellation Charges';
            DataClassification = CustomerContent;
            DecimalPlaces = 0 : 5;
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

                Rec."Travel Date" :=
                    CreateDateTime(SelectedDate, CurrentTime);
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
        // =========================================
        // GENERATE SERIAL NO. FROM BC NUMBER SERIES
        // NUMBER SERIES CODE: API-PR
        // =========================================

        "Serial No." := GetNextSerialNo();

        // PNR Duplicate Validation
        // Blank PNR is allowed during manual entry.

        CheckDuplicatePNR();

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
    // SUPPORTS CODE[20] WITHOUT INTEGER OVERFLOW
    // =============================================

    local procedure GetNextSerialNo(): Code[20]
    var
        NoSeries: Codeunit "No. Series";
        AIRIQSeries: Codeunit "AIRIQ Dynamic No Series";
        ExistingReturn: Record "API Purchase Return";
        NextNo: Code[20];
    begin
        NextNo := AIRIQSeries.GetNextNo('API-PURCHASE-RETURN');

        if NextNo = '' then
            Error(
                'No. Series API-PR must generate a valid Serial No.');

        // Additional duplicate Serial No. protection.

        if ExistingReturn.Get(NextNo) then
            Error(
                'API Purchase Return Serial No. %1 already exists. Check No. Series API-PR.',
                NextNo);

        exit(NextNo);
    end;

    // =============================================
    // DUPLICATE PNR VALIDATION
    // BLANK PNR ALLOWED FOR MANUAL ENTRY
    // =============================================

    local procedure CheckDuplicatePNR()
    var
        ExistingPurchaseReturn: Record "API Purchase Return";
    begin
        // Allow blank PNR during manual entry
        // and Business Central automatic saving.

        if PNR = '' then
            exit;

        ExistingPurchaseReturn.Reset();

        ExistingPurchaseReturn.SetRange(
            PNR,
            PNR);

        // Exclude current record during modification.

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
}