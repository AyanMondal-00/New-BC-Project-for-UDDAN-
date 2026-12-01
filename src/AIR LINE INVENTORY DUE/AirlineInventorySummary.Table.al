// table 50737 "AIRIQ Inventory Summary Buffer"
// {
//     TableType = Temporary;
//     DataClassification = CustomerContent;
//     Caption = 'Airline Inventory Summary Buffer';

//     fields
//     {
//         field(1; Airline; Text[100]) { Caption = 'Airline'; }
//         field(2; PNR; Text[10]) { Caption = 'PNR'; }
//         field(3; "PNR Count"; Integer) { Caption = 'PNR Count'; }
//         field(4; "Total Value"; Decimal) { Caption = 'Total Value'; DecimalPlaces = 2 : 2; }
//         field(5; "Amount Paid"; Decimal) { Caption = 'Amount Paid'; DecimalPlaces = 2 : 2; }
//         field(6; "Balance Due"; Decimal) { Caption = 'Balance Due'; DecimalPlaces = 2 : 2; }
//         field(7; Remark; Text[50]) { Caption = 'Remark'; }
//     }
//     keys
//     {
//         key(PK; Airline, PNR) { Clustered = true; }
//     }
// }
