// page 50313 "Airline Inventory Payment Due"
// {
//     PageType = List;
//     ApplicationArea = All;
//     UsageCategory = None;
//     SourceTable = "Airline Inventory Payment Due";
//     Caption = 'Airline Inventory Details';

//     layout
//     {
//         area(content)
//         {
//             repeater(General)
//             {
//                 field("Serial No."; Rec."Serial No.")
//                 {
//                     ApplicationArea = All;
//                     Editable = false;
//                 }

//                 field("Purchase Date"; Rec."Purchase Date")
//                 {
//                     ApplicationArea = All;
//                 }

//                 field("Travel Date"; Rec."Travel Date")
//                 {
//                     ApplicationArea = All;
//                 }

//                 field(Sector; Rec.Sector)
//                 {
//                     ApplicationArea = All;
//                 }

//                 field(PNR; Rec.PNR)
//                 {
//                     ApplicationArea = All;
//                 }

//                 field("PAX Count"; Rec."PAX Count")
//                 {
//                     ApplicationArea = All;
//                 }

//                 field("Per PAX Rate"; Rec."Per PAX Rate")
//                 {
//                     ApplicationArea = All;
//                 }

//                 field("Total Value"; Rec."Total Value")
//                 {
//                     ApplicationArea = All;
//                 }

//                 field("Amount Paid"; Rec."Amount Paid")
//                 {
//                     ApplicationArea = All;
//                 }

//                 field("Balance Due"; Rec."Balance Due")
//                 {
//                     ApplicationArea = All;
//                 }

//                 field(Airline; Rec.Airline)
//                 {
//                     ApplicationArea = All;
//                 }

//                 field("Supplier ID"; Rec."Supplier ID")
//                 {
//                     ApplicationArea = All;
//                 }

//                 field(Remark; Rec.Remark)
//                 {
//                     ApplicationArea = All;
//                 }
//             }
//         }
//     }

//     trigger OnOpenPage()
//     var
//         SyncCodeunit: Codeunit "Sample Purchase Inventory Sync";
//     begin
//         if not SkipSync then
//             SyncCodeunit.SyncAllSamplePurchases();
//     end;
//     procedure SkipInitialSync()
//     begin
//         SkipSync := true;
//     end;

//     var
//         SkipSync: Boolean;
// }
