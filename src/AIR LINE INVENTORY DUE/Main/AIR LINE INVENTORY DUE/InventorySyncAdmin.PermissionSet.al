permissionset 50737 "AIRIQ INV SYNC ADMIN"
{
    Assignable = true;
    Caption = 'AIRIQ Inventory Sync Admin';
    Permissions =
        page "AIRIQ Inventory Sync Admin" = X,
        page "AIRIQ Inventory Legacy Mapping" = X,
        page "AIRIQ Inventory Link Dialog" = X,
        codeunit "AIRIQ Inventory Sync Batch" = X,
        codeunit "AIRIQ Inventory Summary Mgt" = X,
        codeunit "Sample Purchase Inventory Sync" = X,
        table "AIRIQ Inventory Sync State" = X,
        tabledata "AIRIQ Inventory Sync State" = RIMD,
        table "AIRIQ Inventory Contribution" = X,
        tabledata "AIRIQ Inventory Contribution" = rimd,
        table "AIRIQ Airline Saved Summary" = X,
        tabledata "AIRIQ Airline Saved Summary" = Rimd,
        table "AIRIQ PNR Saved Summary" = X,
        tabledata "AIRIQ PNR Saved Summary" = Rimd,
        table "Airline Inventory Payment Due" = X,
        tabledata "Airline Inventory Payment Due" = RIMD,
        table "Sample Purchase" = X,
        tabledata "Sample Purchase" = R;
}
