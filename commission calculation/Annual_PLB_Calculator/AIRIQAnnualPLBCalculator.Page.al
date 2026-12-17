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
                var
                    Mapper: Codeunit "AIRIQ AnnualPLB Posted Mapping";
                begin
                    AddInIsReady := true;
                    CurrPage.AnnualPLBCalculator.SetLookupData(Mapper.GetLookupData());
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
                    ResponseJson: Text;
                begin
                    ResponseJson := Mapper.SaveStatements(StatementJson);
                    CurrPage.AnnualPLBCalculator.StatementsSaved(ResponseJson);
                end;

                trigger StatementDeleteRequested(SerialNo: Text; StatementId: Text)
                var
                    Mapper: Codeunit "AIRIQ AnnualPLB Posted Mapping";
                    RecordId: Guid;
                    Deleted: Boolean;
                begin
                    if (StrLen(SerialNo) > 20) or not Evaluate(RecordId, StatementId) then
                        Error('Invalid Annual PLB statement identity.');
                    Deleted := Mapper.DeleteStatement(CopyStr(SerialNo, 1, 20), RecordId);
                    CurrPage.AnnualPLBCalculator.StatementDeleted(StatementId, Deleted);
                end;
            }
        }
    }

    var
        AddInIsReady: Boolean;
}
