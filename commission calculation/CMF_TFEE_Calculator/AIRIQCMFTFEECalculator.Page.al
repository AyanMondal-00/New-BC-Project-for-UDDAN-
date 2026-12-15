page 50555 "AIRIQ CMF TFEE Calculator"
{
    Caption = 'CMF / TFEE Commission Calculator';
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = Tasks;

    layout
    {
        area(Content)
        {
            usercontrol(CMFTFEECalculator; "AIRIQ CMF TFEE AddIn")
            {
                ApplicationArea = All;

                trigger AddInReady()
                begin
                    AddInIsReady := true;
                end;

                trigger PostedDataRequested(FilterJson: Text)
                var
                    Mapper: Codeunit "AIRIQ CMFTFEE Posted Mapping";
                    ResponseJson: Text;
                begin
                    ResponseJson := Mapper.Fetch(FilterJson);
                    if AddInIsReady then
                        CurrPage.CMFTFEECalculator.SetPostedData(ResponseJson);
                end;
                trigger StatementSaveRequested(StatementJson: Text)
                var
                    Mapper: Codeunit "AIRIQ CMFTFEE Posted Mapping";
                    SerialNo: Text;
                begin
                    SerialNo := Mapper.SaveStatement(StatementJson);
                    CurrPage.CMFTFEECalculator.StatementSaved(SerialNo);
                end;

            }
        }
    }

    var
        AddInIsReady: Boolean;
}
