pageextension 50744 "AIRIQ IndiGo JV Action" extends "IndiGo Reconciliation List"
{
    layout
    {
        addafter(Remarks)
        {
            field("JV Created"; Rec."JV Created") { ApplicationArea = All; Editable = false; }
            field("JV Document No."; Rec."JV Document No.") { ApplicationArea = All; Editable = false; }
        }
    }
    actions
    {
        addlast(Processing)
        {
            action(CreateIndiGoJournalVoucher)
            {
                ApplicationArea = All;
                Caption = 'Create Journal Voucher';
                Image = NewDocument;
                ToolTip = 'Creates one unposted Journal Voucher for the selected repayment or additional charge.';
                trigger OnAction()
                var
                    Selected: Record "IndiGo Reconciliation";
                    JV: Codeunit "AIRIQ IndiGo JV Creation";
                    DocumentNo: Code[20];
                begin
                    CurrPage.SetSelectionFilter(Selected);
                    if Selected.Count() <> 1 then
                        Error('Select exactly one reconciliation entry.');
                    Selected.FindFirst();
                    Selected.TestField("SL. No.");
                    if not Confirm('Create an unposted Journal Voucher for PNR %1, amount %2?', false, Selected."Record Locator", Selected."Payment Amount") then
                        exit;
                    DocumentNo := JV.CreateVoucher(Selected."SL. No.");
                    CurrPage.Update(false);
                    Message('Journal Voucher %1 created in batch DEFAULT. Review it before posting.', DocumentNo);
                end;
            }
        }
    }
}
