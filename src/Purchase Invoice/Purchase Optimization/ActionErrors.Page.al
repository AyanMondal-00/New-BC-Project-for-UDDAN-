page 50352 "AIRIQ SP Action Errors"
{
    PageType = List;
    SourceTable = "AIRIQ SP Action Error";
    Caption = 'Sample Purchase Action Errors';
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
            repeater(Errors)
            {
                field("Action Log Entry No."; Rec."Action Log Entry No.") { ApplicationArea = All; }
                field("Occurred At"; Rec."Occurred At") { ApplicationArea = All; }
                field("Serial No."; Rec."Serial No.") { ApplicationArea = All; }
                field(PNR; Rec.PNR) { ApplicationArea = All; }
                field("Error Category"; Rec."Error Category") { ApplicationArea = All; }
                field("Error Message"; Rec."Error Message") { ApplicationArea = All; }
            }
        }
    }
}
