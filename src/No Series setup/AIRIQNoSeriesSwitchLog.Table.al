table 50744 "AIRIQ No Series Switch Log"
{
    Caption = 'AIRIQ No. Series Switch Log';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; Editable = false; }
        field(2; "Module Code"; Code[50]) { DataClassification = CustomerContent; Editable = false; }
        field(3; "Previous No. Series"; Code[20]) { DataClassification = CustomerContent; Editable = false; }
        field(4; "New No. Series"; Code[20]) { DataClassification = CustomerContent; Editable = false; }
        field(5; "Switch Reason"; Code[30]) { DataClassification = CustomerContent; Editable = false; }
        field(6; "Changed At"; DateTime) { DataClassification = CustomerContent; Editable = false; }
        field(7; "Changed By"; Code[50]) { DataClassification = CustomerContent; Editable = false; }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }
}
