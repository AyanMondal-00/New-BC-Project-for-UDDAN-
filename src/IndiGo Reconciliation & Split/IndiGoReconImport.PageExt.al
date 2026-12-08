pageextension 50730 "AIRIQ IndiGo Import Action" extends "IndiGo Reconciliation List"
{
    layout
    {
        addafter(Remarks)
        {
            field("Validation Status"; Rec."Validation Status") { ApplicationArea = All; Editable = false; }
            field("Matched Invoice No."; Rec."Matched Invoice No.") { ApplicationArea = All; Editable = false; }
            field("Purchase Posting Date"; Rec."Purchase Posting Date") { ApplicationArea = All; Editable = false; }
        }
        modify(PAX) { BlankZero = true; }
        modify(Rate) { BlankZero = true; }
        modify(Total) { BlankZero = true; }
        modify("Temp Cr.") { BlankZero = true; }
    }

    actions
    {
        addlast(Processing)
        {
            action(ReprocessIndiGoRecon)
            {
                ApplicationArea = All;
                Caption = 'Reprocess Reconciliation';
                Image = Refresh;
                ToolTip = 'Reclassifies existing AG records, fetches posted invoice rates and rebuilds PNR grouping. Does not create or post accounting documents.';
                trigger OnAction()
                var
                    ImportMgt: Codeunit "AIRIQ IndiGo Recon Import";
                begin
                    if not Confirm('Reprocess all AG reconciliation records in this company? Existing classifications and calculated values will be updated.', false) then
                        exit;
                    ImportMgt.ReprocessReconciliation();
                    CurrPage.Update(false);
                    Message('Reconciliation reprocessed. Check Validation Status for exceptions.');
                end;
            }
            action(RebuildIndiGoFamilySort)
            {
                ApplicationArea = All;
                Caption = 'Rebuild PNR Sorting';
                Image = Refresh;
                ToolTip = 'Rebuilds parent-child groups and numeric payment ordering for existing reconciliation records. Does not change payment amounts or classification.';
                trigger OnAction()
                var
                    ImportMgt: Codeunit "AIRIQ IndiGo Recon Import";
                begin
                    if not Confirm('Rebuild PNR sorting for all reconciliation records in this company?', false) then
                        exit;
                    ImportMgt.RebuildAllFamilySorting();
                    Rec.SetCurrentKey("Source Organisation Code", "Root PNR", "Group Sequence", "Record Locator", "Transaction Sequence", "Payment Date", "SL. No.");
                    Rec.Ascending(true);
                    CurrPage.Update(false);
                    Message('PNR sorting rebuilt.');
                end;
            }
            action(ImportIndiGoRawExcel)
            {
                ApplicationArea = All;
                Caption = 'Import RAW Excel';
                Image = ImportExcel;
                trigger OnAction()
                var
                    ImportMgt: Codeunit "AIRIQ IndiGo Recon Import";
                begin
                    ImportMgt.ImportExcel();
                    Rec.SetCurrentKey("Source Organisation Code", "Root PNR", "Group Sequence", "Record Locator", "Transaction Sequence", "Payment Date", "SL. No.");
                    Rec.Ascending(true);
                    CurrPage.Update(false);
                end;
            }
        }
    }
}
