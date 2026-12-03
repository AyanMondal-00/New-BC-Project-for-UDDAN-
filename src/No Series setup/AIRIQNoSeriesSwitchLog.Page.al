page 50745 "AIRIQ No Series Switch Log"
{
    Caption = 'AIRIQ No. Series Switch History';
    PageType = List;
    SourceTable = "AIRIQ No Series Switch Log";
    ApplicationArea = All;
    UsageCategory = History;
    Editable = false;
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(History)
            {
                field("Entry No."; Rec."Entry No.") { ApplicationArea = All; }
                field("Module Code"; Rec."Module Code") { ApplicationArea = All; }
                field("Previous No. Series"; Rec."Previous No. Series") { ApplicationArea = All; }
                field("New No. Series"; Rec."New No. Series") { ApplicationArea = All; }
                field("Switch Reason"; Rec."Switch Reason") { ApplicationArea = All; }
                field("Changed At"; Rec."Changed At") { ApplicationArea = All; }
                field("Changed By"; Rec."Changed By") { ApplicationArea = All; }
            }
        }
    }
}
