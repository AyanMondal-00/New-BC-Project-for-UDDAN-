page 50713 "AIRIQ SP Action Logs"
{
    PageType = List;
    SourceTable = "AIRIQ SP Action Log";
    Caption = 'Sample Purchase Action Logs';
    ApplicationArea = All;
    UsageCategory = Lists;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = false;
    layout
    {
        area(Content)
        {
            repeater(Logs)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field("Action Type"; Rec."Action Type") { ApplicationArea = All; }
                field("Triggered By"; Rec."Triggered By") { ApplicationArea = All; }
                field("Company Name"; Rec."Company Name") { ApplicationArea = All; }
                field("Started At"; Rec."Started At") { ApplicationArea = All; }
                field("Completed At"; Rec."Completed At") { ApplicationArea = All; }
                field(Status; Rec.Status) { ApplicationArea = All; }
                field("Selected Count"; Rec."Selected Count") { ApplicationArea = All; }
                field("Created Count"; Rec."Created Count") { ApplicationArea = All; }
                field("Reused Count"; Rec."Reused Count") { ApplicationArea = All; }
                field("Skipped Count"; Rec."Skipped Count") { ApplicationArea = All; }
                field("Failed Count"; Rec."Failed Count") { ApplicationArea = All; }
                field("Last Error"; Rec."Last Error") { ApplicationArea = All; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ShowErrors)
            {
                Caption = 'View Errors';
                ApplicationArea = All;
                Image = History;
                trigger OnAction()
                var
                    Details: Record "AIRIQ SP Action Error";
                begin
                    Details.SetRange("Action Log Entry No.", Rec."Entry No.");
                    Page.Run(Page::"AIRIQ SP Action Errors", Details);
                end;
            }
            action(ShowAuditSetup)
            {
                Caption = 'Log Retention Setup';
                ApplicationArea = All;
                Image = Setup;
                trigger OnAction()
                begin
                    Page.Run(Page::"AIRIQ SP Audit Setup");
                end;
            }
        }
    }
}
