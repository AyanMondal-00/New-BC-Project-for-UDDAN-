page 50353 "AIRIQ SP Audit Setup"
{
    PageType = Card;
    SourceTable = "AIRIQ SP Audit Setup";
    Caption = 'Sample Purchase Audit Setup';
    ApplicationArea = All;
    UsageCategory = Administration;
    InsertAllowed = false;
    DeleteAllowed = false;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("Retention Days"; Rec."Retention Days") { ApplicationArea = All; }
                field("Cleanup Enabled"; Rec."Cleanup Enabled") { ApplicationArea = All; }
            }
        }
    }
    trigger OnOpenPage()
    begin
        if not Rec.Get('') then begin
            Rec.Init();
            Rec."Primary Key" := '';
            Rec."Retention Days" := 7;
            Rec."Cleanup Enabled" := true;
            Rec.Insert(true);
        end;
    end;
}
