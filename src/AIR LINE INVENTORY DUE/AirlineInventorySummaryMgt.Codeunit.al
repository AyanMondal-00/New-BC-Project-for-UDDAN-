// codeunit 50737 "AIRIQ Inventory Summary Mgt"
// {
//     procedure BuildAirlineSummary(var Buffer: Record "AIRIQ Inventory Summary Buffer" temporary)
//     var
//         Totals: Query "AIRIQ Inventory PNR Totals";
//     begin
//         Buffer.Reset();
//         Buffer.DeleteAll();
//         Totals.Open();
//         while Totals.Read() do begin
//             if not Buffer.Get(Totals.Airline, '') then begin
//                 Buffer.Init();
//                 Buffer.Airline := Totals.Airline;
//                 Buffer.PNR := '';
//                 Buffer.Insert();
//             end;
//             // A blank PNR contributes amounts but is not a distinct booking reference.
//             if Totals.PNR <> '' then
//                 Buffer."PNR Count" += 1;
//             Buffer."Total Value" += Totals.TotalValue;
//             Buffer."Amount Paid" += Totals.AmountPaid;
//             Buffer."Balance Due" += Totals.BalanceDue;
//             Buffer.Modify();
//         end;
//         Totals.Close();
//     end;

//     procedure BuildPNRSummary(var Buffer: Record "AIRIQ Inventory Summary Buffer" temporary; SelectedAirline: Text[100])
//     var
//         Totals: Query "AIRIQ Inventory PNR Totals";
//     begin
//         Buffer.Reset();
//         Buffer.DeleteAll();
//         Totals.SetRange(Airline, SelectedAirline);
//         Totals.Open();
//         while Totals.Read() do begin
//             Buffer.Init();
//             Buffer.Airline := Totals.Airline;
//             Buffer.PNR := Totals.PNR;
//             Buffer."PNR Count" := 0;
//             if Totals.PNR <> '' then
//                 Buffer."PNR Count" := 1;
//             Buffer."Total Value" := Totals.TotalValue;
//             Buffer."Amount Paid" := Totals.AmountPaid;
//             Buffer."Balance Due" := Totals.BalanceDue;
//             Buffer.Remark := GetRemark(Buffer."Balance Due");
//             Buffer.Insert();
//         end;
//         Totals.Close();
//     end;

//     local procedure GetRemark(BalanceDue: Decimal): Text[50]
//     begin
//         if BalanceDue = 0 then
//             exit('NO DUE');
//         if BalanceDue > 0 then
//             exit('PAYMENT PENDING');
//         exit('EXCESS PAYMENT');
//     end;

//     procedure GetRemarkStyle(BalanceDue: Decimal): Text
//     begin
//         if BalanceDue = 0 then
//             exit('Favorable');
//         if BalanceDue > 0 then
//             exit('Unfavorable');
//         exit('Ambiguous');
//     end;
// }
