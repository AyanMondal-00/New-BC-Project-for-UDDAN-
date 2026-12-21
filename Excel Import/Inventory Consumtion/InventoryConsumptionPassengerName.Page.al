page 50423 "Inventory Consumption Pasenger"
{
    Caption = 'Inventory Consumption Passenger Name List';
    PageType = List;
    DelayedInsert = true;
    SourceTable = "Inventory Consumption Pasenger";
    ApplicationArea = All;
    UsageCategory = Lists;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Ref No./AQ Number"; Rec."Ref No./AQ Number")
                {
                    ApplicationArea = All;
                    Editable = false;
                }

                field(PNR; Rec.PNR)
                {
                    ApplicationArea = All;
                    Editable = false;
                }

                field("SL No."; Rec."SL No.")
                {
                    Caption = 'Serial No.';
                    ApplicationArea = All;
                    Editable = false;
                }

                field("Passenger Name"; Rec."Passenger Name")
                {
                    ApplicationArea = All;
                }

                field("ID"; Rec."ID")
                {
                    ApplicationArea = All;
                }

                field("Type"; Rec."Type")
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec."SL No." := '';
        Rec."Ref No./AQ Number" := CurrentRefNo_AQNumber;
        Rec.PNR := CurrentPNR;

    end;

    procedure SetRefNoAQNumber(
        AQNumber: Integer;
        PNRNo: Text[10])
    begin
        CurrentRefNo_AQNumber := AQNumber;
        CurrentPNR := PNRNo;

        Rec.SetRange(
            "Ref No./AQ Number",
            CurrentRefNo_AQNumber);

        Rec.SetRange(
            PNR,
            CurrentPNR);
    end;

    var
        CurrentRefNo_AQNumber: Integer;
        CurrentPNR: Text[10];
}