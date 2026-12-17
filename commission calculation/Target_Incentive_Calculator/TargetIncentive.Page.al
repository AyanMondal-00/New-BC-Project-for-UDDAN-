
page 50429 "Target Incentive"
{
    Caption = 'Target Incentive Statement';
    PageType = List;
    SourceTable = "Target Incentive";
    ApplicationArea = All;
    UsageCategory = Lists;

    Editable = true;
    InsertAllowed = false;
    ModifyAllowed = true;
    DeleteAllowed = true;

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

                field("PNR"; Rec."PNR")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
          

                field("Airline"; Rec."Airline")
                {
                    ApplicationArea = All;
                    Editable = false;
                }

                field("Vendor No."; Rec."Vendor No.")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Vendor Posting Group"; Rec."Vendor Posting Group")
                {
                    ApplicationArea = All;
                    Editable = false;
                }

                field("Airline IDs"; Rec."Airline IDs")
                {
                    ApplicationArea = All;
                    Editable = false;
                }

                field("Type"; Rec."Type")
                {
                    ApplicationArea = All;
                    Editable = false;
                }

                field("Basis"; Rec."Basis")
                {
                    ApplicationArea = All;
                    Editable = false;
                }

                field("Period"; Rec."Period")
                {
                    ApplicationArea = All;
                    Editable = false;
                }

                field("Commission Base"; Rec."Commission Base")
                {
                    ApplicationArea = All;
                    Editable = false;
                }

                field("Percent"; Rec."Percent")
                {
                    ApplicationArea = All;
                    Editable = false;
                }

                field("Commission Amount"; Rec."Commission Amount")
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
                    Style = Strong;
                }

                field("Received On"; Rec."Received On")
                {
                    ApplicationArea = All;
                    Editable = true;

                    trigger OnValidate()
                    begin
                        UpdateStatusStyle();
                        CurrPage.Update(true);
                    end;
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
                    StyleExpr = StatusStyle;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(OpenTargetIncentiveCalculator)
            {
                Caption = 'Target Incentive Calculator';
                ApplicationArea = All;
                Image = Calculate;
                Promoted = true;
                PromotedCategory = Process;
                PromotedIsBig = true;

                trigger OnAction()
                begin
                    Page.Run(50680);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        UpdateStatusStyle();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        UpdateStatusStyle();
    end;

    var
        StatusStyle: Text;

    local procedure UpdateStatusStyle()
    begin
        case Rec."Status" of
            'Received':
                StatusStyle := 'Favorable';
            'Pending':
                StatusStyle := 'Unfavorable';
            else
                StatusStyle := 'Standard';
        end;
    end;
}
