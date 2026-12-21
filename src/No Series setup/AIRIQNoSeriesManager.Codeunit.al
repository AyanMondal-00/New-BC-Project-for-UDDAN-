codeunit 50739 "AIRIQ Dynamic No Series"
{
    // All number allocation uses standard BC No. Series, never FindLast()+1.
    // Missing mapping is a deliberate setup error; no hidden hardcoded fallback.
    procedure GetSeriesCode(ModuleCode: Code[50]): Code[20]
    var
        Mapping: Record "AIRIQ No Series Mapping";
        Series: Record "No. Series";
    begin
        if not Mapping.Get(ModuleCode) then
            Error('AIRIQ No. Series mapping for %1 is missing. Open AIRIQ No Series Setup and initialize mappings.', ModuleCode);
        Mapping.TestField("Active No. Series");
        Series.Get(Mapping."Active No. Series");
        Series.TestField("Default Nos.", true);
        exit(Mapping."Active No. Series");
    end;

    procedure GetNextNo(ModuleCode: Code[50]): Code[20]
    var
        Mapping: Record "AIRIQ No Series Mapping";
        NoSeries: Codeunit "No. Series";
        Number: Code[20];
        Candidate: Code[20];
        ParsedNumber: Integer;
        OldSeriesCode: Code[20];
        CurrentSeriesCode: Code[20];
    begin
        // Lock the mapping row before reading it, serializing switches for
        // users inserting into the same AIRIQ module simultaneously.
        Mapping.LockTable();
        if not Mapping.Get(ModuleCode) then
            Error('AIRIQ No. Series mapping for %1 is missing.', ModuleCode);
        CurrentSeriesCode := GetSeriesCode(ModuleCode);

        // Fail closed: no rollover merely because GetNextNo raises an error.
        // Only an explicitly configured, independently verified exhausted
        // active series is eligible for rollover.
        if Mapping."Auto Rollover" and IsSeriesExhausted(CurrentSeriesCode, WorkDate()) then begin
            Mapping.TestField("Next No. Series");
            if Mapping."Next No. Series" = CurrentSeriesCode then
                Error('Next series must differ from active series for %1.', ModuleCode);

            // Validate and preview the successor before changing the mapping.
            ValidateSuccessor(Mapping, NoSeries, Candidate);
            OldSeriesCode := CurrentSeriesCode;
            CurrentSeriesCode := Mapping."Next No. Series";
            Mapping.Validate("Active No. Series", CurrentSeriesCode);
            Mapping."Next No. Series" := '';
            Mapping.Modify(true);

            // Create the log within the calling transaction: no COMMIT.
            // If a later operation fails, the mapping/log roll back together.
            LogSwitch(ModuleCode, OldSeriesCode, CurrentSeriesCode, 'AUTO-EXHAUSTED');
        end;

        // Use BC's standard atomic allocator; never FindLast()+1.
        Number := NoSeries.GetNextNo(CurrentSeriesCode, WorkDate());
        if Mapping."Numeric Only" then begin
            if not Evaluate(ParsedNumber, Number) then
                Error('AIRIQ module %1 requires numeric serial numbers. Series returned %2.', ModuleCode, Number);
            if ParsedNumber <= 0 then
                Error('AIRIQ module %1 requires positive numeric serial numbers.', ModuleCode);
        end;
        exit(Number);
    end;

    local procedure ValidateSuccessor(Mapping: Record "AIRIQ No Series Mapping"; var NoSeries: Codeunit "No. Series"; var Candidate: Code[20])
    var
        Series: Record "No. Series";
        Line: Record "No. Series Line";
        ParsedNumber: Integer;
    begin
        if not Series.Get(Mapping."Next No. Series") then
            Error('Next series %1 does not exist.', Mapping."Next No. Series");
        Series.TestField("Default Nos.", true);
        if not NoSeries.GetNoSeriesLine(Line, Mapping."Next No. Series", WorkDate(), true) then
            Error('Next series %1 has no usable line on %2.', Mapping."Next No. Series", WorkDate());
        if IsSeriesExhausted(Mapping."Next No. Series", WorkDate()) then
            Error('Next series %1 is already exhausted.', Mapping."Next No. Series");
        Candidate := NoSeries.PeekNextNo(Mapping."Next No. Series", WorkDate());
        if Candidate = '' then
            Error('Next series %1 returned a blank number.', Mapping."Next No. Series");
        if Mapping."Numeric Only" then begin
            if not Evaluate(ParsedNumber, Candidate) then
                Error('Next series %1 must generate numeric Integer values; found %2.', Mapping."Next No. Series", Candidate);
            if ParsedNumber <= 0 then
                Error('Next series %1 must generate positive Integer values.', Mapping."Next No. Series");
        end;
    end;

    local procedure IsSeriesExhausted(SeriesCode: Code[20]; UsageDate: Date): Boolean
    var
        NoSeries: Codeunit "No. Series";
        CurrentLine: Record "No. Series Line";
        AllLines: Record "No. Series Line";
        LatestLine: Record "No. Series Line";
        HasEligibleLine: Boolean;
    begin
        // First use BC's date-aware selection. An open, usable line wins.
        if NoSeries.GetNoSeriesLine(CurrentLine, SeriesCode, UsageDate, true) then
            exit(IsLineAtEnd(CurrentLine));

        // BC may not select a closed/exhausted line. Locate the latest
        // date-eligible line for a strictly bounded exhaustion check.
        AllLines.SetRange("Series Code", SeriesCode);
        if AllLines.FindSet() then
            repeat
                if (AllLines."Starting Date" = 0D) or
                   (AllLines."Starting Date" <= UsageDate) then
                    if (not HasEligibleLine) or
                       (AllLines."Starting Date" > LatestLine."Starting Date") or
                       ((AllLines."Starting Date" = LatestLine."Starting Date") and
                        (AllLines."Line No." > LatestLine."Line No.")) then begin
                        LatestLine := AllLines;
                        HasEligibleLine := true;
                    end;
            until AllLines.Next() = 0;

        if not HasEligibleLine then
            exit(false);

        exit(IsLineAtEnd(LatestLine));
    end;

    local procedure IsLineAtEnd(var SeriesLine: Record "No. Series Line"): Boolean
    var
        NoSeries: Codeunit "No. Series";
        ActualLastUsed: Code[20];
    begin
        if SeriesLine."Ending No." = '' then
            exit(false);

        // Important for the Sequence implementation: the current value
        // may be held by the BC sequence rather than the line record.
        ActualLastUsed := NoSeries.GetLastNoUsed(SeriesLine);
        if ActualLastUsed = '' then
            exit(false);

        exit(ActualLastUsed = SeriesLine."Ending No.");
    end;

    local procedure LogSwitch(ModuleCode: Code[50]; PreviousCode: Code[20]; NewCode: Code[20]; Reason: Code[30])
    var
        LogEntry: Record "AIRIQ No Series Switch Log";
    begin
        LogEntry.Init();
        LogEntry."Module Code" := ModuleCode;
        LogEntry."Previous No. Series" := PreviousCode;
        LogEntry."New No. Series" := NewCode;
        LogEntry."Switch Reason" := Reason;
        LogEntry."Changed At" := CurrentDateTime();
        LogEntry."Changed By" := CopyStr(UserId(), 1, MaxStrLen(LogEntry."Changed By"));
        LogEntry.Insert(true);
    end;

    procedure ActivateNextSeries(var Mapping: Record "AIRIQ No Series Mapping")
    var
        Series: Record "No. Series";
        OldSeriesCode: Code[20];
    begin
        Mapping.LockTable();
        Mapping.Get(Mapping."Module Code");
        Mapping.TestField("Next No. Series");
        if Mapping."Active No. Series" = Mapping."Next No. Series" then
            Error('Next No. Series cannot be the active series.');
        Series.Get(Mapping."Next No. Series");
        Series.TestField("Default Nos.", true);
        OldSeriesCode := Mapping."Active No. Series";
        Mapping.Validate("Active No. Series", Mapping."Next No. Series");
        Mapping."Next No. Series" := '';
        Mapping.Modify(true);
        LogSwitch(Mapping."Module Code", OldSeriesCode, Mapping."Active No. Series", 'MANUAL-ACTIVATION');
    end;

    procedure InitializeMappings()
    var
        PurchSetup: Record "Purchases & Payables Setup";
        SalesSetup: Record "Sales & Receivables Setup";
    begin
        PurchSetup.Get();
        SalesSetup.Get();
        AddIfMissing('OWN-SALES-STAGING', 'Normal Sales staging', 'AIR-IQ-OS', false);
        AddIfMissing('API-SALES-STAGING', 'API Sales staging', 'API-SALES', false);
        AddIfMissing('TP-SALES-STAGING', 'Third Party Sales staging', 'TP-SALES', false);
        AddIfMissing('SAMPLE-PURCHASE', 'Sample Purchase staging', 'AIR-IQ-SP', false);
        AddIfMissing('API-SAMPLE-PURCHASE', 'API Sample Purchase staging', 'API-SP', false);
        AddIfMissing('TP-SAMPLE-PURCHASE', 'Third Party Sample Purchase staging', 'TP-P', false);
        AddIfMissing('NORMAL-SALES-RETURN', 'Normal Sales Return staging', 'N-SR', true);
        AddIfMissing('TP-SALES-RETURN', 'Third Party Sales Return staging', 'TP-SR', false);
        AddIfMissing('API-SALES-RETURN', 'API Sales Return staging', 'API-SALES-RETURN', false);
        AddIfMissing('NORMAL-PURCHASE-RETURN', 'Purchase Return staging', 'N-PR', true);
        AddIfMissing('TP-PURCHASE-RETURN', 'Third Party Purchase Return staging', 'TP-PR', true);
        AddIfMissing('API-PURCHASE-RETURN', 'API Purchase Return staging', 'API-PR', false);
        AddIfMissing('OWN-SALES-INVOICE', 'Own Sales Invoice creation', 'AIR-IQ-OSI', false);
        AddIfMissing('API-SALES-INVOICE', 'API Sales Invoice creation', 'API-SLI', false);
        AddIfMissing('TP-SALES-INVOICE', 'Third Party Sales Invoice creation', 'THIRD-PARTY', false);
        AddIfMissing('API-SALES-CREDIT-MEMO', 'API Return Credit Memo', 'API-SR-CM', false);

        // Sales: initialize only missing mappings from the company standard setup.
        AddIfMissingConfigured('OWN-SALES-POSTED-INVOICE', 'Normal Posted Sales Invoice', SalesSetup."Posted Invoice Nos.");
        AddIfMissingConfigured('OWN-SALES-POSTED-CM', 'Normal Posted Sales Credit Memo', SalesSetup."Posted Credit Memo Nos.");
        AddIfMissingConfigured('OWN-SALES-CREDIT-MEMO', 'Normal Sales Credit Memo', SalesSetup."Credit Memo Nos.");
        AddIfMissingConfigured('API-SALES-POSTED-INVOICE', 'API Posted Sales Invoice', SalesSetup."Posted Invoice Nos.");
        AddIfMissingConfigured('API-SALES-POSTED-CM', 'API Posted Sales Credit Memo', SalesSetup."Posted Credit Memo Nos.");
        AddIfMissingConfigured('TP-SALES-POSTED-INVOICE', 'Third Party Posted Sales Invoice', SalesSetup."Posted Invoice Nos.");
        AddIfMissingConfigured('TP-SALES-POSTED-CM', 'Third Party Posted Sales Credit Memo', SalesSetup."Posted Credit Memo Nos.");
        AddIfMissingConfigured('TP-SALES-CREDIT-MEMO', 'Third Party Sales Credit Memo', SalesSetup."Credit Memo Nos.");
        AddIfMissing('COMMISSION-PLB', 'PLB Statement', 'PLB', false);
        AddIfMissing('COMMISSION-MLB', 'MLB Statement', 'MLB', false);
        AddIfMissing('COMMISSION-ANNUAL-PLB', 'Annual PLB Statement', 'ANNUAL-PLB', false);
        AddIfMissing('COMMISSION-TARGET-INC', 'Target Incentive Statement', 'TARGET-INC', false);
        AddIfMissing('COMMISSION-CASHBACK', 'Cashback Statement', 'CASHBACK', false);
        AddIfMissing('COMMISSION-CMF-TFEE', 'CMF / TFEE Statement', 'CMF-TFEE', false);
        AddIfMissing('COMMISSION-DEPOSIT-INC', 'Deposit Incentive Statement', 'DEPOSIT-INC', false);
        AddIfMissing('OWN-SALES-PASSENGER', 'Own Sales Passenger', 'PAX-OS', false);
        AddIfMissing('API-SALES-PASSENGER', 'Api Sales Passenger', 'PAX-API', false);
        AddIfMissing('TP-SALES-PASSENGER', 'Tp Sales Passenger', 'PAX-TP', false);
        AddIfMissing('OWN-RETURN-PASSENGER', 'Own Return Passenger', 'PAX-SR', false);
        AddIfMissing('API-RETURN-PASSENGER', 'Api Return Passenger', 'PAX-ASR', false);
        AddIfMissing('TP-RETURN-PASSENGER', 'Tp Return Passenger', 'PAX-TSR', false);
        AddIfMissing('INVENTORY-PASSENGER', 'Inventory Passenger', 'PAX-INV', false);
        AddIfMissing('COST-REVISION', 'Cost Revision history', 'CR', false);
        AddIfMissing('AIRLINE-INVENTORY-DUE', 'Airline Inventory Payment Due', 'AIR-LIN-INV-DUE', false);
        AddIfMissing('INDIGO-RECON-SPLIT','IndiGo Reconciliation & Split','INDIGO-RECON-SPLIT', false);
                     
                                        
        // Purchase: initialize mapping once from each company's standard BC setup.
        // User can then choose independent series for every purpose.
        AddIfMissingConfigured('NORMAL-PURCHASE-INVOICE', 'Normal Purchase Invoice', PurchSetup."Invoice Nos.");
        AddIfMissingConfigured('API-PURCHASE-INVOICE', 'API Purchase Invoice', PurchSetup."Invoice Nos.");
        AddIfMissingConfigured('TP-PURCHASE-INVOICE', 'Third Party Purchase Invoice', PurchSetup."Invoice Nos.");
        AddIfMissingConfigured('NORMAL-PURCHASE-POSTED-INVOICE', 'Normal Posted Purchase Invoice', PurchSetup."Posted Invoice Nos.");
        AddIfMissingConfigured('API-PURCHASE-POSTED-INVOICE', 'API Posted Purchase Invoice', PurchSetup."Posted Invoice Nos.");
        AddIfMissingConfigured('TP-PURCHASE-POSTED-INVOICE', 'Third Party Posted Purchase Invoice', PurchSetup."Posted Invoice Nos.");
        AddIfMissingConfigured('NORMAL-PURCHASE-CREDIT-MEMO', 'Normal Purchase Credit Memo', 'AIRIQ-AQPR');
        AddIfMissingConfigured('TP-PURCHASE-CREDIT-MEMO', 'Third Party Purchase Credit Memo', 'AIRIQ-AQPR');
        // No API Purchase Credit Memo creation worker exists in this ZIP.
        // Reserve mapping for future implementation, but do not claim it is connected.
        AddIfMissingConfigured('API-PURCHASE-CREDIT-MEMO', 'API Purchase Credit Memo (future)', PurchSetup."Credit Memo Nos.");
        AddIfMissingConfigured('NORMAL-PURCHASE-POSTED-CM', 'Normal Posted Purchase Credit Memo', PurchSetup."Posted Credit Memo Nos.");
        AddIfMissingConfigured('TP-PURCHASE-POSTED-CM', 'TP Posted Purchase Credit Memo', PurchSetup."Posted Credit Memo Nos.");
        AddIfMissingConfigured('API-PURCHASE-POSTED-CM', 'API Posted Purchase Credit Memo (future)', PurchSetup."Posted Credit Memo Nos.");
        // AIRIQ-AQPR uses a custom No. Series - Single implementation.
        // It is NOT initialized here until its special compatibility rules are redesigned.
    end;

    local procedure AddIfMissingConfigured(ModuleCode: Code[50]; ModuleDescription: Text[100]; SeriesCode: Code[20])
    begin
        // If the standard setup is blank, do not create an invalid mapping.
        if SeriesCode = '' then
            exit;
        AddIfMissing(ModuleCode, ModuleDescription, SeriesCode, false);
    end;

    local procedure AddIfMissing(ModuleCode: Code[50]; ModuleDescription: Text[100]; SeriesCode: Code[20]; NumericOnly: Boolean)
    var
        Mapping: Record "AIRIQ No Series Mapping";
    begin
        if Mapping.Get(ModuleCode) then
            exit;
        Mapping.Init();
        Mapping."Module Code" := ModuleCode;
        Mapping.Description := ModuleDescription;
        Mapping."Active No. Series" := SeriesCode;
        Mapping."Numeric Only" := NumericOnly;
        // Do not Validate here: configuration may be missing in test companies.
        // It must be validated when the number is actually requested.
        Mapping.Insert(true);
    end;
}
