page 50741 "AIRIQ Inventory Legacy Mapping"
{
    PageType = List;
    SourceTable = "Airline Inventory Payment Due";
    ApplicationArea = All;
    UsageCategory = None;
    Caption = 'AIRIQ Inventory Legacy Mapping';
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Serial No."; Rec."Serial No.") { ApplicationArea = All; }
                field(Airline; Rec.Airline) { ApplicationArea = All; }
                field(PNR; Rec.PNR) { ApplicationArea = All; }
                field("Supplier ID"; Rec."Supplier ID") { ApplicationArea = All; }
                field("Purchase Date"; Rec."Purchase Date") { ApplicationArea = All; }
                field("Total Value"; Rec."Total Value") { ApplicationArea = All; }
                field("Amount Paid"; Rec."Amount Paid") { ApplicationArea = All; }
                field("Keep Standalone"; Rec."Keep Standalone") { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(LinkSource)
            {
                ApplicationArea = All;
                Caption = 'Link to Sample Purchase';
                Image = Link;
                trigger OnAction()
                var
                    Input: Page "AIRIQ Inventory Link Dialog";
                    Worker: Codeunit "AIRIQ Inventory Sync Batch";
                    SourceNo: Code[20];
                begin
                    if Input.RunModal() <> Action::OK then exit;
                    SourceNo := Input.GetSourceNo();
                    if SourceNo = '' then Error('Choose a Sample Purchase serial number.');
                    if not Confirm('Link inventory %1 (paid %2) to Sample Purchase %3? Verify the original payment belongs to that purchase.', false, Rec."Serial No.", Rec."Amount Paid", SourceNo) then exit;
                    Worker.LinkLegacyManually(Rec."Serial No.", SourceNo);
                    CurrPage.Update(false);
                end;
            }
            action(KeepStandalone)
            {
                ApplicationArea = All;
                Caption = 'Keep as Standalone';
                Image = Approve;
                trigger OnAction()
                var
                    Worker: Codeunit "AIRIQ Inventory Sync Batch";
                begin
                    if not Confirm('Keep inventory %1 as a separate manual record? Do not choose this if it duplicates a Sample Purchase; its full amounts remain in the report.', false, Rec."Serial No.") then exit;
                    Worker.KeepLegacyStandalone(Rec."Serial No.");
                    CurrPage.Update(false);
                end;
            }
        }
    }
    trigger OnOpenPage()
    var
        EmptyID: Guid;
    begin
        Rec.SetRange("Source Purchase ID", EmptyID);
        Rec.SetRange("Keep Standalone", false);
    end;
}
