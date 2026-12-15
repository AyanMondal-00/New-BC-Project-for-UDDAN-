page 50680 "AIRIQ Target Incentive Calc"
{
    Caption = 'Target Incentive Commission Calculator';
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = Tasks;

    layout
    {
        area(Content)
        {
            usercontrol(TargetCalculator; "AIRIQ Target Incentive AddIn")
            {
                ApplicationArea = All;

                trigger AddInReady()
                begin
                    AddInIsReady := true;
                end;

                trigger PostedDataRequested(FilterJson: Text)
                var
                    Mapper: Codeunit "AIRIQ Target Incentive Mapping";
                    ResponseJson: Text;
                begin
                    ResponseJson := Mapper.Fetch(FilterJson);
                    if AddInIsReady then
                        CurrPage.TargetCalculator.SetPostedData(ResponseJson);
                end;
                trigger StatementSaveRequested(StatementJson: Text)
                var
                    Mapper: Codeunit "AIRIQ Target Incentive Mapping";
                    SerialNo: Text;
                begin
                    SerialNo := Mapper.SaveStatement(StatementJson);
                    CurrPage.TargetCalculator.StatementSaved(SerialNo);
                end;

            }
        }
    }

    var
        AddInIsReady: Boolean;
}
