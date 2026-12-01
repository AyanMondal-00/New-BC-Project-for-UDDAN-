// page 50738 "AIRIQ Airline PNR Summary"
// {
//     PageType = List;
//     SourceTable = "AIRIQ Inventory Summary Buffer";
//     SourceTableTemporary = true;
//     ApplicationArea = All;
//     UsageCategory = None;
//     Caption = 'Airline - PNR Wise Breakdown';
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
//                 Caption = 'Selected Airline';
//                 field(AirlineName; AirlineName) { ApplicationArea = All; Caption = 'Airline'; }
//                 field(TotalPNRs; TotalPNRs) { ApplicationArea = All; Caption = 'Total PNR'; }
//                 field(GrandValue; GrandValue) { ApplicationArea = All; Caption = 'Total Value'; DecimalPlaces = 2 : 2; }
//                 field(GrandPaid; GrandPaid) { ApplicationArea = All; Caption = 'Amount Paid'; DecimalPlaces = 2 : 2; }
//                 field(GrandDue; GrandDue) { ApplicationArea = All; Caption = 'Balance Due'; DecimalPlaces = 2 : 2; }
//             }
//             repeater(General)
//             {
//                 field(PNR; PNRDisplay)
//                 {
//                     ApplicationArea = All;
//                     Caption = 'PNR';
//                     DrillDown = true;
//                     trigger OnDrillDown()
//                     begin
//                         OpenDetails();
//                     end;
//                 }
//                 field("Total Value"; Rec."Total Value") { ApplicationArea = All; }
//                 field("Amount Paid"; Rec."Amount Paid") { ApplicationArea = All; }
//                 field("Balance Due"; Rec."Balance Due") { ApplicationArea = All; }
//                 field(Remark; Rec.Remark)
//                 {
//                     ApplicationArea = All;
//                     StyleExpr = RemarkStyle;
//                 }
//             }
//         }
//     }

//     actions
//     {
//         area(Processing)
//         {
//             action(RefreshSummary)
//             {
//                 ApplicationArea = All;
//                 Caption = 'Refresh Summary';
//                 Image = Refresh;
//                 trigger OnAction()
//                 begin
//                     ReloadSummary();
//                     CurrPage.Update(false);
//                 end;
//             }
//             action(ViewAirlineRecords)
//             {
//                 ApplicationArea = All;
//                 Caption = 'View Airline Records';
//                 Image = List;
//                 trigger OnAction()
//                 var
//                     Inventory: Record "Airline Inventory Payment Due";
//                 begin
//                     Inventory.SetRange(Airline, SelectedAirline);
//                     RunDetails(Inventory);
//                 end;
//             }
//         }
//         area(Promoted)
//         {
//             actionref(RefreshSummaryPromoted; RefreshSummary) { }
//             actionref(ViewAirlineRecordsPromoted; ViewAirlineRecords) { }
//         }
//     }

//     procedure SetAirline(NewAirline: Text[100])
//     begin
//         SelectedAirline := NewAirline;
//         AirlineSelected := true;
//     end;

//     trigger OnOpenPage()
//     begin
//         if not AirlineSelected then
//             Error('Open this page from the Airline Inventory Summary.');
//         AirlineName := SelectedAirline;
//         if AirlineName = '' then
//             AirlineName := '(Blank Airline)';
//         ReloadSummary();
//     end;

//     trigger OnAfterGetRecord()
//     var
//         SummaryMgt: Codeunit "AIRIQ Inventory Summary Mgt";
//     begin
//         PNRDisplay := Rec.PNR;
//         if PNRDisplay = '' then
//             PNRDisplay := '(Blank PNR)';
//         RemarkStyle := SummaryMgt.GetRemarkStyle(Rec."Balance Due");
//     end;

//     local procedure OpenDetails()
//     var
//         Inventory: Record "Airline Inventory Payment Due";
//     begin
//         if Rec.IsEmpty() then
//             exit;
//         Inventory.SetRange(Airline, SelectedAirline);
//         Inventory.SetRange(PNR, Rec.PNR);
//         RunDetails(Inventory);
//     end;

//     local procedure RunDetails(var Inventory: Record "Airline Inventory Payment Due")
//     var
//         DetailPage: Page "Airline Inventory Payment Due";
//     begin
//         DetailPage.SetTableView(Inventory);
//         DetailPage.SkipInitialSync();
//         DetailPage.RunModal();
//         ReloadSummary();
//         CurrPage.Update(false);
//     end;

//     local procedure ReloadSummary()
//     var
//         SummaryMgt: Codeunit "AIRIQ Inventory Summary Mgt";
//         TotalsBuffer: Record "AIRIQ Inventory Summary Buffer" temporary;
//     begin
//         SummaryMgt.BuildPNRSummary(Rec, SelectedAirline);
//         Clear(TotalPNRs);
//         Clear(GrandValue);
//         Clear(GrandPaid);
//         Clear(GrandDue);
//         TotalsBuffer.Copy(Rec, true);
//         TotalsBuffer.Reset();
//         if TotalsBuffer.FindSet() then
//             repeat
//                 TotalPNRs += TotalsBuffer."PNR Count";
//                 GrandValue += TotalsBuffer."Total Value";
//                 GrandPaid += TotalsBuffer."Amount Paid";
//                 GrandDue += TotalsBuffer."Balance Due";
//             until TotalsBuffer.Next() = 0;
//     end;

//     var
//         SelectedAirline: Text[100];
//         AirlineSelected: Boolean;
//         AirlineName: Text[100];
//         PNRDisplay: Text[30];
//         RemarkStyle: Text;
//         TotalPNRs: Integer;
//         GrandValue: Decimal;
//         GrandPaid: Decimal;
//         GrandDue: Decimal;
// }
