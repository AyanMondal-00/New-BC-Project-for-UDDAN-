codeunit 50740 "AIRIQ IndiGo Recon Import"
{
    procedure ImportExcel()
    var
        Excel: Record "Excel Buffer" temporary;
        Stage: Record "IndiGo Reconciliation" temporary;
        Target: Record "IndiGo Reconciliation";
        History: Record "IndiGo Reconciliation";
        Pair: Record "IndiGo Reconciliation" temporary;
        Stream: InStream;
        FileName: Text;
        Columns: array[10] of Integer;
        LastRow: Integer;
        RowNo: Integer;
        Imported: Integer;
        Skipped: Integer;
        Duplicates: Integer;
        Pending: Integer;
        CurrentVendor: Text[50];
        CurrentPNR: Text[50];
        PurchaseFound: Boolean;
        HasPurchase: Boolean;
        PurchaseTotal: Decimal;
        Balance: Decimal;
        Pax: Integer;
        Rate: Decimal;
        TravelDate: DateTime;
        LatestPayment: DateTime;
        LastErrorText: Text;
    begin
        if not UploadIntoStream('Select IndiGo RAW Report', '', 'Excel (*.xlsx)|*.xlsx', FileName, Stream) then
            exit;
        LastErrorText := Excel.OpenBookStream(Stream, 'Transc. Report');
        if LastErrorText <> '' then
            Error('%1', LastErrorText);
        Excel.ReadSheet();
        Excel.CloseBook();
        if not Excel.FindLast() then
            Error('The RAW report is empty.');
        LastRow := Excel."Row No.";
        Columns[1] := Header(Excel, 'Transaction Date');
        Columns[2] := Header(Excel, 'Name');
        Columns[3] := Header(Excel, 'PaymentDtm');
        Columns[4] := Header(Excel, 'PaymentMethodCode');
        Columns[5] := Header(Excel, 'PaymentAmount');
        Columns[6] := Header(Excel, 'PaymentNumber');
        Columns[7] := Header(Excel, 'BookingDate');
        Columns[8] := Header(Excel, 'RecordLocator');
        Columns[9] := Header(Excel, 'SourceOrganizationCode');
        Columns[10] := Header(Excel, 'Rec Sector');
        if Columns[10] <> 48 then
            Error('Unexpected Rec Sector position. Expected AV and flight number in AW.');

        for RowNo := 2 to LastRow do
            if UpperCase(Cell(Excel, RowNo, Columns[4])) = 'AG' then begin
                Clear(Stage);
                Stage.Init();
                Stage."SL. No." := Format(RowNo);
                // Preserve the original timestamps, including genuine midnight.
                Stage."Date" := ReadDate(Cell(Excel, RowNo, Columns[1]), RowNo);
                Stage."Name" := Fit(Cell(Excel, RowNo, Columns[2]), MaxStrLen(Stage."Name"), RowNo);
                Stage."Payment Date" := ReadDate(Cell(Excel, RowNo, Columns[3]), RowNo);
                Stage.AG := 'AG';
                if not Evaluate(Stage."Payment Amount", Cell(Excel, RowNo, Columns[5])) then
                    Error('Row %1: invalid PaymentAmount.', RowNo);
                Stage."Payment Number" := Fit(Cell(Excel, RowNo, Columns[6]), MaxStrLen(Stage."Payment Number"), RowNo);
                Stage."Booking Date" := ReadDate(Cell(Excel, RowNo, Columns[7]), RowNo);
                Stage."Record Locator" := UpperCase(Fit(Cell(Excel, RowNo, Columns[8]), 50, RowNo));
                Stage."Source Organisation Code" := UpperCase(Fit(Cell(Excel, RowNo, Columns[9]), 20, RowNo));
                Stage.Sector := Fit(Cell(Excel, RowNo, Columns[10]), MaxStrLen(Stage.Sector), RowNo);
                Stage."Flight No." := Fit(Cell(Excel, RowNo, 49), MaxStrLen(Stage."Flight No."), RowNo);
                if (Stage."Record Locator" = '') or (Stage."Source Organisation Code" = '') or (Stage."Payment Number" = '') then
                    Error('Row %1: Vendor, PNR and PaymentNumber are required.', RowNo);
                Stage.Insert(false);
            end else
                Skipped += 1;
        Excel.DeleteAll();
        Target.LockTable();
        Stage.Reset();
        Stage.SetCurrentKey("Source Organisation Code", "Record Locator", "Payment Date", "Payment Number");
        Pair.Copy(Stage, true);
        if Stage.FindSet() then
            repeat
                History.Reset();
                History.SetCurrentKey("Source Organisation Code", "Record Locator", "Payment Number");
                History.SetRange("Source Organisation Code", Stage."Source Organisation Code");
                History.SetRange("Record Locator", Stage."Record Locator");
                History.SetRange("Payment Number", Stage."Payment Number");
                if History.FindFirst() then begin
                    if (History."Payment Amount" <> Stage."Payment Amount") or (History."Payment Date" <> Stage."Payment Date") then
                        Error('Conflicting payment reference for vendor %1, PNR %2, payment %3.', Stage."Source Organisation Code", Stage."Record Locator", Stage."Payment Number");
                    Duplicates += 1;
                end else begin
                    if (CurrentVendor <> Stage."Source Organisation Code") or (CurrentPNR <> Stage."Record Locator") then begin
                        CurrentVendor := Stage."Source Organisation Code";
                        CurrentPNR := Stage."Record Locator";
                        LoadHistory(CurrentVendor, CurrentPNR, HasPurchase, PurchaseTotal, Balance, LatestPayment, Pax, Rate, TravelDate);
                        PurchaseFound := false;
                    end;
                    Clear(Target);
                    Target.Init();
                    Target := Stage;
                    Target."SL. No." := '';
                    Target.Remarks := 'PENDING REVIEW';
                    if (Stage."Payment Amount" > 0) and not IsPossibleSplit(Pair, Stage) then begin
                        if (not HasPurchase) and (Stage."Payment Number" = '1') then begin
                            PurchaseFound := FindPurchase(CurrentVendor, CurrentPNR, Pax, Rate, TravelDate);
                            if PurchaseFound then begin
                                PurchaseTotal := Round(Pax * Rate, 0.01);
                                if Stage."Payment Amount" <= PurchaseTotal then begin
                                    Target.Remarks := 'PURCHASE';
                                    Target.PAX := Pax;
                                    Target.Rate := Rate;
                                    Target.Total := PurchaseTotal;
                                    Target."Travel Date" := TravelDate;
                                    Balance := PurchaseTotal - Stage."Payment Amount";
                                    Target."Temp Cr." := Balance;
                                    HasPurchase := true;
                                    LatestPayment := Stage."Payment Date";
                                end;
                            end;
                        end else
                            if HasPurchase and (Balance > 0) and (Stage."Payment Amount" <= Balance) and (Stage."Payment Date" > LatestPayment) then begin
                                Target.Remarks := 'REPAYMENT';
                                Balance -= Stage."Payment Amount";
                                Target."Temp Cr." := Balance;
                                LatestPayment := Stage."Payment Date";
                                if Balance = 0 then begin
                                    Clear(Target.Sector);
                                    Clear(Target."Flight No.");
                                end else begin
                                    Target.PAX := Pax;
                                    Target.Rate := Rate;
                                    Target.Total := PurchaseTotal;
                                    Target."Travel Date" := TravelDate;
                                end;
                            end;
                    end;
                    if Target.Remarks = 'PENDING REVIEW' then
                        Pending += 1;
                    Target.Insert(true);
                    Imported += 1;
                end;
            until Stage.Next() = 0;
        Message('Imported: %1. Pending review: %2. Duplicate: %3. Non-AG skipped: %4.', Imported, Pending, Duplicates, Skipped);
    end;

    local procedure LoadHistory(VendorNo: Text[50]; PNR: Text[50]; var HasPurchase: Boolean; var PurchaseTotal: Decimal; var Balance: Decimal; var LatestPayment: DateTime; var Pax: Integer; var Rate: Decimal; var TravelDate: DateTime)
    var
        H: Record "IndiGo Reconciliation";
    begin
        Clear(HasPurchase);
        Clear(PurchaseTotal);
        Clear(Balance);
        Clear(LatestPayment);
        Clear(Pax);
        Clear(Rate);
        Clear(TravelDate);
        H.SetCurrentKey("Source Organisation Code", "Record Locator", "Payment Date", "Payment Number");
        H.SetRange("Source Organisation Code", VendorNo);
        H.SetRange("Record Locator", PNR);
        H.SetLoadFields(Remarks, Total, "Payment Amount", "Payment Date", PAX, Rate, "Travel Date");
        if H.FindSet() then
            repeat
                case H.Remarks of
                    'PURCHASE':
                        begin
                            if HasPurchase then
                                Error('Multiple purchase records exist for %1 / %2.', VendorNo, PNR);
                            HasPurchase := true;
                            PurchaseTotal := H.Total;
                            Pax := H.PAX;
                            Rate := H.Rate;
                            TravelDate := H."Travel Date";
                            Balance += H.Total - H."Payment Amount";
                            LatestPayment := H."Payment Date";
                        end;
                    'REPAYMENT':
                        begin
                            Balance -= H."Payment Amount";
                            LatestPayment := H."Payment Date";
                        end;
                end;
            until H.Next() = 0;
    end;

    local procedure FindPurchase(VendorNo: Text[50]; PNR: Text[50]; var Pax: Integer; var Rate: Decimal; var TravelDate: DateTime): Boolean
    var
        L: Record "Purch. Inv. Line";
        H: Record "Purch. Inv. Header";
        Found: Boolean;
    begin
        if StrLen(PNR) > MaxStrLen(L."No.") then
            exit(false);
        L.SetCurrentKey(Type, "No.", "Buy-from Vendor No.");
        L.SetRange(Type, L.Type::Item);
        L.SetRange("No.", PNR);
        L.SetRange("Buy-from Vendor No.", VendorNo);
        L.SetLoadFields(Quantity, "Direct Unit Cost", "Sample Travel Date", "Document No.");
        H.SetLoadFields("Purchase Type", "Buy-from Vendor No.");
        if L.FindSet() then
            repeat
                if H.Get(L."Document No.") then
                    if (H."Purchase Type" = H."Purchase Type"::"Normal Purchase") and (H."Buy-from Vendor No." = VendorNo) then begin
                        if Found then
                            exit(false);
                        if (L."Sample Travel Date" = 0DT) or (L.Quantity <= 0) or (L.Quantity <> Round(L.Quantity, 1)) or (L."Direct Unit Cost" <= 0) then
                            exit(false);
                        Pax := L.Quantity;
                        Rate := L."Direct Unit Cost";
                        TravelDate := L."Sample Travel Date";
                        Found := true;
                    end;
            until L.Next() = 0;
        exit(Found);
    end;

    local procedure IsPossibleSplit(var Pair: Record "IndiGo Reconciliation" temporary; Entry: Record "IndiGo Reconciliation"): Boolean
    begin
        Pair.Reset();
        Pair.SetCurrentKey("Source Organisation Code", "Payment Date", "Payment Amount");
        Pair.SetRange("Source Organisation Code", Entry."Source Organisation Code");
        Pair.SetRange("Payment Date", Entry."Payment Date");
        Pair.SetRange("Payment Amount", -Entry."Payment Amount");
        Pair.SetFilter("Record Locator", '<>%1', Entry."Record Locator");
        exit(not Pair.IsEmpty());
    end;

    local procedure Header(var Excel: Record "Excel Buffer" temporary; Name: Text): Integer
    var
        Result: Integer;
    begin
        Excel.Reset();
        Excel.SetRange("Row No.", 1);
        if Excel.FindSet() then
            repeat
                if UpperCase(DelChr(Excel."Cell Value as Text", '<>', ' ')) = UpperCase(Name) then begin
                    if Result <> 0 then
                        Error('Duplicate Excel header: %1.', Name);
                    Result := Excel."Column No.";
                end;
            until Excel.Next() = 0;
        if Result = 0 then
            Error('Required Excel header not found: %1.', Name);
        Excel.Reset();
        exit(Result);
    end;

    local procedure Cell(var Excel: Record "Excel Buffer" temporary; RowNo: Integer; ColNo: Integer): Text
    begin
        if Excel.Get(RowNo, ColNo) then
            exit(DelChr(Excel."Cell Value as Text", '<>', ' '));
        exit('');
    end;

    local procedure Fit(Value: Text; MaxLength: Integer; RowNo: Integer): Text
    begin
        if StrLen(Value) > MaxLength then
            Error('Row %1: value exceeds allowed length %2.', RowNo, MaxLength);
        exit(Value);
    end;

    local procedure ReadDate(Value: Text; RowNo: Integer): DateTime
    var
        DT: DateTime;
        D: Date;
        Serial: Decimal;
        Days: Integer;
        Milliseconds: Duration;
    begin
        if Value = '' then
            Error('Row %1: required date is blank.', RowNo);
        if Evaluate(DT, Value) then
            exit(DT);
        if Evaluate(D, Value) then
            exit(CreateDateTime(D, 0T));
        if Evaluate(Serial, Value) then
            if (Serial >= 61) and (Serial < 2958466) then begin
                Days := Round(Serial, 1, '<');
                Milliseconds := Round((Serial - Days) * 86400000, 1);
                exit(CreateDateTime(DMY2Date(30, 12, 1899) + Days, 0T) + Milliseconds);
            end;
        Error('Row %1: invalid date %2.', RowNo, Value);
    end;
}
