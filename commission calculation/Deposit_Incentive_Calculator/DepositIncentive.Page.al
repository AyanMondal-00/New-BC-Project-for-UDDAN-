page 50691 "Deposit Incentive Statement"
{
    Caption = 'Deposit Incentive Statement';
    PageType = List;
    SourceTable = "Deposit Incentive";
    ApplicationArea = All;
    UsageCategory = Lists;
    InsertAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Serial No."; Rec."Serial No.")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Ref"; Rec."Ref")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Airline"; Rec."Airline")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Airline IDs"; Rec."Airline IDs")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Date Range"; Rec."Date Range")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Base Amount"; Rec."Base Amount")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Calculation"; Rec."Calculation")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Incentive Amount"; Rec."Incentive Amount")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("GST Percent"; Rec."GST Percent")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("GST Type"; Rec."GST Type")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("GST"; Rec."GST")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Invoice Amount"; Rec."Invoice Amount")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("TDS Percent"; Rec."TDS Percent")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("TDS"; Rec."TDS")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Net Receivable"; Rec."Net Receivable")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Received On"; Rec."Received On")
                {
                    ApplicationArea = All;
                    Editable = true;
                }
                field("Received In"; Rec."Received In")
                {
                    ApplicationArea = All;
                    Editable = true;
                }
                field("Status"; Rec."Status")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(OpenCalculator)
            {
                Caption = 'Deposit Incentive Calculator';
                ApplicationArea = All;
                Image = Calculate;
                Promoted = true;
                PromotedCategory = Process;
                trigger OnAction()
                begin
                    Page.Run(Page::"AIRIQ Deposit Calculator");
                end;
            }
        }
    }
}
