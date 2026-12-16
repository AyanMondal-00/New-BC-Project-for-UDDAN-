page 50740 "AIRIQ PLB Calculator"
{
    Caption = 'PLB Commission Calculator';
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = Tasks;

    layout
    {
        area(Content)
        {
            usercontrol(PLBCalculator; "AIRIQ PLB Calculator AddIn")
            {
                ApplicationArea = All;

                trigger AddInReady()
                var
                    Mapper: Codeunit "AIRIQ PLB Posted Mapping";
                begin
                    AddInIsReady := true;
                    CurrPage.PLBCalculator.SetLookupData(Mapper.GetLookupData());
                end;

                trigger PostedDataRequested(FilterJson: Text)
                var
                    Mapper: Codeunit "AIRIQ PLB Posted Mapping";
                    ResponseJson: Text;
                begin
                    ResponseJson := Mapper.Fetch(FilterJson);
                    if AddInIsReady then
                        CurrPage.PLBCalculator.SetPostedData(ResponseJson);
                end;
                trigger StatementSaveRequested(StatementJson: Text)
                var
                    Mapper: Codeunit "AIRIQ PLB Posted Mapping";
                    ResponseJson: Text;
                begin
                    ResponseJson := Mapper.SaveStatements(StatementJson);
                    CurrPage.PLBCalculator.StatementsSaved(ResponseJson);
                end;

                trigger StatementDeleteRequested(SerialNo: Text; StatementId: Text)
                var
                    Mapper: Codeunit "AIRIQ PLB Posted Mapping";
                    RecordId: Guid;
                    Deleted: Boolean;
                begin
                    if (StrLen(SerialNo) > 20) or not Evaluate(RecordId, StatementId) then
                        Error('Invalid PLB statement identity.');
                    Deleted := Mapper.DeleteStatement(CopyStr(SerialNo, 1, 20), RecordId);
                    CurrPage.PLBCalculator.StatementDeleted(StatementId, Deleted);
                end;
            }
        }
    }

    var
        AddInIsReady: Boolean;
}
