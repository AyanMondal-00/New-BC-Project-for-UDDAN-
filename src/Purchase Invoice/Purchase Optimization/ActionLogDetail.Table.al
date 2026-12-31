table 50707 "AIRIQ SP Action Error"
{
    Caption = 'Sample Purchase Action Error';
    DataClassification = CustomerContent;
    DrillDownPageId = "AIRIQ SP Action Errors";
    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; DataClassification = SystemMetadata; }
        field(2; "Action Log Entry No."; Integer) { TableRelation = "AIRIQ SP Action Log"."Entry No."; DataClassification = SystemMetadata; }
        field(3; "Serial No."; Code[20]) { DataClassification = CustomerContent; }
        field(4; PNR; Text[10]) { DataClassification = CustomerContent; }
        field(5; "Occurred At"; DateTime) { DataClassification = SystemMetadata; }
        field(6; "Error Message"; Text[2048]) { DataClassification = CustomerContent; }
        field(7; "Error Call Stack"; Blob) { SubType = Memo; DataClassification = CustomerContent; }
        field(8; "Error Category"; Option) { OptionMembers = Validation,Processing,System; DataClassification = SystemMetadata; }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } key(ByAction; "Action Log Entry No.", "Occurred At") {} }
}
