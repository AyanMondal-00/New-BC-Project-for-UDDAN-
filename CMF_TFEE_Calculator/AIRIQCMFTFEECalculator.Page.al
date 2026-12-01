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
                    // Read-only test: no CMF / TFEE record insertion.
                    ResponseJson := Mapper.Fetch(FilterJson);
                    if AddInIsReady then
                        CurrPage.CMFTFEECalculator.SetPostedData(ResponseJson);
                end;
            }
        }
    }

    var
        AddInIsReady: Boolean;
}
