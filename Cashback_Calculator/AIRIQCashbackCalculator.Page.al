page 50670 "AIRIQ Cashback Calculator"
{
    Caption = 'Cashback Commission Calculator';
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = Tasks;

    layout
    {
        area(Content)
        {
            usercontrol(CashbackCalculator; "AIRIQ Cashback AddIn")
            {
                ApplicationArea = All;

                trigger AddInReady()
                begin
                    AddInIsReady := true;
                end;

                trigger PostedDataRequested(FilterJson: Text)
                var
                    Mapper: Codeunit "AIRIQ Cashback Posted Mapping";
                    ResponseJson: Text;
                begin
                    // Read-only test: no Cashback record insertion.
                    ResponseJson := Mapper.Fetch(FilterJson);
                    if AddInIsReady then
                        CurrPage.CashbackCalculator.SetPostedData(ResponseJson);
                end;
            }
        }
    }

    var
        AddInIsReady: Boolean;
}
