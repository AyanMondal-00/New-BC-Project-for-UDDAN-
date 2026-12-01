table 50738 "AIRIQ Airline Saved Summary"
{
    DataClassification = CustomerContent;
    Caption = 'AIRIQ Airline Saved Summary';
    fields
    {
        field(1; Airline; Text[100]) { Caption = 'Airline'; }
        field(3; "PNR Count"; Integer) { Caption = 'PNR Count'; }
        field(4; "Total Value"; Decimal) { Caption = 'Total Value'; DecimalPlaces = 2 : 2; }
        field(5; "Amount Paid"; Decimal) { Caption = 'Amount Paid'; DecimalPlaces = 2 : 2; }
        field(6; "Balance Due"; Decimal) { Caption = 'Balance Due'; DecimalPlaces = 2 : 2; }
        field(8; "Record Count"; Integer) { Caption = 'Record Count'; }
    }
    keys
    {
        key(PK; Airline) { Clustered = true; }
    }
}
