// query 50737 "AIRIQ Inventory PNR Totals"
// {
//     QueryType = Normal;
//     Caption = 'Airline Inventory PNR Totals';
//     elements
//     {
//         dataitem(Inventory; "Airline Inventory Payment Due")
//         {
//             column(Airline; Airline) { }
//             column(PNR; PNR) { }
//             column(TotalValue; "Total Value") { Method = Sum; }
//             column(AmountPaid; "Amount Paid") { Method = Sum; }
//             column(BalanceDue; "Balance Due") { Method = Sum; }
//         }
//     }
// }
