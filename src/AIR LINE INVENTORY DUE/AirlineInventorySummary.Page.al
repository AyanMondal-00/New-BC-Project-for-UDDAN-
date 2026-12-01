// page 50737 "AIRIQ Airline Inv Summary"
// {
//     PageType = List;
//     SourceTable = "AIRIQ Inventory Summary Buffer";
//     SourceTableTemporary = true;
//     ApplicationArea = All;
//     UsageCategory = Lists;
//     Caption = 'AIRLINE INVENTORY AND PAYMENT DUE FORMAT';
//     Editable = false;
//     InsertAllowed = false;
//     ModifyAllowed = false;
//     DeleteAllowed = false;

//     layout
//     {
//         area(Content)
//         {
//             group(SummaryTotals)
//             {
//                 Caption = 'Grand Total';
//                 field(TotalAirlines; TotalAirlines) { ApplicationArea = All; Caption = 'Total Airlines'; }
//                 field(TotalPNRs; TotalPNRs) { ApplicationArea = All; Caption = 'Total PNR'; }
//                 field(GrandValue; GrandValue) { ApplicationArea = All; Caption = 'Total Value'; DecimalPlaces = 2 : 2; }
//                 field(GrandPaid; GrandPaid) { ApplicationArea = All; Caption = 'Amount Paid'; DecimalPlaces = 2 : 2; }
//                 field(GrandDue; GrandDue) { ApplicationArea = All; Caption = 'Balance Due'; DecimalPlaces = 2 : 2; }
//             }
//             repeater(General)
//             {
//                 field(Airline; AirlineDisplay)
//                 {
//                     ApplicationArea = All;
//                     Caption = 'Airline';
//                     DrillDown = true;
//                     trigger OnDrillDown()
//                     begin
//                         OpenPNRSummary();
//                     end;
//                 }
//                 field("PNR Count"; Rec."PNR Count")
//                 {
//                     ApplicationArea = All;
//                     DrillDown = true;
//                     trigger OnDrillDown()
//                     begin
//                         OpenPNRSummary();
//                     end;
//                 }
//                 field("Total Value"; Rec."Total Value") { ApplicationArea = All; }
//                 field("Amount Paid"; Rec."Amount Paid") { ApplicationArea = All; }
//                 field("Balance Due"; Rec."Balance Due") { ApplicationArea = All; }
//             }
//         }
//     }

//     actions
//     {
//         area(Processing)
//         {
//             action(ViewAllRecords)
//             {
//                 ApplicationArea = All;
//                 Caption = 'View All Records';
//                 Image = List;
//                 trigger OnAction()
//                 var
//                     DetailPage: Page "Airline Inventory Payment Due";
//                 begin
//                     DetailPage.SkipInitialSync();
//                     DetailPage.RunModal();
//                     ReloadSummary(false);
//                     CurrPage.Update(false);
//                 end;
//             }
//             action(RefreshSummary)
//             {
//                 ApplicationArea = All;
//                 Caption = 'Refresh Summary';
//                 Image = Refresh;
//                 trigger OnAction()
//                 begin
//                     ReloadSummary(true);
//                     CurrPage.Update(false);
//                 end;
//             }
//         }
//         area(Promoted)
//         {
//             actionref(ViewAllRecordsPromoted; ViewAllRecords) { }
//             actionref(RefreshSummaryPromoted; RefreshSummary) { }
//         }
//     }

//     trigger OnOpenPage()
//     begin
//         ReloadSummary(true);
//     end;

//     trigger OnAfterGetRecord()
//     begin
//         AirlineDisplay := Rec.Airline;
//         if AirlineDisplay = '' then
//             AirlineDisplay := '(Blank Airline)';
//     end;

//     local procedure OpenPNRSummary()
//     var
//         PNRPage: Page "AIRIQ Airline PNR Summary";
//     begin
//         if Rec.IsEmpty() then
//             exit;
//         PNRPage.SetAirline(Rec.Airline);
//         PNRPage.RunModal();
//         ReloadSummary(false);
//         CurrPage.Update(false);
//     end;

//     local procedure ReloadSummary(RunSync: Boolean)
//     var
//         SyncCodeunit: Codeunit "Sample Purchase Inventory Sync";
//         SummaryMgt: Codeunit "AIRIQ Inventory Summary Mgt";
//         TotalsBuffer: Record "AIRIQ Inventory Summary Buffer" temporary;
//     begin
//         if RunSync then
//             SyncCodeunit.SyncAllSamplePurchases();
//         SummaryMgt.BuildAirlineSummary(Rec);
//         Clear(TotalAirlines);
//         Clear(TotalPNRs);
//         Clear(GrandValue);
//         Clear(GrandPaid);
//         Clear(GrandDue);
//         TotalsBuffer.Copy(Rec, true);
//         TotalsBuffer.Reset();
//         if TotalsBuffer.FindSet() then
//             repeat
//                 if TotalsBuffer.Airline <> '' then
//                     TotalAirlines += 1;
//                 TotalPNRs += TotalsBuffer."PNR Count";
//                 GrandValue += TotalsBuffer."Total Value";
//                 GrandPaid += TotalsBuffer."Amount Paid";
//                 GrandDue += TotalsBuffer."Balance Due";
//             until TotalsBuffer.Next() = 0;
//     end;

//     var
//         AirlineDisplay: Text[100];
//         TotalAirlines: Integer;
//         TotalPNRs: Integer;
//         GrandValue: Decimal;
//         GrandPaid: Decimal;
//         GrandDue: Decimal;
// }
