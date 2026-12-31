table 50706 "AIRIQ SP Action Log"
{
    Caption = 'Sample Purchase Action Log';
    DataClassification = CustomerContent;
    DrillDownPageId = "AIRIQ SP Action Logs";
    LookupPageId = "AIRIQ SP Action Logs";
    fields
    {
        field(1; "Entry No."; Integer) { Caption = 'Entry No.'; AutoIncrement = true; DataClassification = SystemMetadata; }
        field(2; "Action Type"; Text[80]) { DataClassification = SystemMetadata; }
        field(3; "Triggered By"; Code[50]) { DataClassification = EndUserIdentifiableInformation; }
        field(4; "Company Name"; Text[30]) { DataClassification = SystemMetadata; }
        field(5; "Started At"; DateTime) { DataClassification = SystemMetadata; }
        field(6; "Completed At"; DateTime) { DataClassification = SystemMetadata; }
        field(7; Status; Option) { OptionMembers = Running,Completed,"Completed with Errors",Failed,Interrupted; DataClassification = SystemMetadata; }
        field(8; "Selected Count"; Integer) { DataClassification = SystemMetadata; }
        field(9; "Created Count"; Integer) { DataClassification = SystemMetadata; }
        field(10; "Reused Count"; Integer) { DataClassification = SystemMetadata; }
        field(11; "Skipped Count"; Integer) { DataClassification = SystemMetadata; }
        field(12; "Failed Count"; Integer) { DataClassification = SystemMetadata; }
        field(13; "Last Error"; Text[2048]) { DataClassification = CustomerContent; }
        field(14; "Last Processed Serial No."; Code[20]) { DataClassification = CustomerContent; }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } key(ByDate; "Started At") {} }
}
