table 50303 "Airline Inventory Payment Due"
{
    Caption = 'Airline Inventory and Payment Due Format';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Serial No."; Code[20])
        {
            Caption = 'Serial No.';
            DataClassification = SystemMetadata;
            Editable = false;
        }

        field(2; "Purchase Date"; DateTime)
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

        field(3; "Travel Date"; DateTime)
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

        field(4; Sector; Text[200])
        {
            Caption = 'Sector';
            DataClassification = CustomerContent;
        }

        field(5; PNR; Text[10])
        {
            Caption = 'PNR';
            DataClassification = CustomerContent;
        }

        field(6; "PAX Count"; Integer)
        {
            Caption = 'PAX Count';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin
                CalculateAmounts();
            end;
        }

        field(7; "Per PAX Rate"; Decimal)
        {
            Caption = 'Per PAX Rate';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin
                CalculateAmounts();
            end;
        }

        field(8; "Total Value"; Decimal)
        {
            Caption = 'Total Value';
            DataClassification = CustomerContent;
        }

        field(9; "Amount Paid"; Decimal)
        {
            Caption = 'Amount Paid';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin
                CalculateBalanceDue();
            end;
        }

        field(10; "Balance Due"; Decimal)
        {
            Caption = 'Balance Due';
            DataClassification = CustomerContent;
        }

        field(11; Airline; Text[100])
        {
            Caption = 'Airline';
            DataClassification = CustomerContent;
        }

        field(12; "Supplier ID"; Code[20])
        {
            Caption = 'Supplier ID';
            DataClassification = CustomerContent;
        }

        field(13; Remark; Text[50])
        {
            Caption = 'Remark';
            DataClassification = CustomerContent;
        }
        field(14; "Source Purchase ID"; Guid)
        {
            Caption = 'Source Purchase SystemId';
            DataClassification = SystemMetadata;
            Editable = false;
        }
        field(15; "Keep Standalone"; Boolean)
        {
            Caption = 'Keep Standalone Inventory';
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
        key(SourcePurchase; "Source Purchase ID") { }
        key(AirlinePNR; Airline, PNR) { }
        key(PNRKey; PNR) { }
    }

    trigger OnInsert()
    var
        NoSeries: Codeunit "No. Series";
        AIRIQSeries: Codeunit "AIRIQ Dynamic No Series";
    begin
        if "Serial No." = '' then
            "Serial No." :=
                AIRIQSeries.GetNextNo('AIRLINE-INVENTORY-DUE');

        CalculateAmounts();
    end;

    trigger OnModify()
    begin
        CalculateAmounts();
    end;

    local procedure CalculateAmounts()
    begin
        "Total Value" := "PAX Count" * "Per PAX Rate";
        CalculateBalanceDue();
    end;

    local procedure CalculateBalanceDue()
    begin
        "Balance Due" := "Total Value" - "Amount Paid";

        if "Balance Due" = 0 then
            Remark := 'NO DUE'
        else
            if "Balance Due" > 0 then
                Remark := 'PAYMENT PENDING'
            else
                Remark := 'EXCESS PAYMENT';
    end;
}
