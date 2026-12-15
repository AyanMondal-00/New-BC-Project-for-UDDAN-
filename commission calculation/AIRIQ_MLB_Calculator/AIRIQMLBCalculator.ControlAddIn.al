controladdin "AIRIQ MLB Calculator AddIn"
{
    Scripts = 'MLBCalculatorAddIn/main.js';
    StartupScript = 'MLBCalculatorAddIn/startup.js';
    StyleSheets = 'MLBCalculatorAddIn/styles.css';

    RequestedHeight = 1600;
    MinimumHeight = 1100;
    MaximumHeight = 2000;
    HorizontalStretch = true;
    VerticalStretch = false;

    event AddInReady();

    // Reserved for the next phase: request BC posted document totals.
    event PostedDataRequested(FilterJson: Text);
    procedure SetPostedData(DataJson: Text);
    event StatementSaveRequested(StatementJson: Text);
    procedure StatementSaved(SerialNo: Text);
}
