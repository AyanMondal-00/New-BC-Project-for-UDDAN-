page 50734 "IndiGo Reconciliation List"
{
    Caption = 'IndiGo Reconciliation & Split';
    PageType = List;
    SourceTable = "IndiGo Reconciliation";
    SourceTableView = sorting("Source Organisation Code", "Root PNR", "Group Sequence", "Record Locator", "Transaction Sequence", "Payment Date", "SL. No.") order(ascending);
    ApplicationArea = All;
    UsageCategory = Lists;

    Editable = true;
    InsertAllowed = true;
    ModifyAllowed = true;
    DeleteAllowed = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                ShowCaption = false;

                field("SL. No."; Rec."SL. No.")
                {
                    ApplicationArea = All;
                    Editable = false;
                    ToolTip = 'Specifies the system-generated serial number.';
                }

                field("Date"; Rec."Date")
                {
                    ApplicationArea = All;
                }

                field("Name"; Rec."Name")
                {
                    ApplicationArea = All;
                }

                field("Payment Date"; Rec."Payment Date")
                {
                    ApplicationArea = All;
                }

                field("AG"; Rec."AG")
                {
                    ApplicationArea = All;
                }

                field("Payment Amount"; Rec."Payment Amount")
                {
                    ApplicationArea = All;
                }

                field("Payment Number"; Rec."Payment Number")
                {
                    ApplicationArea = All;
                }

                field("Booking Date"; Rec."Booking Date")
                {
                    ApplicationArea = All;
                }

                field("Record Locator"; Rec."Record Locator")
                {
                    ApplicationArea = All;
                }

                field(
                    "Source Organisation Code";
                    Rec."Source Organisation Code")
                {
                    ApplicationArea = All;
                }

                field("Remarks"; Rec."Remarks")
                {
                    ApplicationArea = All;
                }

                field("Sector"; Rec."Sector")
                {
                    ApplicationArea = All;
                }

                field("Travel Date"; Rec."Travel Date")
                {
                    ApplicationArea = All;
                }

                field("Flight No."; Rec."Flight No.")
                {
                    ApplicationArea = All;
                }

                field("PAX"; Rec."PAX")
                {
                    ApplicationArea = All;
                }

                field("Rate"; Rec."Rate")
                {
                    ApplicationArea = All;
                }

                field("Total"; Rec."Total")
                {
                    ApplicationArea = All;
                }

                field("Temp Cr."; Rec."Temp Cr.")
                {
                    ApplicationArea = All;
                }
            }
        }
    }
}