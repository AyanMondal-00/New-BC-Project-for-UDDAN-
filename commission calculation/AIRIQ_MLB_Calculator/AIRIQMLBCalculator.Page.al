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
                var
                    Mapper: Codeunit "AIRIQ MLB Posted Mapping";
                begin
                    AddInIsReady := true;
                    CurrPage.MLBCalculator.SetLookupData(Mapper.GetLookupData());
                end;

                trigger PostedDataRequested(FilterJson: Text)
                var
                    Mapper: Codeunit "AIRIQ MLB Posted Mapping";
                    ResponseJson: Text;
                begin
                    ResponseJson := Mapper.Fetch(FilterJson);
                    if AddInIsReady then
                        CurrPage.MLBCalculator.SetPostedData(ResponseJson);
                end;
                trigger StatementSaveRequested(StatementJson: Text)
                var
                    Mapper: Codeunit "AIRIQ MLB Posted Mapping";
                    ResponseJson: Text;
                begin
                    ResponseJson := Mapper.SaveStatements(StatementJson);
                    CurrPage.MLBCalculator.StatementsSaved(ResponseJson);
                end;

                trigger StatementDeleteRequested(SerialNo: Text; StatementId: Text)
                var
                    Mapper: Codeunit "AIRIQ MLB Posted Mapping";
                    RecordId: Guid;
                    Deleted: Boolean;
                begin
                    if (StrLen(SerialNo) > 20) or not Evaluate(RecordId, StatementId) then
                        Error('Invalid MLB statement identity.');
                    Deleted := Mapper.DeleteStatement(CopyStr(SerialNo, 1, 20), RecordId);
                    CurrPage.MLBCalculator.StatementDeleted(StatementId, Deleted);
                end;
            }
        }
    }

    var
        AddInIsReady: Boolean;
}
