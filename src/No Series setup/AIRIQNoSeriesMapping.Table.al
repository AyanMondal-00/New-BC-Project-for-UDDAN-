table 50742 "AIRIQ No Series Mapping"
{
    Caption = 'AIRIQ No. Series Mapping';
    DataClassification = CustomerContent;
    LookupPageId = "AIRIQ No Series Setup";

    fields
    {
        field(1; "Module Code"; Code[50])
        {
            Caption = 'Module Code';
            NotBlank = true;
            DataClassification = CustomerContent;
        }
        field(2; Description; Text[100])
        {
            Caption = 'Description';
            DataClassification = CustomerContent;
        }
        field(3; "Active No. Series"; Code[20])
        {
            Caption = 'Active No. Series';
            TableRelation = "No. Series".Code;
            NotBlank = true;
            DataClassification = CustomerContent;
            trigger OnValidate()
            var
                Series: Record "No. Series";
            begin
                if "Active No. Series" <> '' then begin
                    Series.Get("Active No. Series");
                    Series.TestField("Default Nos.", true);
                end;
            end;
        }
        field(4; "Next No. Series"; Code[20])
        {
            Caption = 'Next No. Series';
            TableRelation = "No. Series".Code;
            DataClassification = CustomerContent;
            trigger OnValidate()
            var
                Series: Record "No. Series";
            begin
                if "Next No. Series" <> '' then begin
                    Series.Get("Next No. Series");
                    Series.TestField("Default Nos.", true);
                    if "Next No. Series" = "Active No. Series" then
                        Error('Next series must be different from active series.');
                end;
            end;
        }
        field(5; "Numeric Only"; Boolean)
        {
            Caption = 'Numeric Only';
            DataClassification = CustomerContent;
        }
        field(6; "Auto Rollover"; Boolean)
        {
            Caption = 'Auto Rollover';
            DataClassification = CustomerContent;
            InitValue = false;
            ToolTip = 'Switch to the configured next series only when the current series is verifiably exhausted.';
        }
    }
    keys { key(PK; "Module Code") { Clustered = true; } }
}
