controladdin "AIRIQ Deposit Calculator AddIn"
{
    Scripts = 'DepositIncentiveAddIn/main.js';
    StartupScript = 'DepositIncentiveAddIn/startup.js';
    StyleSheets = 'DepositIncentiveAddIn/styles.css';
    RequestedHeight = 1500;
    MinimumHeight = 1000;
    MaximumHeight = 2000;
    HorizontalStretch = true;
    VerticalStretch = false;
    event VendorRequested(VendorNo: Text);
    procedure SetVendorData(DataJson: Text);
    event StatementSaveRequested(StatementJson: Text);
    procedure StatementSaved(SerialNo: Text);
}
