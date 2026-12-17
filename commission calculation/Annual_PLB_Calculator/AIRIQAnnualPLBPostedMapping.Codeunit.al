codeunit 50661 "AIRIQ AnnualPLB Posted Mapping"
{
    procedure GetLookupData(): Text
    var
        V: Record Vendor;
        G: Record "Vendor Posting Group";
        St: Record State;
        Vendors: JsonArray;
        Groups: JsonArray;
        Entry: JsonObject;
        Result: JsonObject;
        StateName: Text;
        GroupPct: Decimal;
        GroupError: Text;
        Output: Text;
    begin
        if V.FindSet() then
            repeat
                Clear(Entry);
                Clear(StateName);
                if V."State Code" <> '' then
                    if St.Get(V."State Code") then
                        StateName := St.Description;
                Entry.Add('no', V."No.");
                Entry.Add('name', V.Name);
                Entry.Add('searchName', V."Search Name");
                Entry.Add('pct', V."Annual PLB");
                Entry.Add('state', StateName);
                Vendors.Add(Entry);
            until V.Next() = 0;
        if G.FindSet() then
            repeat
                Clear(Entry);
                Entry.Add('code', G.Code);
                Entry.Add('description', G.Description);
                GroupError := CheckGroupAnnualPLB(G.Code, GroupPct);
                Entry.Add('pct', GroupPct);
                Entry.Add('rateError', GroupError);
                Entry.Add('state', GetGroupState(G.Code));
                Groups.Add(Entry);
            until G.Next() = 0;
        Result.Add('vendors', Vendors);
        Result.Add('groups', Groups);
        Result.WriteTo(Output);
        exit(Output);
    end;

    local procedure GetGroupState(GroupCode: Code[20]): Text
    var
        V: Record Vendor;
        St: Record State;
        CommonState: Code[20];
    begin
        V.SetRange("Vendor Posting Group", GroupCode);
        if not V.FindSet() then
            exit('');
        CommonState := V."State Code";
        if CommonState = '' then
            exit('');
        repeat
            if V."State Code" <> CommonState then
                exit('');
        until V.Next() = 0;
        if St.Get(CommonState) then
            exit(St.Description);
        exit('');
    end;

    local procedure CheckGroupAnnualPLB(GroupCode: Code[20]; var CommissionPct: Decimal): Text
    var
        GroupVendor: Record Vendor;
        FirstVendorNo: Code[20];
    begin
        Clear(CommissionPct);
        GroupVendor.SetRange("Vendor Posting Group", GroupCode);
        if not GroupVendor.FindSet() then
            exit(StrSubstNo('No vendors are assigned to Vendor Posting Group %1.', GroupCode));
        CommissionPct := GroupVendor."Annual PLB";
        FirstVendorNo := GroupVendor."No.";
        repeat
            if GroupVendor."Annual PLB" <> CommissionPct then
                exit(StrSubstNo('Annual PLB percentage mismatch in Vendor Posting Group %1: Vendor %2 has %3 percent, but Vendor %4 has %5 percent. Correct the Vendor Cards before calculating.', GroupCode, FirstVendorNo, CommissionPct, GroupVendor."No.", GroupVendor."Annual PLB"));
        until GroupVendor.Next() = 0;
        exit('');
    end;

    local procedure GetValidatedGroupAnnualPLB(GroupCode: Code[20]): Decimal
    var
        CommissionPct: Decimal;
        ValidationError: Text;
    begin
        ValidationError := CheckGroupAnnualPLB(GroupCode, CommissionPct);
        if ValidationError <> '' then
            Error('%1', ValidationError);
        exit(CommissionPct);
    end;

    local procedure SetVendorScope(var V: Record Vendor; VendorNo: Code[20]; GroupCode: Code[20])
    var
        G: Record "Vendor Posting Group";
    begin
        if (VendorNo = '') = (GroupCode = '') then
            Error('Select exactly one Airline Name or Vendor Posting Group.');
        V.Reset();
        if VendorNo <> '' then begin
            if not V.Get(VendorNo) then
                Error('Vendor %1 does not exist.', VendorNo);
            V.SetRange("No.", VendorNo);
        end else begin
            if not G.Get(GroupCode) then
                Error('Vendor Posting Group %1 does not exist.', GroupCode);
            V.SetRange("Vendor Posting Group", GroupCode);
        end;
    end;

    procedure Fetch(FilterJson: Text): Text
    var
        Request: JsonObject;
        Response: JsonObject;
        VendorRec: Record Vendor;
        PurchInvLine: Record "Purch. Inv. Line";
        PurchCrLine: Record "Purch. Cr. Memo Line";
        PurchCrHdr: Record "Purch. Cr. Memo Hdr.";
        VendorNo: Code[20];
        GroupCode: Code[20];
        PNR: Text[10];
        VendorCount: Integer;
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
        GroupPct: Decimal;
    begin
        if not Request.ReadFrom(FilterJson) then
            Error('Invalid AnnualPLB filter JSON.');

        VendorNo := CopyStr(GetText(Request, 'vendorNo'), 1, MaxStrLen(VendorNo));
        GroupCode := CopyStr(GetText(Request, 'postingGroup'), 1, MaxStrLen(GroupCode));
        PNR := CopyStr(GetText(Request, 'pnr'), 1, MaxStrLen(PNR));
        SetVendorScope(VendorRec, VendorNo, GroupCode);
        if GroupCode <> '' then
            GroupPct := GetValidatedGroupAnnualPLB(GroupCode);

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

        if VendorRec.FindSet() then
            repeat
                VendorCount += 1;
                if TransType in ['purchase', 'both'] then begin
                    PurchInvLine.Reset();
                    PurchInvLine.SetRange("Buy-from Vendor No.", VendorRec."No.");
                    PurchInvLine.SetRange(Type, PurchInvLine.Type::Item);
                    if PNR <> '' then
                        PurchInvLine.SetRange("No.", PNR);
                    if PurchInvLine.FindSet() then
                        repeat
                            if MatchesDates(Basis, PurchInvLine."Sample Purchase Date", PurchInvLine."Sample Travel Date", FromBooking, ToBooking, FromFlown, ToFlown) then begin
                                Qty := Abs(PurchInvLine.Quantity);
                                PurchaseBase += PurchInvLine."Sample Base Fare" * Qty;
                                PurchaseOthers += PurchInvLine."Sample Other Charges" * Qty;
                                PurchaseCount += 1;
                            end;
                        until PurchInvLine.Next() = 0;
                end;
                if TransType in ['return', 'both'] then begin
                    PurchCrLine.Reset();
                    PurchCrLine.SetRange("Buy-from Vendor No.", VendorRec."No.");
                    PurchCrLine.SetRange(Type, PurchCrLine.Type::Item);
                    if PNR <> '' then
                        PurchCrLine.SetRange("AIRIQ PNR", PNR);
                    if PurchCrLine.FindSet() then
                        repeat
                            if PurchCrHdr.Get(PurchCrLine."Document No.") then
                                if MatchesDates(Basis, PurchCrHdr."AIRIQ Purchase Date", PurchCrLine."Sample Travel Date", FromBooking, ToBooking, FromFlown, ToFlown) then begin
                                    Qty := Abs(PurchCrLine."AIRIQ Pax");
                                    ReturnBase += PurchCrLine."Sample Base Fare" * Qty;
                                    ReturnOthers += PurchCrLine."Sample Other Charges" * Qty;
                                    ReturnCount += 1;
                                end;
                        until PurchCrLine.Next() = 0;
                end;
            until VendorRec.Next() = 0;

        Response.Add('requestId', GetText(Request, 'requestId'));
        Response.Add('ok', true);
        Response.Add('vendorNo', VendorNo);
        Response.Add('postingGroup', GroupCode);
        if VendorNo <> '' then begin
            VendorRec.Get(VendorNo);
            Response.Add('airline', VendorRec.Name);
            if VendorRec."State Code" <> '' then
                if StateRec.Get(VendorRec."State Code") then
                    AirlineStateName := StateRec.Description;
            Response.Add('airlineState', AirlineStateName);
            Response.Add('annualplbPct', VendorRec."Annual PLB");
        end else begin
            Response.Add('annualplbPct', GroupPct);
            Response.Add('airlineState', GetGroupState(GroupCode));
        end;
        Response.Add('vendorCount', VendorCount);
        Response.Add('pbase', Round(PurchaseBase, 0.01));
        Response.Add('pyq', Round(PurchaseOthers, 0.01));
        Response.Add('rbase', Round(ReturnBase, 0.01));
        Response.Add('ryq', Round(ReturnOthers, 0.01));
        Response.Add('purchaseLines', PurchaseCount);
        Response.Add('returnLines', ReturnCount);
        Response.Add('message', StrSubstNo('Scope: %1. Vendors: %2; matching purchase lines: %3; credit memo lines: %4 (Pax/Quantity applied).', VendorNo + GroupCode, VendorCount, PurchaseCount, ReturnCount));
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
            Error('%1 date From and To are required for AnnualPLB posted data fetch.', LabelText);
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

    // All previews are inserted in one AL transaction. Any error rolls back the batch.
    [CommitBehavior(CommitBehavior::Error)]
    procedure SaveStatements(StatementsJson: Text): Text
    var
        Statements: JsonArray;
        Results: JsonArray;
        Entry: JsonToken;
        Data: JsonObject;
        Result: JsonObject;
        EntryJson: Text;
        ResponseJson: Text;
        PreviewId: Text;
        SerialNo: Text;
        StatementId: Guid;
        SeenPreviewIds: List of [Text];
    begin
        if not Statements.ReadFrom(StatementsJson) then
            Error('Invalid Annual PLB statement batch JSON.');
        if Statements.Count() = 0 then
            Error('No unsaved Annual PLB statements to save.');
        foreach Entry in Statements do begin
            if not Entry.IsObject() then
                Error('Invalid Annual PLB statement in batch.');
            Data := Entry.AsObject();
            PreviewId := GetText(Data, 'previewId');
            if (PreviewId = '') or SeenPreviewIds.Contains(PreviewId) then
                Error('Missing or duplicate AnnualPLB preview identity.');
            SeenPreviewIds.Add(PreviewId);
            Clear(EntryJson);
            Entry.WriteTo(EntryJson);
            Clear(StatementId);
            SerialNo := SaveStatement(EntryJson, StatementId);
            Clear(Result);
            Result.Add('previewId', PreviewId);
            Result.Add('serialNo', SerialNo);
            Result.Add('statementId', Format(StatementId));
            Results.Add(Result);
        end;
        Results.WriteTo(ResponseJson);
        exit(ResponseJson);
    end;

    // Save the calculated statement snapshot to the existing BC table.
    procedure SaveStatement(StatementJson: Text; var StatementId: Guid): Text
    var
        Data: JsonObject;
        Statement: Record "Annual PLB";
        VendorRec: Record Vendor;
    begin
        if not Data.ReadFrom(StatementJson) then
            Error('Invalid statement JSON.');
        Statement.Init();
        Statement."PNR" := StatementText(Data, 'ref', MaxStrLen(Statement."PNR"));
        Statement."Vendor No." := StatementText(Data, 'vendorNo', MaxStrLen(Statement."Vendor No."));
        Statement."Vendor Posting Group" := StatementText(Data, 'postingGroup', MaxStrLen(Statement."Vendor Posting Group"));
        SetVendorScope(VendorRec, Statement."Vendor No.", Statement."Vendor Posting Group");
        if Statement."Vendor No." <> '' then begin
            VendorRec.Get(Statement."Vendor No.");
            Statement."Airline" := CopyStr(VendorRec.Name, 1, MaxStrLen(Statement."Airline"));
            Statement."Airline ID's" := Statement."Vendor No.";
        end else begin
            Statement."Airline" := Statement."Vendor Posting Group";
            Statement."Airline ID's" := Statement."Vendor Posting Group";
        end;
        Statement."Type" := StatementText(Data, 'type', MaxStrLen(Statement."Type"));
        Statement."Basis" := StatementText(Data, 'basis', MaxStrLen(Statement."Basis"));
        Statement."Period" := StatementText(Data, 'period', MaxStrLen(Statement."Period"));
        Statement."Commission Base" := StatementDecimal(Data, 'base');
        Statement."Commission %" := StatementDecimal(Data, 'pct');
        if Statement."Vendor Posting Group" <> '' then
            if Statement."Commission %" <> GetValidatedGroupAnnualPLB(Statement."Vendor Posting Group") then
                Error('The Annual PLB percentage for Vendor Posting Group %1 has changed. Reopen the calculator and calculate again before saving.', Statement."Vendor Posting Group");
        Statement."Commission Amount" := StatementDecimal(Data, 'comm');
        Statement."GST" := StatementDecimal(Data, 'gst');
        Statement."Invoice Amount" := StatementDecimal(Data, 'invoice');
        Statement."TDS" := StatementDecimal(Data, 'tds');
        Statement."Net Receivable" := StatementDecimal(Data, 'net');
        Statement."Received On" := StatementDate(Data, 'recdate');
        Statement."Received In" := StatementText(Data, 'recin', MaxStrLen(Statement."Received In"));
        if Statement."Invoice Amount" <> Round(Statement."Commission Amount" + Statement.GST, 0.01) then
            Error('Invoice amount does not match commission plus GST.');
        if Statement."Net Receivable" <> Round(Statement."Invoice Amount" - Statement.TDS, 0.01) then
            Error('Net receivable does not match invoice amount less TDS.');
        Statement.Insert(true);
        StatementId := Statement.SystemId;
        exit(Statement."Serial No.");
    end;

    procedure DeleteStatement(SerialNo: Code[20]; StatementId: Guid): Boolean
    var
        Statement: Record "Annual PLB";
    begin
        if (SerialNo = '') or IsNullGuid(StatementId) then
            Error('A valid saved Annual PLB statement is required.');
        if not Confirm('Permanently delete Annual PLB statement %1? This cannot be undone.', false, SerialNo) then
            exit(false);
        Statement.LockTable();
        if not Statement.Get(SerialNo) then
            Error('Annual PLB statement %1 no longer exists.', SerialNo);
        if Statement.SystemId <> StatementId then
            Error('Annual PLB statement %1 has been replaced. Reopen the calculator.', SerialNo);
        Statement.Delete(true);
        exit(true);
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
