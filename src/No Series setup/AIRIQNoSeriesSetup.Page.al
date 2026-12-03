page 50743 "AIRIQ No Series Setup"
{
    Caption = 'AIRIQ No. Series Setup';
    PageType = List;
    SourceTable = "AIRIQ No Series Mapping";
    ApplicationArea = All;
    UsageCategory = Administration;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = true;

    layout
    {
        area(Content)
        {
            repeater(Modules)
            {
                field("Module Code"; Rec."Module Code") { ApplicationArea = All; Editable = false; }
                field(Description; Rec.Description) { ApplicationArea = All; Editable = false; }
                field("Active No. Series"; Rec."Active No. Series") { ApplicationArea = All; }
                field("Next No. Series"; Rec."Next No. Series") { ApplicationArea = All; }
                field("Numeric Only"; Rec."Numeric Only") { ApplicationArea = All; Editable = false; }
                field("Auto Rollover"; Rec."Auto Rollover")
                {
                    ApplicationArea = All;
                    ToolTip = 'When enabled, after the active number series is exhausted the configured Next No. Series becomes active automatically.';
                }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ShowRolloverHistory)
            {
                Caption = 'Rollover History';
                ApplicationArea = All;
                Image = History;
                RunObject = page "AIRIQ No Series Switch Log";
                RunPageLink = "Module Code" = field("Module Code");
            }
            action(InitializeMissingMappings)
            {
                Caption = 'Initialize Missing Mappings';
                ApplicationArea = All;
                Image = Setup;
                trigger OnAction()
                var
                    Manager: Codeunit "AIRIQ Dynamic No Series";
                begin
                    Manager.InitializeMappings();
                    CurrPage.Update(false);
                    Message('Missing AIRIQ module mappings initialized. Please review all active series before entering records.');
                end;
            }
            action(ActivateConfiguredNextSeries)
            {
                Caption = 'Activate Next Series';
                ApplicationArea = All;
                Image = Change;
                trigger OnAction()
                var
                    Manager: Codeunit "AIRIQ Dynamic No Series";
                begin
                    if not Confirm('Activate the next series for module %1? Existing document numbers will not change.', false, Rec."Module Code") then
                        exit;
                    Manager.ActivateNextSeries(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
    }
}
