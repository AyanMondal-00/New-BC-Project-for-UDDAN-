codeunit 50681 "AIRIQ Target Incentive Mapping"
{
    // Test-stage mapping only. Reads posted purchasing data; does not save Target Incentive rows.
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
            Error('Invalid Target Incentive filter JSON.');

        // Target Incentive is vendor/date driven; PNR is deliberately not used.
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
            Error('%1 date From and To are required for Target Incentive posted data fetch.', LabelText);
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
}
