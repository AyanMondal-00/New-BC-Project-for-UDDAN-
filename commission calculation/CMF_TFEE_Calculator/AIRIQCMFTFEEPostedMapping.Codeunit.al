codeunit 50556 "AIRIQ CMFTFEE Posted Mapping"
{
    procedure Fetch(FilterJson: Text): Text
    var
        Request: JsonObject;
        Response: JsonObject;
        VendorRec: Record Vendor;
        PurchInvLine: Record "Purch. Inv. Line";
        PurchInvHdr: Record "Purch. Inv. Header";
        PurchCrLine: Record "Purch. Cr. Memo Line";
        PurchCrHdr: Record "Purch. Cr. Memo Hdr.";
        VendorNo: Code[20];
        Basis: Text;
        TransType: Text;
        FromBooking: Date;
        ToBooking: Date;
        FromFlown: Date;
        ToFlown: Date;
        PurchaseBase: Decimal;
        PurchaseOthers: Decimal;
        ReturnBase: Decimal;
        ReturnOthers: Decimal;
        PurchaseCount: Integer;
        ReturnCount: Integer;
        Qty: Decimal;
        StateRec: Record State;
        AirlineStateName: Text[100];
    begin
        if not Request.ReadFrom(FilterJson) then
            Error('Invalid CMF / TFEE filter JSON.');

        // CMF / TFEE is vendor/date driven; PNR is deliberately not used.
        VendorNo := CopyStr(GetText(Request, 'vendorNo'), 1, MaxStrLen(VendorNo));
        if VendorNo = '' then
            Error('Enter Vendor No. before fetching posted purchasing data.');
        if not VendorRec.Get(VendorNo) then
            Error('Vendor No. %1 does not exist.', VendorNo);

        Basis := GetText(Request, 'basis');
        TransType := GetText(Request, 'ttype');
        FromBooking := GetDate(Request, 'bfrom');
        ToBooking := GetDate(Request, 'bto');
        FromFlown := GetDate(Request, 'ffrom');
        ToFlown := GetDate(Request, 'fto');

        if not (Basis in ['booking', 'travel', 'combined']) then
            Error('Invalid Commission Basis: %1.', Basis);
        if not (TransType in ['purchase', 'return', 'both']) then
            Error('Invalid Transaction type: %1.', TransType);
        // Require complete active date ranges: never accidentally fetch all periods.
        if Basis in ['booking', 'combined'] then begin
            CheckRequiredDateRange(FromBooking, ToBooking, 'Booking');
        end;
        if Basis in ['travel', 'combined'] then begin
            CheckRequiredDateRange(FromFlown, ToFlown, 'Flown');
        end;

        if TransType in ['purchase', 'both'] then begin
            PurchInvLine.Reset();
            PurchInvLine.SetRange(Type, PurchInvLine.Type::Item);
            if PurchInvLine.FindSet() then
                repeat
                    if PurchInvHdr.Get(PurchInvLine."Document No.") then
                        if PurchInvHdr."Buy-from Vendor No." = VendorRec."No." then
                            if MatchesDates(Basis, PurchInvLine."Sample Purchase Date", PurchInvLine."Sample Travel Date", FromBooking, ToBooking, FromFlown, ToFlown) then begin
                                // Sample Purchase creates per-passenger amounts, with Quantity = Pax.
                                Qty := Abs(PurchInvLine.Quantity);
                                PurchaseBase += PurchInvLine."Sample Base Fare" * Qty;
                                PurchaseOthers += PurchInvLine."Sample Other Charges" * Qty;
                                PurchaseCount += 1;
                            end;
                until PurchInvLine.Next() = 0;
        end;

        if TransType in ['return', 'both'] then begin
            PurchCrLine.Reset();
            PurchCrLine.SetRange(Type, PurchCrLine.Type::Item);
            if PurchCrLine.FindSet() then
                repeat
                    if PurchCrHdr.Get(PurchCrLine."Document No.") then
                        if PurchCrHdr."Buy-from Vendor No." = VendorRec."No." then
                            if MatchesDates(Basis, PurchCrHdr."AIRIQ Purchase Date", PurchCrLine."Sample Travel Date", FromBooking, ToBooking, FromFlown, ToFlown) then begin
                                // Return source provides a separate pax field; preserve that convention.
                                Qty := Abs(PurchCrLine."AIRIQ Pax");
                                ReturnBase += PurchCrLine."Sample Base Fare" * Qty;
                                ReturnOthers += PurchCrLine."Sample Other Charges" * Qty;
                                ReturnCount += 1;
                            end;
                until PurchCrLine.Next() = 0;
        end;

        Response.Add('requestId', GetText(Request, 'requestId'));
        Response.Add('ok', true);
        Response.Add('vendorNo', VendorRec."No.");
        Response.Add('airline', VendorRec.Name);
        // Fetch Airline State Name from Vendor State Code
        Clear(AirlineStateName);
        StateRec.Reset();

        if VendorRec."State Code" <> '' then
            if StateRec.Get(VendorRec."State Code") then
                AirlineStateName := StateRec.Description;

        Response.Add('airlineState', AirlineStateName);
        Response.Add('cmftfeePct', VendorRec."CMF/TFEE");
        Response.Add('pbase', Round(PurchaseBase, 0.01));
        Response.Add('pyq', Round(PurchaseOthers, 0.01));
        Response.Add('rbase', Round(ReturnBase, 0.01));
        Response.Add('ryq', Round(ReturnOthers, 0.01));
        Response.Add('purchaseLines', PurchaseCount);
        Response.Add('returnLines', ReturnCount);
        Response.Add('message', StrSubstNo('Vendor %1: matching posted purchase lines %2, credit memo lines %3. Amounts summed across all matching PNRs (Pax/Quantity applied).', VendorNo, PurchaseCount, ReturnCount));
        Response.WriteTo(FilterJson);
        exit(FilterJson);
    end;

    local procedure GetText(Data: JsonObject; PropertyName: Text): Text
    var
        Token: JsonToken;
    begin
        if Data.Get(PropertyName, Token) then
            if Token.IsValue() then
                exit(Token.AsValue().AsText());
        exit('');
    end;

    local procedure GetDate(Data: JsonObject; PropertyName: Text): Date
    var
        DateString: Text;
        Result: Date;
    begin
        DateString := GetText(Data, PropertyName);
        if DateString = '' then
            exit(0D);
        if not Evaluate(Result, DateString, 9) then
            Error('Invalid %1: %2', PropertyName, DateString);
        exit(Result);
    end;

    local procedure CheckRequiredDateRange(FromDate: Date; ToDate: Date; LabelText: Text)
    begin
        if (FromDate = 0D) or (ToDate = 0D) then
            Error('%1 date From and To are required for CMF / TFEE posted data fetch.', LabelText);
        if FromDate > ToDate then
            Error('%1 date From cannot be later than To.', LabelText);
    end;

    local procedure MatchesDates(Basis: Text; BookingDateTime: DateTime; FlownDateTime: DateTime; BookFrom: Date; BookTo: Date; FlownFrom: Date; FlownTo: Date): Boolean
    begin
        case Basis of
            'booking':
                exit(InRange(BookingDateTime, BookFrom, BookTo));
            'travel':
                exit(InRange(FlownDateTime, FlownFrom, FlownTo));
            'combined':
                exit(InRange(BookingDateTime, BookFrom, BookTo) and InRange(FlownDateTime, FlownFrom, FlownTo));
        end;
        exit(false);
    end;

    local procedure InRange(Value: DateTime; FromDate: Date; ToDate: Date): Boolean
    var
        ActualDate: Date;
    begin
        if Value = 0DT then
            exit(false);
        ActualDate := DT2Date(Value);
        if (FromDate <> 0D) and (ActualDate < FromDate) then
            exit(false);
        if (ToDate <> 0D) and (ActualDate > ToDate) then
            exit(false);
        exit(true);
    end;

    // Save the calculated statement snapshot to the existing BC table.
    procedure SaveStatement(StatementJson: Text): Text
    var
        Data: JsonObject;
        Statement: Record "CMF TFFE";
        StatementRef: RecordRef;
        ReferenceField: FieldRef;
        CommissionField: FieldRef;
        CommissionAmount: Decimal;
    begin
        if not Data.ReadFrom(StatementJson) then
            Error('Invalid statement JSON.');
        Statement.Init();
        Statement."Airline" := StatementText(Data, 'airline', MaxStrLen(Statement."Airline"));
        Statement."Airline ID's" := StatementText(Data, 'ids', MaxStrLen(Statement."Airline ID's"));
        Statement."Type" := StatementText(Data, 'type', MaxStrLen(Statement."Type"));
        Statement."Basis" := StatementText(Data, 'basis', MaxStrLen(Statement."Basis"));
        Statement."Period" := StatementText(Data, 'period', MaxStrLen(Statement."Period"));
        Statement."Commission Base" := StatementDecimal(Data, 'base');
        Statement."Commission %" := StatementDecimal(Data, 'pct');
        CommissionAmount := StatementDecimal(Data, 'comm');
        Statement."GST" := StatementDecimal(Data, 'gst');
        Statement."Invoice Amount" := StatementDecimal(Data, 'invoice');
        Statement."TDS" := StatementDecimal(Data, 'tds');
        Statement."Net Receivable" := StatementDecimal(Data, 'net');
        Statement."Received On" := StatementDate(Data, 'recdate');
        Statement."Received In" := StatementText(Data, 'recin', MaxStrLen(Statement."Received In"));
        Statement.TestField("Airline");
        if Statement."Invoice Amount" <> Round(CommissionAmount + Statement.GST, 0.01) then
            Error('Invoice amount does not match commission plus GST.');
        if Statement."Net Receivable" <> Round(Statement."Invoice Amount" - Statement.TDS, 0.01) then
            Error('Net receivable does not match invoice amount less TDS.');
        // Support the original and PLB-style statement field names.
        StatementRef.GetTable(Statement);
        ReferenceField := FindStatementField(StatementRef, 'PNR', 'Ref');
        CommissionField := FindStatementField(StatementRef, 'Commission Amount', 'Commission');
        ReferenceField.Value := StatementText(Data, 'ref', ReferenceField.Length());
        CommissionField.Value := CommissionAmount;
        StatementRef.SetTable(Statement);
        Statement.Insert(true);
        exit(Statement."Serial No.");
    end;

    local procedure FindStatementField(var StatementRef: RecordRef; PreferredName: Text; AlternateName: Text): FieldRef
    var
        Candidate: FieldRef;
        Index: Integer;
    begin
        for Index := 1 to StatementRef.FieldCount() do begin
            Candidate := StatementRef.FieldIndex(Index);
            if Candidate.Name() = PreferredName then
                exit(Candidate);
        end;
        for Index := 1 to StatementRef.FieldCount() do begin
            Candidate := StatementRef.FieldIndex(Index);
            if Candidate.Name() = AlternateName then
                exit(Candidate);
        end;
        Error('Statement table %1 must contain field %2 or %3.', StatementRef.Number(), PreferredName, AlternateName);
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
