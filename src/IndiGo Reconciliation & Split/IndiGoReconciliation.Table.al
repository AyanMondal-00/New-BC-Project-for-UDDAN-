table 50734 "IndiGo Reconciliation"
{
    Caption = 'IndiGo Reconciliation & Split';
    DataClassification = CustomerContent;
    DrillDownPageId = "IndiGo Reconciliation List";
    LookupPageId = "IndiGo Reconciliation List";

    fields
    {
        field(1; "SL. No."; Code[20])
        {
            Caption = 'SL. No.';
            DataClassification = SystemMetadata;
            Editable = false;
        }

        field(2; "Date"; DateTime)
        {
            Caption = 'Date';
            DataClassification = CustomerContent;

            trigger OnValidate()
            var
                SelectedDate: Date;
                CurrentTime: Time;
            begin
                if Rec."Date" = 0DT then
                    exit;

                SelectedDate := DT2Date(Rec."Date");

                if DT2Time(Rec."Date") = 000000T then
                    CurrentTime := DT2Time(CurrentDateTime())
                else
                    CurrentTime := DT2Time(Rec."Date");

                Rec."Date" :=
                    CreateDateTime(SelectedDate, CurrentTime);
            end;
        }

        field(3; "Name"; Text[150])
        {
            Caption = 'Name';
            DataClassification = CustomerContent;
        }

        field(4; "Payment Date"; DateTime)
        {
            Caption = 'Payment Date';
            DataClassification = CustomerContent;

            trigger OnValidate()
            var
                SelectedDate: Date;
                CurrentTime: Time;
            begin
                if Rec."Payment Date" = 0DT then
                    exit;

                SelectedDate := DT2Date(Rec."Payment Date");

                if DT2Time(Rec."Payment Date") = 000000T then
                    CurrentTime := DT2Time(CurrentDateTime())
                else
                    CurrentTime := DT2Time(Rec."Payment Date");

                Rec."Payment Date" :=
                    CreateDateTime(SelectedDate, CurrentTime);
            end;
        }

        field(5; "AG"; Code[30])
        {
            Caption = 'AG';
            DataClassification = CustomerContent;
        }

        field(6; "Payment Amount"; Decimal)
        {
            Caption = 'Payment Amount';
            DataClassification = CustomerContent;
        }

        field(7; "Payment Number"; Code[50])
        {
            Caption = 'Payment Number';
            DataClassification = CustomerContent;
        }

        field(8; "Booking Date"; DateTime)
        {
            Caption = 'Booking Date';
            DataClassification = CustomerContent;

            trigger OnValidate()
            var
                SelectedDate: Date;
                CurrentTime: Time;
            begin
                if Rec."Booking Date" = 0DT then
                    exit;

                SelectedDate := DT2Date(Rec."Booking Date");

                if DT2Time(Rec."Booking Date") = 000000T then
                    CurrentTime := DT2Time(CurrentDateTime())
                else
                    CurrentTime := DT2Time(Rec."Booking Date");

                Rec."Booking Date" :=
                    CreateDateTime(SelectedDate, CurrentTime);
            end;
        }

        field(9; "Record Locator"; Text[50])
        {
            Caption = 'Record Locator';
            DataClassification = CustomerContent;
        }

        field(10; "Source Organisation Code"; Text[50])
        {
            Caption = 'Source Organisation Code';
            DataClassification = CustomerContent;
        }

        field(11; "Remarks"; Text[250])
        {
            Caption = 'Remarks';
            DataClassification = CustomerContent;
        }

        field(12; "Sector"; Text[100])
        {
            Caption = 'Sector';
            DataClassification = CustomerContent;
        }

        field(13; "Travel Date"; DateTime)
        {
            Caption = 'Travel Date';
            DataClassification = CustomerContent;

            trigger OnValidate()
            var
                SelectedDate: Date;
                CurrentTime: Time;
            begin
                if Rec."Travel Date" = 0DT then
                    exit;

                SelectedDate := DT2Date(Rec."Travel Date");

                if DT2Time(Rec."Travel Date") = 000000T then
                    CurrentTime := DT2Time(CurrentDateTime())
                else
                    CurrentTime := DT2Time(Rec."Travel Date");

                Rec."Travel Date" :=
                    CreateDateTime(SelectedDate, CurrentTime);
            end;
        }

        field(14; "Flight No."; Text[20])
        {
            Caption = 'Flight No.';
            DataClassification = CustomerContent;
        }

        field(15; "PAX"; Integer)
        {
            Caption = 'PAX';
            DataClassification = CustomerContent;
        }

        field(16; "Rate"; Decimal)
        {
            Caption = 'Rate';
            DataClassification = CustomerContent;
        }

        field(17; "Total"; Decimal)
        {
            Caption = 'Total';
            DataClassification = CustomerContent;
        }

        field(18; "Temp Cr."; Decimal)
        {
            Caption = 'Temp Cr.';
            DataClassification = CustomerContent;
        }
        field(19; "Root PNR"; Text[50])
        {
            DataClassification = CustomerContent;
            Editable = false;
        }
        field(20; "Parent PNR"; Text[50])
        {
            DataClassification = CustomerContent;
            Editable = false;
        }
        field(21; "Group Sequence"; Integer)
        {
            DataClassification = SystemMetadata;
            Editable = false;
        }
        field(22; "Transaction Sequence"; Integer)
        {
            DataClassification = SystemMetadata;
            Editable = false;
        }
        field(23; "Validation Status"; Text[250]) { DataClassification = CustomerContent; Editable = false; }
        field(24; "Matched Invoice No."; Code[20]) { DataClassification = CustomerContent; Editable = false; }
        field(25; "Purchase Posting Date"; Date) { DataClassification = CustomerContent; Editable = false; }
        field(26; "RAW Data Captured"; Boolean) { DataClassification = SystemMetadata; Editable = false; }
        field(27; "RAW PAX"; Integer) { DataClassification = CustomerContent; Editable = false; }
        field(28; "RAW Sector"; Text[100]) { DataClassification = CustomerContent; Editable = false; }
        field(29; "RAW Flight No."; Text[20]) { DataClassification = CustomerContent; Editable = false; }
        field(30; "RAW Travel Date"; DateTime) { DataClassification = CustomerContent; Editable = false; }
        field(31; "Charge Evidence"; Boolean) { DataClassification = CustomerContent; Editable = false; }
        field(32; "Legacy Snapshot Saved"; Boolean) { DataClassification = SystemMetadata; Editable = false; }

    }

    keys
    {
        key(PK; "SL. No.")
        {
            Clustered = true;
        }

        key(PNRKey; "Record Locator")
        {
        }

        key(FamilySort; "Source Organisation Code", "Root PNR", "Group Sequence", "Record Locator", "Transaction Sequence", "Payment Date", "SL. No.")
        {
        }

        key(ReprocessOrder; "Source Organisation Code", "Record Locator", "Transaction Sequence", "Payment Date", "SL. No.") { }

        key(PaymentKey; "Payment Number")
        {
        }
    }

    trigger OnInsert()
    var
        AIRIQSeries: Codeunit "AIRIQ Dynamic No Series";
    begin
        if "Root PNR" = '' then
            "Root PNR" := "Record Locator";
        if not Evaluate("Transaction Sequence", "Payment Number") then
            "Transaction Sequence" := 2147483647;
        if "Transaction Sequence" <= 0 then
            "Transaction Sequence" := 2147483647;
        if "SL. No." = '' then
            "SL. No." :=
                AIRIQSeries.GetNextNo('INDIGO-RECON-SPLIT');
    end;
}