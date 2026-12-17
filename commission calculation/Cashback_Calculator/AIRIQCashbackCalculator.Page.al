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
                var
                    Mapper: Codeunit "AIRIQ Cashback Posted Mapping";
                begin
                    AddInIsReady := true;
                    CurrPage.CashbackCalculator.SetLookupData(Mapper.GetLookupData());
                end;

                trigger PostedDataRequested(FilterJson: Text)
                var
                    Mapper: Codeunit "AIRIQ Cashback Posted Mapping";
                    ResponseJson: Text;
                begin
                    ResponseJson := Mapper.Fetch(FilterJson);
                    if AddInIsReady then
                        CurrPage.CashbackCalculator.SetPostedData(ResponseJson);
                end;
                trigger StatementSaveRequested(StatementJson: Text)
                var
                    Mapper: Codeunit "AIRIQ Cashback Posted Mapping";
                    ResponseJson: Text;
                begin
                    ResponseJson := Mapper.SaveStatements(StatementJson);
                    CurrPage.CashbackCalculator.StatementsSaved(ResponseJson);
                end;

                trigger StatementDeleteRequested(SerialNo: Text; StatementId: Text)
                var
                    Mapper: Codeunit "AIRIQ Cashback Posted Mapping";
                    RecordId: Guid;
                    Deleted: Boolean;
                begin
                    if (StrLen(SerialNo) > 20) or not Evaluate(RecordId, StatementId) then
                        Error('Invalid Cashback statement identity.');
                    Deleted := Mapper.DeleteStatement(CopyStr(SerialNo, 1, 20), RecordId);
                    CurrPage.CashbackCalculator.StatementDeleted(StatementId, Deleted);
                end;
            }
        }
    }

    var
        AddInIsReady: Boolean;
}
