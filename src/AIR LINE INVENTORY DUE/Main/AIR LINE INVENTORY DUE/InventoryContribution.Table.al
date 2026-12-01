table 50740 "AIRIQ Inventory Contribution"
{
    DataClassification = CustomerContent;
    Caption = 'Inventory Summary Contribution';
    fields
    {
        field(1; "Inventory ID"; Guid) { DataClassification = SystemMetadata; }
        field(2; Airline; Text[100]) { }
        field(3; PNR; Text[10]) { }
        field(4; "Total Value"; Decimal) { }
        field(5; "Amount Paid"; Decimal) { }
        field(6; "Balance Due"; Decimal) { }
    }
    keys { key(PK; "Inventory ID") { Clustered = true; } }
}
