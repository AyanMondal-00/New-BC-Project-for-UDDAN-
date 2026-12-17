controladdin "AIRIQ Target Incentive AddIn"
{
    Scripts = 'TargetIncentiveCalculatorAddIn/main.js';
    StartupScript = 'TargetIncentiveCalculatorAddIn/startup.js';
    StyleSheets = 'TargetIncentiveCalculatorAddIn/styles.css';

    RequestedHeight = 1600;
    MinimumHeight = 1100;
    MaximumHeight = 2000;
    HorizontalStretch = true;
    VerticalStretch = false;

    event AddInReady();
    procedure SetLookupData(DataJson: Text);

    // Reserved for the next phase: request BC posted document totals.
    event PostedDataRequested(FilterJson: Text);
    procedure SetPostedData(DataJson: Text);
    event StatementSaveRequested(StatementJson: Text);
    procedure StatementsSaved(ResponseJson: Text);
    event StatementDeleteRequested(SerialNo: Text; StatementId: Text);
    procedure StatementDeleted(StatementId: Text; Deleted: Boolean);
}
