codeunit 50740 "AIRIQ IndiGo Recon Import"
{
    procedure ImportExcel()
    var
        Excel: Record "Excel Buffer" temporary;
        Stage: Record "IndiGo Reconciliation" temporary;
        StageEvent: Record "IndiGo Reconciliation" temporary;
        Target: Record "IndiGo Reconciliation";
        History: Record "IndiGo Reconciliation";
        TouchedVendors: Dictionary of [Text, Boolean];
        TouchedVendor: Text;
        Stream: InStream;
        FileName: Text;
        Columns: array[17] of Integer;
        ChargeCols: array[5] of Integer;
        LastRow: Integer;
        RowNo: Integer;
        Imported: Integer;
        Updated: Integer;
        Skipped: Integer;
        Duplicates: Integer;
        PaymentNo: Integer;
        Currency: Text;
    begin
        if not UploadIntoStream('Select IndiGo RAW Report', '', 'Excel (*.xlsx)|*.xlsx', FileName, Stream) then
            exit;
        ReadTransactionWorksheet(Stream, Excel);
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
        Columns[10] := FindHeader(Excel, 'Rec Sector', false);
        Columns[11] := FindHeader(Excel, 'Flight No', false);
        Columns[12] := FindHeader(Excel, 'First Leg', false);
        Columns[13] := FindHeader(Excel, 'First Leg Flight No', false);
        Columns[14] := Header(Excel, 'CurrencyCode');
        Columns[15] := Header(Excel, 'PaxCount');
        Columns[16] := FindHeader(Excel, 'First Leg Dep Date', false);
        Columns[17] := FindHeader(Excel, 'Travel Date', false);
        if (Columns[17] = 0) and (Columns[10] = 48) and (Cell(Excel, 1, 50) = '') then
            Columns[17] := 50;
        // Support the previously supplied filtered workbook with a headerless AW.
        if (Columns[11] = 0) and (Columns[10] = 48) and (Cell(Excel, 1, 49) = '') then
            Columns[11] := 49;
        if (Columns[10] = 0) and (Columns[12] = 0) then
            Error('Required itinerary header not found: Rec Sector or First Leg.');
        ChargeCols[1] := FindHeader(Excel, 'CHG', false);
        ChargeCols[2] := FindHeader(Excel, 'INFT', false);
        ChargeCols[3] := FindHeader(Excel, 'NMV', false);
        ChargeCols[4] := FindHeader(Excel, 'NXT', false);
        ChargeCols[5] := FindHeader(Excel, 'SEAT', false);

        StageEvent.Copy(Stage, true);
        for RowNo := 2 to LastRow do
            if UpperCase(Cell(Excel, RowNo, Columns[4])) = 'AG' then begin
                Stage.Init();
                Stage."SL. No." := Format(RowNo);
                // Preserve the source timestamps, including genuine midnight.
                Stage."Date" := ReadDate(Cell(Excel, RowNo, Columns[1]), RowNo);
                Stage."Name" := Fit(Cell(Excel, RowNo, Columns[2]), MaxStrLen(Stage."Name"), RowNo);
                Stage."Payment Date" := ReadDate(Cell(Excel, RowNo, Columns[3]), RowNo);
                Stage.AG := 'AG';
                if not Evaluate(Stage."Payment Amount", Cell(Excel, RowNo, Columns[5])) then
                    Error('Row %1: invalid PaymentAmount.', RowNo);
                if not Evaluate(PaymentNo, Cell(Excel, RowNo, Columns[6])) then
                    Error('Row %1: invalid PaymentNumber.', RowNo);
                if PaymentNo <= 0 then
                    Error('Row %1: PaymentNumber must be positive.', RowNo);
                Stage."Payment Number" := Format(PaymentNo, 0, 9);
                Stage."Booking Date" := ReadDate(Cell(Excel, RowNo, Columns[7]), RowNo);
                Stage."Record Locator" := UpperCase(Fit(Cell(Excel, RowNo, Columns[8]), 50, RowNo));
                Stage."Source Organisation Code" := UpperCase(Fit(Cell(Excel, RowNo, Columns[9]), 20, RowNo));
                Stage.Sector := Fit(ItineraryCell(Excel, RowNo, Columns[10], Columns[12]), MaxStrLen(Stage.Sector), RowNo);
                Stage."Flight No." := Fit(ItineraryCell(Excel, RowNo, Columns[11], Columns[13]), MaxStrLen(Stage."Flight No."), RowNo);
                if not Evaluate(Stage.PAX, Cell(Excel, RowNo, Columns[15])) then
                    Error('Row %1: invalid PaxCount.', RowNo);
                if Stage.PAX < 0 then
                    Error('Row %1: PaxCount cannot be negative.', RowNo);
                if ItineraryCell(Excel, RowNo, Columns[17], Columns[16]) <> '' then
                    Stage."Travel Date" := ReadDate(ItineraryCell(Excel, RowNo, Columns[17], Columns[16]), RowNo);
                Currency := UpperCase(Cell(Excel, RowNo, Columns[14]));
                if (Stage."Record Locator" = '') or (Stage."Source Organisation Code" = '') or (Currency = '') then
                    Error('Row %1: Vendor, PNR and CurrencyCode are required.', RowNo);
                // The history table has no currency field; the existing module is INR-only.
                if Currency <> 'INR' then
                    Error('Row %1: currency %2 is not supported by the current INR reconciliation table.', RowNo, Currency);
                StageEvent.Reset();
                StageEvent.SetCurrentKey("Source Organisation Code", "Record Locator", "Payment Number");
                StageEvent.SetRange("Source Organisation Code", Stage."Source Organisation Code");
                StageEvent.SetRange("Record Locator", Stage."Record Locator");
                StageEvent.SetRange("Payment Number", Stage."Payment Number");
                if StageEvent.FindFirst() then begin
                    if (StageEvent."Payment Amount" <> Stage."Payment Amount") or (StageEvent."Payment Date" <> Stage."Payment Date") then
                        Error('Row %1: conflicting payment reference inside the RAW report.', RowNo);
                    Duplicates += 1;
                end else begin
                    Stage."RAW Data Captured" := true;
                    Stage."RAW PAX" := Stage.PAX;
                    Stage."RAW Sector" := Stage.Sector;
                    Stage."RAW Flight No." := Stage."Flight No.";
                    Stage."RAW Travel Date" := Stage."Travel Date";
                    Stage."Charge Evidence" := HasMatchingCharge(Excel, RowNo, ChargeCols, Stage."Payment Amount");
                    Stage."Transaction Sequence" := PaymentNo;
                    Stage.Insert(false);
                end;
            end else
                Skipped += 1;
        Excel.DeleteAll();

        // Persist unique source events, then classify complete stored PNR histories.
        // Existing serials are preserved; exact re-import restores raw metadata.
        Target.LockTable();
        Stage.Reset();
        if Stage.FindSet() then
            repeat
                History.Reset();
                History.SetCurrentKey("Source Organisation Code", "Record Locator", "Payment Number");
                History.SetRange("Source Organisation Code", Stage."Source Organisation Code");
                History.SetRange("Record Locator", Stage."Record Locator");
                History.SetRange("Payment Number", Stage."Payment Number");
                if History.FindFirst() then begin
                    if (History.Count() <> 1) or (History."Payment Amount" <> Stage."Payment Amount") or
                       (History."Payment Date" <> Stage."Payment Date") then
                        Error('Conflicting payment reference for vendor %1, PNR %2, payment %3.', Stage."Source Organisation Code", Stage."Record Locator", Stage."Payment Number");
                    if not History."RAW Data Captured" then begin
                        History."RAW Data Captured" := true;
                        History."RAW PAX" := Stage."RAW PAX";
                        History."RAW Sector" := Stage."RAW Sector";
                        History."RAW Flight No." := Stage."RAW Flight No.";
                        History."RAW Travel Date" := Stage."RAW Travel Date";
                        History."Charge Evidence" := Stage."Charge Evidence";
                        History.Modify(false);
                        Updated += 1;
                    end else
                        Duplicates += 1;
                end else begin
                    Target := Stage;
                    Target."SL. No." := '';
                    Target.Insert(true);
                    Imported += 1;
                end;
                if not TouchedVendors.ContainsKey(Stage."Source Organisation Code") then
                    TouchedVendors.Add(Stage."Source Organisation Code", true);
            until Stage.Next() = 0;
        foreach TouchedVendor in TouchedVendors.Keys() do begin
            ReprocessVendor(TouchedVendor);
            RebuildVendorFamilySorting(TouchedVendor);
        end;
        Message('Imported: %1. Existing RAW metadata restored: %2. Duplicate/unchanged source events: %3. Non-AG skipped: %4. Classification and validation updated for affected vendors.', Imported, Updated, Duplicates, Skipped);
    end;

    procedure ReprocessReconciliation()
    var
        H: Record "IndiGo Reconciliation";
        Vendors: Dictionary of [Text, Boolean];
        VendorNo: Text;
    begin
        H.LockTable();
        H.SetRange(AG, 'AG');
        H.SetLoadFields("Source Organisation Code");
        if H.FindSet() then
            repeat
                if not Vendors.ContainsKey(H."Source Organisation Code") then
                    Vendors.Add(H."Source Organisation Code", true);
            until H.Next() = 0;
        foreach VendorNo in Vendors.Keys() do begin
            ReprocessVendor(VendorNo);
            RebuildVendorFamilySorting(VendorNo);
        end;
    end;

    local procedure ReprocessVendor(VendorNo: Text)
    var
        H: Record "IndiGo Reconciliation";
        PairType: Text;
        CurrentPNR: Text[50];
        PaymentNo: Integer;
        InvoiceRate: Decimal;
        InvoicePax: Decimal;
        InvoiceNo: Code[20];
        InvoiceDate: Date;
        InvoiceIssue: Text;
        ResolvedVendorNo: Code[20];
        VendorResolutionIssue: Text;
        Balance: Decimal;
        BookingTotal: Decimal;
        BookingPax: Integer;
        HasFirstPayment: Boolean;
        BalanceKnown: Boolean;
        InvoiceLoaded: Boolean;
        IsNewPNR: Boolean;
        RawPax: Integer;
        RawSector: Text[100];
        RawFlight: Text[20];
        RawTravel: DateTime;
    begin
        // Resolve the source organization once per vendor history, not per transaction.
        ResolveSourceVendor(VendorNo, ResolvedVendorNo, VendorResolutionIssue);
        H.SetRange("Source Organisation Code", VendorNo);
        H.SetRange(AG, 'AG');
        // Normalize the numeric sequence before walking histories (legacy rows too).
        if H.FindSet(true) then
            repeat
                if not Evaluate(PaymentNo, H."Payment Number") then
                    PaymentNo := 0;
                if H."Transaction Sequence" <> PaymentNo then begin
                    H."Transaction Sequence" := PaymentNo;
                    H.Modify(false);
                end;
            until H.Next() = 0;
        H.SetCurrentKey("Source Organisation Code", "Record Locator", "Transaction Sequence", "Payment Date", "SL. No.");
        if H.FindSet(true) then
            repeat
                IsNewPNR := (CurrentPNR <> H."Record Locator") or (CurrentPNR = '');
                if IsNewPNR then begin
                    CurrentPNR := H."Record Locator";
                    Clear(InvoiceRate);
                    Clear(InvoicePax);
                    Clear(InvoiceNo);
                    Clear(InvoiceDate);
                    Clear(InvoiceIssue);
                    Clear(Balance);
                    Clear(BookingTotal);
                    Clear(BookingPax);
                    HasFirstPayment := false;
                    BalanceKnown := false;
                    InvoiceLoaded := false;
                end;
                // Preserve legacy display values once, before clearing calculated columns.
                if not H."RAW Data Captured" and not H."Legacy Snapshot Saved" then begin
                    H."RAW PAX" := H.PAX;
                    H."RAW Sector" := H.Sector;
                    H."RAW Flight No." := H."Flight No.";
                    H."RAW Travel Date" := H."Travel Date";
                    H."Legacy Snapshot Saved" := true;
                end;
                RawPax := H."RAW PAX";
                RawSector := H."RAW Sector";
                RawFlight := H."RAW Flight No.";
                RawTravel := H."RAW Travel Date";
                ClearPurchaseDetails(H);
                Clear(H."Validation Status");
                Clear(H."Matched Invoice No.");
                Clear(H."Purchase Posting Date");
                PaymentNo := H."Transaction Sequence";
                PairType := StoredSplitClassification(H);
                case true of
                    PairType = 'SPLIT': H.Remarks := 'SPLIT';
                    PairType = 'PENDING REVIEW':
                        begin
                            H.Remarks := 'PENDING REVIEW';
                            AddIssue(H, 'Ambiguous split candidate');
                        end;
                    H."Payment Amount" < 0: H.Remarks := 'REFUND';
                    (H."Payment Amount" = 0) or (PaymentNo <= 0):
                        begin
                            H.Remarks := 'PENDING REVIEW';
                            AddIssue(H, 'Invalid payment number or zero amount');
                        end;
                    PaymentNo >= 3: H.Remarks := 'ADDITIONAL CHARGES';
                    else begin
                        if not InvoiceLoaded then begin
                            FindInvoiceRate(CurrentPNR, ResolvedVendorNo, VendorResolutionIssue, InvoiceRate, InvoicePax, InvoiceNo, InvoiceDate, InvoiceIssue);
                            InvoiceLoaded := true;
                        end;
                        H."Matched Invoice No." := InvoiceNo;
                        H."Purchase Posting Date" := InvoiceDate;
                        if (InvoiceDate <> 0D) and (InvoiceDate > DT2Date(H."Payment Date")) then
                            AddIssue(H, 'Invoice posted after payment date');
                        if InvoiceIssue <> '' then
                            AddIssue(H, InvoiceIssue);
                        if PaymentNo = 1 then begin
                            H.Remarks := 'PURCHASE';
                            HasFirstPayment := true;
                            H.Sector := RawSector;
                            H."Flight No." := RawFlight;
                            H."Travel Date" := RawTravel;
                            BookingPax := RawPax;
                            // Old V5 rows may have lost their original RAW PAX.
                            if not H."RAW Data Captured" and (BookingPax <= 0) and
                               (InvoicePax > 0) and (InvoicePax = Round(InvoicePax, 1)) then begin
                                BookingPax := InvoicePax;
                                AddIssue(H, 'Legacy PAX from invoice; re-import RAW to verify');
                            end;
                            H.PAX := BookingPax;
                            H.Rate := InvoiceRate;
                            if BookingPax <= 0 then
                                AddIssue(H, 'RAW PAX missing or invalid');
                            if (InvoicePax > 0) and (BookingPax > 0) and (InvoicePax <> BookingPax) then
                                AddIssue(H, 'RAW PAX differs from invoice quantity');
                            BalanceKnown := (InvoiceIssue = '') and (BookingPax > 0);
                            if BalanceKnown then begin
                                BookingTotal := Round(BookingPax * InvoiceRate, 0.01);
                                Balance := BookingTotal - H."Payment Amount";
                                H.Total := BookingTotal;
                                H."Temp Cr." := Balance;
                                if Balance < 0 then
                                    AddIssue(H, 'Initial payment exceeds booking total');
                            end;
                        end else begin
                            H.Remarks := 'REPAYMENT';
                            // Payment 2 defaults to repayment; explicit charges may override
                            // only when a known balance cannot accommodate the payment.
                            if H."Charge Evidence" and BalanceKnown and
                               ((Balance <= 0) or (H."Payment Amount" > Balance)) then
                                H.Remarks := 'ADDITIONAL CHARGES'
                            else begin
                                if not HasFirstPayment then
                                    AddIssue(H, 'Previous purchase payment missing');
                                if not BalanceKnown then
                                    AddIssue(H, 'Outstanding not verified')
                                else
                                    if (Balance <= 0) or (H."Payment Amount" > Balance) then begin
                                        AddIssue(H, 'Payment exceeds outstanding; verify allocation');
                                        BalanceKnown := false;
                                    end else begin
                                        Balance -= H."Payment Amount";
                                        if Balance <> 0 then begin
                                            H.PAX := BookingPax;
                                            H.Rate := InvoiceRate;
                                            H.Total := BookingTotal;
                                            H."Temp Cr." := Balance;
                                            H.Sector := RawSector;
                                            H."Flight No." := RawFlight;
                                            H."Travel Date" := RawTravel;
                                        end;
                                    end;
                            end;
                        end;
                    end;
                end;
                if not H."RAW Data Captured" then
                    if (H.Remarks = 'PURCHASE') or (H.Remarks = 'REPAYMENT') then
                        AddIssue(H, 'Legacy row: re-import original RAW to restore source fields');
                if H."Validation Status" = '' then
                    H."Validation Status" := 'OK';
                H.Modify(false);
            until H.Next() = 0;
    end;

    local procedure AddIssue(var Entry: Record "IndiGo Reconciliation"; Issue: Text)
    begin
        if Entry."Validation Status" = '' then
            Entry."Validation Status" := CopyStr(Issue, 1, MaxStrLen(Entry."Validation Status"))
        else
            Entry."Validation Status" := CopyStr(Entry."Validation Status" + '; ' + Issue, 1, MaxStrLen(Entry."Validation Status"));
    end;

    local procedure ResolveSourceVendor(SourceCode: Text; var ResolvedVendorNo: Code[20]; var Issue: Text)
    var
        Vendor: Record Vendor;
        SearchCode: Text;
    begin
        Clear(ResolvedVendorNo);
        Clear(Issue);
        SearchCode := UpperCase(DelChr(SourceCode, '<>', ' '));
        if SearchCode = '' then begin
            Issue := 'Source organization code is blank';
            exit;
        end;

        // Literal, case-insensitive substring matching. No posting group restriction.
        // Use a database name filter for ordinary alphanumeric organization codes.
        // For special characters, use literal StrPos only to avoid AL filter operators.
        Vendor.SetLoadFields(Name);
        if DelChr(SearchCode, '=', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789') = '' then
            Vendor.SetFilter(Name, '@*' + SearchCode + '*');
        if Vendor.FindSet() then
            repeat
                if StrPos(UpperCase(Vendor.Name), SearchCode) > 0 then begin
                    if ResolvedVendorNo <> '' then begin
                        Clear(ResolvedVendorNo);
                        Issue := 'Multiple vendor names match source organization code';
                        exit;
                    end;
                    ResolvedVendorNo := Vendor."No.";
                end;
            until Vendor.Next() = 0;
        if ResolvedVendorNo = '' then
            Issue := 'Vendor name not found for source organization code';
    end;

    local procedure FindInvoiceRate(PNR: Text; ResolvedVendorNo: Code[20]; VendorResolutionIssue: Text; var Rate: Decimal; var InvoicePax: Decimal; var InvoiceNo: Code[20]; var PostingDate: Date; var Issue: Text)
    var
        Matches: Integer;
    begin
        Clear(Rate);
        Clear(InvoicePax);
        Clear(InvoiceNo);
        Clear(PostingDate);
        Clear(Issue);
        if (PNR = '') or (StrLen(PNR) > 20) then begin
            Issue := 'PNR is blank or exceeds posted invoice field length';
            exit;
        end;

        // PNR is the primary lookup; a single normal purchase line needs no vendor filter.
        Matches := ReadNormalPurchaseLine(PNR, '', Rate, InvoicePax, InvoiceNo, PostingDate);
        if Matches > 1 then begin
            // Resolve ambiguity only using a uniquely identified vendor.
            if ResolvedVendorNo = '' then begin
                Issue := 'Multiple matching normal purchase lines; ' + VendorResolutionIssue;
                exit;
            end;
            Matches := ReadNormalPurchaseLine(PNR, ResolvedVendorNo, Rate, InvoicePax, InvoiceNo, PostingDate);
            if Matches = 0 then begin
                Issue := 'Multiple PNR lines; no line matches resolved vendor';
                exit;
            end;
        end;
        if Matches = 0 then
            Issue := 'Purchase Invoice Not Found'
        else
            if Matches > 1 then
                Issue := 'Multiple matching normal purchase lines; verify invoice'
            else
                if Rate <= 0 then begin
                    Clear(Rate);
                    Issue := 'Invalid posted purchase rate';
                end;
    end;

    local procedure ReadNormalPurchaseLine(PNR: Text; VendorNo: Code[20]; var Rate: Decimal; var InvoicePax: Decimal; var InvoiceNo: Code[20]; var PostingDate: Date): Integer
    var
        L: Record "Purch. Inv. Line";
        H: Record "Purch. Inv. Header";
        Matches: Integer;
    begin
        Clear(Rate);
        Clear(InvoicePax);
        Clear(InvoiceNo);
        Clear(PostingDate);
        L.SetCurrentKey(Type, "No.", "Buy-from Vendor No.");
        L.SetRange(Type, L.Type::Item);
        L.SetRange("No.", PNR);
        if VendorNo <> '' then
            L.SetRange("Buy-from Vendor No.", VendorNo);
        L.SetLoadFields(Quantity, "Direct Unit Cost", "Document No.", "Buy-from Vendor No.");
        H.SetLoadFields("Purchase Type", "Buy-from Vendor No.", "Posting Date");
        if L.FindSet() then
            repeat
                if H.Get(L."Document No.") then
                    if (H."Purchase Type" = H."Purchase Type"::"Normal Purchase") and
                       (H."Buy-from Vendor No." = L."Buy-from Vendor No.") then begin
                        Matches += 1;
                        if Matches > 1 then begin
                            Clear(Rate);
                            Clear(InvoicePax);
                            Clear(InvoiceNo);
                            Clear(PostingDate);
                            exit(Matches);
                        end;
                        Rate := L."Direct Unit Cost";
                        InvoicePax := L.Quantity;
                        InvoiceNo := H."No.";
                        PostingDate := H."Posting Date";
                    end;
            until L.Next() = 0;
        exit(Matches);
    end;

    local procedure StoredSplitClassification(Entry: Record "IndiGo Reconciliation"): Text
    var
        Opposite: Record "IndiGo Reconciliation";
        Reverse: Record "IndiGo Reconciliation";
        Child: Record "IndiGo Reconciliation";
        Parent: Record "IndiGo Reconciliation";
        Matches: Integer;
    begin
        if Entry."Payment Amount" = 0 then
            exit('');
        Matches := FindStoredOpposite(Entry, Opposite);
        if Matches = 0 then begin
            if Entry.Remarks = 'SPLIT' then
                exit('PENDING REVIEW');
            exit('');
        end;
        if Matches <> 1 then
            exit('PENDING REVIEW');
        if FindStoredOpposite(Opposite, Reverse) <> 1 then
            exit('PENDING REVIEW');
        if Reverse."SL. No." <> Entry."SL. No." then
            exit('PENDING REVIEW');
        if Entry."Payment Amount" > 0 then begin
            Child := Entry;
            Parent := Opposite;
        end else begin
            Child := Opposite;
            Parent := Entry;
        end;
        if (Child."Payment Number" <> '1') or
           (Child."Booking Date" <> Child."Payment Date") or
           (Parent."Booking Date" > Parent."Payment Date") then
            exit('PENDING REVIEW');
        exit('SPLIT');
    end;

    // Rebuild only vendors touched by the import; the manual action covers legacy rows.
    procedure RebuildAllFamilySorting()
    var
        H: Record "IndiGo Reconciliation";
        Vendors: Dictionary of [Text, Boolean];
        VendorNo: Text;
    begin
        H.LockTable();
        H.SetLoadFields("Source Organisation Code");
        if H.FindSet() then
            repeat
                if not Vendors.ContainsKey(H."Source Organisation Code") then
                    Vendors.Add(H."Source Organisation Code", true);
            until H.Next() = 0;
        foreach VendorNo in Vendors.Keys() do
            RebuildVendorFamilySorting(VendorNo);
    end;

    local procedure RebuildVendorFamilySorting(VendorNo: Text)
    var
        H: Record "IndiGo Reconciliation";
        Child: Record "IndiGo Reconciliation";
        Opposite: Record "IndiGo Reconciliation";
        Reverse: Record "IndiGo Reconciliation";
        Parents: Dictionary of [Text, Text];
        Ambiguous: Dictionary of [Text, Boolean];
        Roots: Dictionary of [Text, Text];
        Depths: Dictionary of [Text, Integer];
        PNR: Text;
        ParentPNR: Text;
        RootPNR: Text;
        OldParent: Text;
        Depth: Integer;
        PaymentSeq: Integer;
    begin
        // Reconstruct links from persisted SPLIT rows, including prior imports.
        // Never infer a relationship from a refund or an unclassified payment.
        Child.SetCurrentKey("Source Organisation Code", "Payment Date", "Payment Amount");
        Child.SetRange("Source Organisation Code", VendorNo);
        Child.SetRange(Remarks, 'SPLIT');
        Child.SetRange("Payment Number", '1');
        Child.SetFilter("Payment Amount", '>0');
        if Child.FindSet() then
            repeat
                if (Child."Record Locator" <> '') and (Child."Booking Date" = Child."Payment Date") then
                    if FindStoredOpposite(Child, Opposite) = 1 then
                        if (Opposite.Remarks = 'SPLIT') and (Opposite."Record Locator" <> '') and
                           (Opposite."Booking Date" <= Opposite."Payment Date") then
                            if FindStoredOpposite(Opposite, Reverse) = 1 then
                                if Reverse."SL. No." = Child."SL. No." then begin
                                    PNR := Child."Record Locator";
                                    ParentPNR := Opposite."Record Locator";
                                    if Parents.Get(PNR, OldParent) then begin
                                        if (OldParent <> ParentPNR) and not Ambiguous.ContainsKey(PNR) then
                                            Ambiguous.Add(PNR, true);
                                    end else
                                        Parents.Add(PNR, ParentPNR);
                                end;
            until Child.Next() = 0;

        H.SetCurrentKey("Source Organisation Code", "Record Locator", "Payment Date", "Payment Number");
        H.SetRange("Source Organisation Code", VendorNo);
        if H.FindSet(true) then
            repeat
                PNR := H."Record Locator";
                Clear(ParentPNR);
                if not Roots.Get(PNR, RootPNR) then begin
                    ResolveFamily(PNR, Parents, Ambiguous, RootPNR, Depth);
                    Roots.Add(PNR, RootPNR);
                    Depths.Add(PNR, Depth);
                end else
                    Depth := Depths.Get(PNR);
                if Depth > 0 then
                    Parents.Get(PNR, ParentPNR);
                if not Evaluate(PaymentSeq, H."Payment Number") then
                    PaymentSeq := 2147483647;
                if PaymentSeq <= 0 then
                    PaymentSeq := 2147483647;
                if (H."Root PNR" <> RootPNR) or (H."Parent PNR" <> ParentPNR) or
                   (H."Group Sequence" <> Depth) or (H."Transaction Sequence" <> PaymentSeq) then begin
                    H."Root PNR" := CopyStr(RootPNR, 1, MaxStrLen(H."Root PNR"));
                    H."Parent PNR" := CopyStr(ParentPNR, 1, MaxStrLen(H."Parent PNR"));
                    H."Group Sequence" := Depth;
                    H."Transaction Sequence" := PaymentSeq;
                    H.Modify(false);
                end;
            until H.Next() = 0;
    end;

    local procedure FindStoredOpposite(Entry: Record "IndiGo Reconciliation"; var Opposite: Record "IndiGo Reconciliation"): Integer
    var
        Candidate: Record "IndiGo Reconciliation";
        Matches: Integer;
    begin
        Candidate.SetCurrentKey("Source Organisation Code", "Payment Date", "Payment Amount");
        Candidate.SetRange("Source Organisation Code", Entry."Source Organisation Code");
        Candidate.SetRange(AG, 'AG');
        Candidate.SetRange("Payment Date", Entry."Payment Date");
        Candidate.SetRange("Payment Amount", -Entry."Payment Amount");
        Candidate.SetFilter("Record Locator", '<>%1', Entry."Record Locator");
        if Candidate.FindSet() then
            repeat
                Matches += 1;
                Opposite := Candidate;
                if Matches > 1 then
                    exit(Matches);
            until Candidate.Next() = 0;
        exit(Matches);
    end;

    local procedure ResolveFamily(PNR: Text; var Parents: Dictionary of [Text, Text]; var Ambiguous: Dictionary of [Text, Boolean]; var RootPNR: Text; var Depth: Integer)
    var
        Seen: Dictionary of [Text, Boolean];
        Node: Text;
        ParentNode: Text;
    begin
        Node := PNR;
        Depth := 0;
        // Iterative traversal prevents recursion and detects circular relationships.
        repeat
            if Seen.ContainsKey(Node) or Ambiguous.ContainsKey(Node) then begin
                RootPNR := PNR;
                Depth := 0;
                exit;
            end;
            Seen.Add(Node, true);
            if not Parents.Get(Node, ParentNode) then begin
                RootPNR := Node;
                exit;
            end;
            Node := ParentNode;
            Depth += 1;
        until false;
    end;

    local procedure HasMatchingCharge(var Excel: Record "Excel Buffer" temporary; RowNo: Integer; var ChargeCols: array[5] of Integer; PaymentAmount: Decimal): Boolean
    var
        I: Integer;
        Amount: Decimal;
        Sum: Decimal;
        Value: Text;
    begin
        if PaymentAmount <= 0 then
            exit(false);
        for I := 1 to ArrayLen(ChargeCols) do
            if ChargeCols[I] > 0 then begin
                Value := Cell(Excel, RowNo, ChargeCols[I]);
                if Value <> '' then begin
                    if not Evaluate(Amount, Value) then
                        Error('Row %1: invalid charge amount %2.', RowNo, Value);
                    if Amount > 0 then
                        Sum += Amount;
                end;
            end;
        exit((Sum > 0) and (Round(Sum, 0.01) = Round(PaymentAmount, 0.01)));
    end;

    local procedure ItineraryCell(var Excel: Record "Excel Buffer" temporary; RowNo: Integer; PreferredCol: Integer; FallbackCol: Integer): Text
    var
        Value: Text;
    begin
        if PreferredCol > 0 then
            Value := Cell(Excel, RowNo, PreferredCol);
        if ((Value = '') or (Value = '0')) and (FallbackCol > 0) then
            Value := Cell(Excel, RowNo, FallbackCol);
        if Value = '0' then
            Clear(Value);
        exit(Value);
    end;

    local procedure ClearPurchaseDetails(var Entry: Record "IndiGo Reconciliation")
    begin
        Clear(Entry.Sector);
        Clear(Entry."Flight No.");
        Clear(Entry."Travel Date");
        Clear(Entry.PAX);
        Clear(Entry.Rate);
        Clear(Entry.Total);
        Clear(Entry."Temp Cr.");
    end;

    // Identify the RAW worksheet by its headers, not by its name or position.
    local procedure ReadTransactionWorksheet(var SourceStream: InStream; var Excel: Record "Excel Buffer" temporary)
    var
        WorkbookBlob: Codeunit "Temp Blob";
        Sheets: Record "Name/Value Buffer" temporary;
        WorkbookOut: OutStream;
        WorkbookIn: InStream;
        SelectedSheet: Text;
        MatchCount: Integer;
    begin
        WorkbookBlob.CreateOutStream(WorkbookOut);
        CopyStream(WorkbookOut, SourceStream);
        WorkbookBlob.CreateInStream(WorkbookIn);
        if not Excel.GetSheetsNameListFromStream(WorkbookIn, Sheets) then
            Error('No worksheets were found in the uploaded Excel file.');

        // Read a single-sheet workbook only once.
        if Sheets.Count() = 1 then begin
            Sheets.FindFirst();
            ReadWorksheet(WorkbookBlob, Sheets.Value, Excel);
            if not HasTransactionHeaders(Excel) then
                Error('Worksheet %1 does not contain the required RAW transaction headers.', Sheets.Value);
            exit;
        end;

        // Check all worksheets before importing any records. Auxiliary reports
        // (such as DividePNRReport) cannot pass the transaction header check.
        if Sheets.FindSet() then
            repeat
                ReadWorksheet(WorkbookBlob, Sheets.Value, Excel);
                if HasTransactionHeaders(Excel) then begin
                    MatchCount += 1;
                    SelectedSheet := Sheets.Value;
                end;
            until Sheets.Next() = 0;

        if MatchCount = 0 then
            Error('No RAW transaction worksheet was found. Check the required transaction and itinerary headers; the worksheet name can be anything.');
        if MatchCount > 1 then
            Error('More than one RAW transaction worksheet was found. Keep one transaction worksheet per import file to avoid importing the wrong data.');

        ReadWorksheet(WorkbookBlob, SelectedSheet, Excel);
    end;

    local procedure ReadWorksheet(var WorkbookBlob: Codeunit "Temp Blob"; SheetName: Text; var Excel: Record "Excel Buffer" temporary)
    var
        WorkbookIn: InStream;
        OpenError: Text;
    begin
        Excel.Reset();
        Excel.DeleteAll();
        WorkbookBlob.CreateInStream(WorkbookIn);
        OpenError := Excel.OpenBookStream(WorkbookIn, SheetName);
        if OpenError <> '' then
            Error('Unable to read worksheet %1: %2', SheetName, OpenError);
        Excel.ReadSheet();
        Excel.CloseBook();
        Excel.Reset();
    end;

    local procedure HasTransactionHeaders(var Excel: Record "Excel Buffer" temporary): Boolean
    var
        RequiredHeaders: List of [Text];
        HeaderCounts: Dictionary of [Text, Integer];
        HeaderName: Text;
        Occurrences: Integer;
    begin
        RequiredHeaders.Add('TRANSACTION DATE');
        RequiredHeaders.Add('NAME');
        RequiredHeaders.Add('PAYMENTDTM');
        RequiredHeaders.Add('PAYMENTMETHODCODE');
        RequiredHeaders.Add('PAYMENTAMOUNT');
        RequiredHeaders.Add('PAYMENTNUMBER');
        RequiredHeaders.Add('BOOKINGDATE');
        RequiredHeaders.Add('RECORDLOCATOR');
        RequiredHeaders.Add('SOURCEORGANIZATIONCODE');
        RequiredHeaders.Add('CURRENCYCODE');
        RequiredHeaders.Add('PAXCOUNT');

        Excel.Reset();
        Excel.SetRange("Row No.", 1);
        if Excel.FindSet() then
            repeat
                HeaderName := UpperCase(DelChr(Excel."Cell Value as Text", '<>', ' '));
                if HeaderName <> '' then
                    if HeaderCounts.Get(HeaderName, Occurrences) then
                        HeaderCounts.Set(HeaderName, Occurrences + 1)
                    else
                        HeaderCounts.Add(HeaderName, 1);
            until Excel.Next() = 0;
        Excel.Reset();

        foreach HeaderName in RequiredHeaders do begin
            if not HeaderCounts.Get(HeaderName, Occurrences) then
                exit(false);
            if Occurrences <> 1 then
                exit(false);
        end;
        exit(HeaderCounts.ContainsKey('REC SECTOR') or HeaderCounts.ContainsKey('FIRST LEG'));
    end;

    local procedure Header(var Excel: Record "Excel Buffer" temporary; Name: Text): Integer
    begin
        exit(FindHeader(Excel, Name, true));
    end;

    local procedure FindHeader(var Excel: Record "Excel Buffer" temporary; Name: Text; Required: Boolean): Integer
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
        if Required and (Result = 0) then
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
