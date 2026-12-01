page 50640 "AIRIQ MLB Calculator"
{
    Caption = 'MLB Commission Calculator';
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = Tasks;

    layout
    {
        area(Content)
        {
            usercontrol(MLBCalculator; "AIRIQ MLB Calculator AddIn")
            {
                ApplicationArea = All;

                trigger AddInReady()
                begin
                    AddInIsReady := true;
                end;

                trigger PostedDataRequested(FilterJson: Text)
                var
                    Mapper: Codeunit "AIRIQ MLB Posted Mapping";
                    ResponseJson: Text;
                begin
                    // Read-only test: no MLB record insertion.
                    ResponseJson := Mapper.Fetch(FilterJson);
                    if AddInIsReady then
                        CurrPage.MLBCalculator.SetPostedData(ResponseJson);
                end;
            }
        }
    }

    var
        AddInIsReady: Boolean;
}
