table 50708 "AIRIQ SP Audit Setup"
{
    Caption = 'Sample Purchase Audit Setup';
    DataClassification = CustomerContent;
    fields
    {
        field(1; "Primary Key"; Code[10]) { DataClassification = SystemMetadata; }
        field(2; "Retention Days"; Integer) { InitValue = 7; MinValue = 1; DataClassification = SystemMetadata; }
        field(3; "Cleanup Enabled"; Boolean) { InitValue = true; DataClassification = SystemMetadata; }
    }
    keys { key(PK; "Primary Key") { Clustered = true; } }
}
