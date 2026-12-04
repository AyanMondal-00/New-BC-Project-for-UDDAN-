pageextension 50730 "AIRIQ IndiGo Import Action" extends "IndiGo Reconciliation List"
{
    layout
    {
        modify(PAX) { BlankZero = true; }
        modify(Rate) { BlankZero = true; }
        modify(Total) { BlankZero = true; }
        modify("Temp Cr.") { BlankZero = true; }
    }

    actions
    {
        addlast(Processing)
        {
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
                    CurrPage.Update(false);
                end;
            }
        }
    }
}
