page 50739 "AIRIQ Inventory Sync Admin"
{
    PageType = Card;
    SourceTable = "AIRIQ Inventory Sync State";
    ApplicationArea = All;
    UsageCategory = Administration;
    Caption = 'AIRIQ Inventory Sync Admin';
    InsertAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            group(Status)
            {
                Caption = 'Company-specific initialization';
                field(Phase; Rec.Phase) { ApplicationArea = All; Editable = false; }
                field("Last Serial No."; Rec."Last Serial No.") { ApplicationArea = All; Editable = false; }
                field("Batch Size"; Rec."Batch Size") { ApplicationArea = All; }
                field("Processed Records"; Rec."Processed Records") { ApplicationArea = All; Editable = false; }
                field("Last Batch At"; Rec."Last Batch At") { ApplicationArea = All; Editable = false; }
                field("Last Sync At"; Rec."Last Sync At") { ApplicationArea = All; Editable = false; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(RunBatch)
            {
                ApplicationArea = All;
                Caption = 'Run One Batch';
                Image = Start;
                trigger OnAction()
                var
                    Worker: Codeunit "AIRIQ Inventory Sync Batch";
                begin
                    CurrPage.SaveRecord();
                    Worker.RunNextBatch();
                    Rec.Get('SETUP');
                    CurrPage.Update(false);
                end;
            }
            action(RefreshStatus)
            {
                ApplicationArea = All;
                Caption = 'Refresh Status';
                Image = Refresh;
                trigger OnAction()
                begin
                    Rec.Get('SETUP');
                    CurrPage.Update(false);
                end;
            }
            action(ReviewLegacy)
            {
                ApplicationArea = All;
                Caption = 'Review Legacy Mapping';
                Image = List;
                RunObject = page "AIRIQ Inventory Legacy Mapping";
            }
            action(Rebuild)
            {
                ApplicationArea = All;
                Caption = 'Start Summary Rebuild';
                Image = Refresh;
                trigger OnAction()
                var
                    Worker: Codeunit "AIRIQ Inventory Sync Batch";
                begin
                    if not Confirm('Start a background summary rebuild? Purchase changes will be paused until Ready. Continue?', false) then exit;
                    CurrPage.SaveRecord();
                    Worker.StartRebuild();
                    Rec.Get('SETUP');
                    CurrPage.Update(false);
                end;
            }
        }
    }
    trigger OnOpenPage()
    var
        Worker: Codeunit "AIRIQ Inventory Sync Batch";
    begin
        if not Rec.Get('SETUP') then begin
            if not Confirm('Initialize this company during a maintenance window? Sample Purchase writes are paused until Ready. Continue?', false) then
                Error('Initialization was cancelled.');
            Worker.Initialize();
            Rec.Get('SETUP');
        end;
        Rec.SetRange(Code, 'SETUP');
    end;
}
