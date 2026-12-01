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
                    // Read-only test: no Annual PLB record insertion.
                    ResponseJson := Mapper.Fetch(FilterJson);
                    if AddInIsReady then
                        CurrPage.AnnualPLBCalculator.SetPostedData(ResponseJson);
                end;
            }
        }
    }

    var
        AddInIsReady: Boolean;
}
