
page 50427 "Annual PLB"
{
    Caption = 'Annual PLB Statement';
    PageType = List;
    SourceTable = "Annual PLB";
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
                    Caption = 'Serial No.';
                    ApplicationArea = All;
                    Editable = false;
                    ToolTip = 'Automatically generated Annual PLB serial number.';
                }

                field("PNR"; Rec."PNR")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the reference.';
                }

                field("Airline"; Rec."Airline")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the airline.';
                }

                field("Vendor No."; Rec."Vendor No.")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the individually selected vendor.';
                }
                field("Vendor Posting Group"; Rec."Vendor Posting Group")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the selected vendor posting group.';
                }
                field("Airline ID's"; Rec."Airline ID's")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the airline IDs.';
                }

                field("Type"; Rec."Type")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the transaction type.';
                }

                field("Basis"; Rec."Basis")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the commission calculation basis.';
                }

                field("Period"; Rec."Period")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the commission period.';
                }

                field("Commission Base"; Rec."Commission Base")
                {
                    ApplicationArea = All;
                    Editable = false;
                    ToolTip = 'Specifies the commission calculation base.';
                }

                field("Commission %"; Rec."Commission %")
                {
                    Caption = '%';
                    ApplicationArea = All;
                    Editable = false;
                    ToolTip = 'Specifies the commission percentage.';
                }

                field("Commission Amount"; Rec."Commission Amount")
                {
                    ApplicationArea = All;
                    Editable = false;
                    ToolTip = 'Specifies the calculated commission amount.';
                }


                field("GST"; Rec."GST")
                {
                    ApplicationArea = All;
                    Editable = false;
                    ToolTip = 'Specifies the GST amount.';
                }

                field("Invoice Amount"; Rec."Invoice Amount")
                {
                    ApplicationArea = All;
                    Editable = false;
                    ToolTip = 'Specifies the commission invoice amount including GST.';
                }

                field("TDS"; Rec."TDS")
                {
                    ApplicationArea = All;
                    Editable = false;
                    ToolTip = 'Specifies the TDS amount.';
                }

                field("Net Receivable"; Rec."Net Receivable")
                {
                    ApplicationArea = All;
                    Editable = false;
                    Style = Strong;
                    ToolTip = 'Specifies the net receivable amount.';
                }

                field("Received On"; Rec."Received On")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the date when payment was received.';

                    trigger OnValidate()
                    begin
                        UpdateStatusStyle();
                        CurrPage.Update(false);
                    end;
                }

                field("Received In"; Rec."Received In")
                {
                    ApplicationArea = All;
                    ToolTip = 'Specifies the bank or account where payment was received.';
                }

                field("Status"; Rec."Status")
                {
                    ApplicationArea = All;
                    Editable = false;
                    StyleExpr = StatusStyle;
                    ToolTip = 'Specifies whether payment is Received or Pending.';
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(OpenAnnualPLBCalculator)
            {
                Caption = 'Annual PLB Calculator';
                ApplicationArea = All;
                Image = Calculate;
                Promoted = true;
                PromotedCategory = Process;
                ToolTip = 'Opens the Annual PLB Commission Calculator.';

                trigger OnAction()
                begin
                    Page.Run(Page::"AIRIQ Annual PLB Calculator");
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
