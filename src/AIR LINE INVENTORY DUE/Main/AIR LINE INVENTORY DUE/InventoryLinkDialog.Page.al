page 50742 "AIRIQ Inventory Link Dialog"
{
    PageType = StandardDialog;
    Caption = 'Select Sample Purchase';
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(Source)
            {
                field(SourceNo; SourceNo)
                {
                    ApplicationArea = All;
                    Caption = 'Sample Purchase Serial No.';
                    TableRelation = "Sample Purchase"."Serial No.";
                }
            }
        }
    }
    procedure GetSourceNo(): Code[20]
    begin
        exit(SourceNo);
    end;
    var
        SourceNo: Code[20];
}
