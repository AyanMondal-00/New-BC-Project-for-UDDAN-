page 50660 "AIRIQ Annual PLB Calculator"
{
    Caption = 'Annual PLB Commission Calculator';
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = Tasks;

    layout
    {
        area(Content)
        {
            usercontrol(AnnualPLBCalculator; "AIRIQ Annual PLB AddIn")
            {
                ApplicationArea = All;

                trigger AddInReady()
                begin
                    AddInIsReady := true;
                end;

                trigger PostedDataRequested(FilterJson: Text)
                var
                    Mapper: Codeunit "AIRIQ AnnualPLB Posted Mapping";
                    ResponseJson: Text;
                begin
                    ResponseJson := Mapper.Fetch(FilterJson);
                    if AddInIsReady then
                        CurrPage.AnnualPLBCalculator.SetPostedData(ResponseJson);
                end;
                trigger StatementSaveRequested(StatementJson: Text)
                var
                    Mapper: Codeunit "AIRIQ AnnualPLB Posted Mapping";
                    SerialNo: Text;
                begin
                    SerialNo := Mapper.SaveStatement(StatementJson);
                    CurrPage.AnnualPLBCalculator.StatementSaved(SerialNo);
                end;

            }
        }
    }

    var
        AddInIsReady: Boolean;
}
