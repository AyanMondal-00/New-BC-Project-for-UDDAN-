codeunit 50690 "AIRIQ Deposit Vendor Mapping"
{
    procedure FetchVendor(VendorNo: Text): Text
    var
        VendorRec: Record Vendor;
        StateRec: Record State;
        Result: JsonObject;
        ResultText: Text;
        StateName: Text;
    begin
        Result.Add('requestNo', VendorNo);
        if (VendorNo = '') or (StrLen(VendorNo) > MaxStrLen(VendorRec."No.")) then begin
            Result.Add('ok', false);
            Result.Add('message', 'Enter a valid Vendor No.');
        end else
            if VendorRec.Get(CopyStr(VendorNo, 1, MaxStrLen(VendorRec."No."))) then begin
                if VendorRec."State Code" <> '' then
                    if StateRec.Get(VendorRec."State Code") then
                        StateName := StateRec.Description;
                Result.Add('ok', true);
                Result.Add('airline', VendorRec.Name);
                Result.Add('airlineState', StateName);
            end else begin
                Result.Add('ok', false);
                Result.Add('message', 'Vendor not found.');
            end;
        Result.WriteTo(ResultText);
        exit(ResultText);
    end;

    // Save the calculated statement snapshot to the existing BC table.
    procedure SaveStatement(StatementJson: Text): Text
    var
        Data: JsonObject;
        Statement: Record "Deposit Incentive";
    begin
        if not Data.ReadFrom(StatementJson) then
            Error('Invalid statement JSON.');
        Statement.Init();
        Statement."Ref" := StatementText(Data, 'ref', MaxStrLen(Statement."Ref"));
        Statement."Airline" := StatementText(Data, 'airline', MaxStrLen(Statement."Airline"));
        Statement."Airline IDs" := StatementText(Data, 'ids', MaxStrLen(Statement."Airline IDs"));
        Statement."Date Range" := StatementText(Data, 'period', MaxStrLen(Statement."Date Range"));
        Statement."Base Amount" := StatementDecimal(Data, 'base');
        Statement."Calculation" := StatementText(Data, 'calcText', MaxStrLen(Statement."Calculation"));
        Statement."Incentive Amount" := StatementDecimal(Data, 'amt');
        Statement."GST Percent" := StatementDecimal(Data, 'gstPct');
        Statement."GST Type" := StatementText(Data, 'gstType', MaxStrLen(Statement."GST Type"));
        Statement."GST" := StatementDecimal(Data, 'gst');
        Statement."Invoice Amount" := StatementDecimal(Data, 'inv');
        Statement."TDS Percent" := StatementDecimal(Data, 'tdsPct');
        Statement."TDS" := StatementDecimal(Data, 'tds');
        Statement."Net Receivable" := StatementDecimal(Data, 'net');
        Statement."Received On" := StatementDate(Data, 'recDate');
        Statement."Received In" := StatementText(Data, 'recIn', MaxStrLen(Statement."Received In"));
        Statement.TestField("Airline");
        if Statement."Invoice Amount" <> Round(Statement."Incentive Amount" + Statement.GST, 0.01) then
            Error('Invoice amount does not match commission plus GST.');
        if Statement."Net Receivable" <> Round(Statement."Invoice Amount" - Statement.TDS, 0.01) then
            Error('Net receivable does not match invoice amount less TDS.');
        Statement.Insert(true);
        exit(Statement."Serial No.");
    end;

    local procedure StatementText(Data: JsonObject; PropertyName: Text; MaxLength: Integer): Text
    var
        Token: JsonToken;
        Value: Text;
    begin
        if not Data.Get(PropertyName, Token) then
            Error('Missing statement field %1.', PropertyName);
        Value := Token.AsValue().AsText();
        if StrLen(Value) > MaxLength then
            Error('Statement field %1 exceeds %2 characters.', PropertyName, MaxLength);
        exit(Value);
    end;

    local procedure StatementDecimal(Data: JsonObject; PropertyName: Text): Decimal
    var
        Token: JsonToken;
    begin
        if not Data.Get(PropertyName, Token) then
            Error('Missing statement amount %1.', PropertyName);
        exit(Token.AsValue().AsDecimal());
    end;

    local procedure StatementDate(Data: JsonObject; PropertyName: Text): Date
    var
        DateText: Text;
        Result: Date;
    begin
        DateText := StatementText(Data, PropertyName, 10);
        if DateText = '' then
            exit(0D);
        if not Evaluate(Result, DateText, 9) then
            Error('Invalid statement date %1.', DateText);
        exit(Result);
    end;
}
