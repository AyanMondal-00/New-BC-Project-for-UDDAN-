page 50692 "AIRIQ Deposit Calculator"
{
    Caption = 'Deposit Incentive Calculator';
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = Tasks;
    layout
    {
        area(Content)
        {
            usercontrol(Calculator; "AIRIQ Deposit Calculator AddIn")
            {
                ApplicationArea = All;
                trigger VendorRequested(VendorNo: Text)
                var
                    Mapper: Codeunit "AIRIQ Deposit Vendor Mapping";
                begin
                    CurrPage.Calculator.SetVendorData(Mapper.FetchVendor(VendorNo));
                end;
            }
        }
    }
}
