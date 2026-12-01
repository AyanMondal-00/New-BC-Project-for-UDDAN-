table 50739 "AIRIQ PNR Saved Summary"
{
    DataClassification = CustomerContent;
    Caption = 'AIRIQ PNR Saved Summary';
    fields
    {
        field(1; Airline; Text[100]) { Caption = 'Airline'; }
        field(2; PNR; Text[10]) { Caption = 'PNR'; }
        field(4; "Total Value"; Decimal) { Caption = 'Total Value'; DecimalPlaces = 2 : 2; }
        field(5; "Amount Paid"; Decimal) { Caption = 'Amount Paid'; DecimalPlaces = 2 : 2; }
        field(6; "Balance Due"; Decimal) { Caption = 'Balance Due'; DecimalPlaces = 2 : 2; }
        field(8; "Record Count"; Integer) { Caption = 'Record Count'; }
        field(7; Remark; Text[50]) { Caption = 'Remark'; }
    }
    keys
    {
        key(PK; Airline, PNR) { Clustered = true; }
    }
}
