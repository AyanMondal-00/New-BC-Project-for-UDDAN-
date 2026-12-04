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

        key(PaymentKey; "Payment Number")
        {
        }
    }

    trigger OnInsert()
    var
        AIRIQSeries: Codeunit "AIRIQ Dynamic No Series";
    begin
        if "SL. No." = '' then
            "SL. No." :=
                AIRIQSeries.GetNextNo('INDIGO-RECON-SPLIT');
    end;
}