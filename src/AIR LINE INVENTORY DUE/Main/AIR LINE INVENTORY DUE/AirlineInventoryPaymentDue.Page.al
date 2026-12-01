page 50313 "Airline Inventory Payment Due"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "Airline Inventory Payment Due";
    Caption = 'Airline Inventory Details';

    layout
    {
        area(content)
        {
            repeater(General)
            {
                field("Serial No."; Rec."Serial No.")
                {
                    ApplicationArea = All;
                    Editable = false;
                }

                field("Purchase Date"; Rec."Purchase Date")
                {
                    ApplicationArea = All;
                    Editable = IsStandalone;
                }

                field("Travel Date"; Rec."Travel Date")
                {
                    ApplicationArea = All;
                    Editable = IsStandalone;
                }

                field(Sector; Rec.Sector)
                {
                    ApplicationArea = All;
                    Editable = IsStandalone;
                }

                field(PNR; Rec.PNR)
                {
                    ApplicationArea = All;
                    Editable = IsStandalone;
                }

                field("PAX Count"; Rec."PAX Count")
                {
                    ApplicationArea = All;
                    Editable = IsStandalone;
                }

                field("Per PAX Rate"; Rec."Per PAX Rate")
                {
                    ApplicationArea = All;
                    Editable = IsStandalone;
                }

                field("Total Value"; Rec."Total Value")
                {
                    ApplicationArea = All;
                    Editable = false;
                }

                field("Amount Paid"; Rec."Amount Paid")
                {
                    ApplicationArea = All;
                }

                field("Balance Due"; Rec."Balance Due")
                {
                    ApplicationArea = All;
                    Editable = false;
                }

                field(Airline; Rec.Airline)
                {
                    ApplicationArea = All;
                    Editable = IsStandalone;
                }

                field("Supplier ID"; Rec."Supplier ID")
                {
                    ApplicationArea = All;
                    Editable = IsStandalone;
                }

                field(Remark; Rec.Remark)
                {
                    ApplicationArea = All;
                    Editable = false;
                }
            }
        }
    }

    trigger OnOpenPage()
    var
        Mgt: Codeunit "AIRIQ Inventory Summary Mgt";
        PreviousFilterGroup: Integer;
    begin
        Mgt.RequireReady();

        // Exclude blank PNR without overriding drill-down filters.
        PreviousFilterGroup := Rec.FilterGroup();

        Rec.FilterGroup(100);
        Rec.SetFilter(PNR, '<>%1', '');
        Rec.FilterGroup(PreviousFilterGroup);
    end;

    trigger OnAfterGetRecord()
    begin
        IsStandalone :=
            IsNullGuid(Rec."Source Purchase ID");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        IsStandalone :=
            IsNullGuid(Rec."Source Purchase ID");
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        IsStandalone := true;
        Rec."Keep Standalone" := true;
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        Mgt: Codeunit "AIRIQ Inventory Summary Mgt";
    begin
        Mgt.LockReady();

        Rec."Keep Standalone" := true;

        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    var
        Mgt: Codeunit "AIRIQ Inventory Summary Mgt";
    begin
        Mgt.LockReady();

        exit(true);
    end;

    trigger OnDeleteRecord(): Boolean
    var
        Mgt: Codeunit "AIRIQ Inventory Summary Mgt";
    begin
        Mgt.LockReady();

        if not IsNullGuid(Rec."Source Purchase ID") then
            Error(
                'Delete the linked Sample Purchase instead. Paid inventory cannot be deleted until reconciled.');

        exit(true);
    end;

    procedure SkipInitialSync()
    begin
    end;

    var
        IsStandalone: Boolean;
}