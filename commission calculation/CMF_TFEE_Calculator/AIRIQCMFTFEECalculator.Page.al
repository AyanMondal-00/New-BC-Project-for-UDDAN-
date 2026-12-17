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
                var
                    Mapper: Codeunit "AIRIQ CMFTFEE Posted Mapping";
                begin
                    AddInIsReady := true;
                    CurrPage.CMFTFEECalculator.SetLookupData(Mapper.GetLookupData());
                end;

                trigger PostedDataRequested(FilterJson: Text)
                var
                    Mapper: Codeunit "AIRIQ CMFTFEE Posted Mapping";
                    ResponseJson: Text;
                begin
                    ResponseJson := Mapper.Fetch(FilterJson);
                    if AddInIsReady then
                        CurrPage.CMFTFEECalculator.SetPostedData(ResponseJson);
                end;
                trigger StatementSaveRequested(StatementJson: Text)
                var
                    Mapper: Codeunit "AIRIQ CMFTFEE Posted Mapping";
                    ResponseJson: Text;
                begin
                    ResponseJson := Mapper.SaveStatements(StatementJson);
                    CurrPage.CMFTFEECalculator.StatementsSaved(ResponseJson);
                end;

                trigger StatementDeleteRequested(SerialNo: Text; StatementId: Text)
                var
                    Mapper: Codeunit "AIRIQ CMFTFEE Posted Mapping";
                    RecordId: Guid;
                    Deleted: Boolean;
                begin
                    if (StrLen(SerialNo) > 20) or not Evaluate(RecordId, StatementId) then
                        Error('Invalid CMF / TFEE statement identity.');
                    Deleted := Mapper.DeleteStatement(CopyStr(SerialNo, 1, 20), RecordId);
                    CurrPage.CMFTFEECalculator.StatementDeleted(StatementId, Deleted);
                end;
            }
        }
    }

    var
        AddInIsReady: Boolean;
}
