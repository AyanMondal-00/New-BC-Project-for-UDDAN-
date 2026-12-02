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
        ParsedNumber: Integer;
    begin
        Mapping.Get(ModuleCode);
        Number := NoSeries.GetNextNo(GetSeriesCode(ModuleCode), WorkDate());
        if Mapping."Numeric Only" then begin
            if not Evaluate(ParsedNumber, Number) then
                Error('AIRIQ module %1 requires numeric serial numbers. Series returned %2.', ModuleCode, Number);
            if ParsedNumber <= 0 then
                Error('AIRIQ module %1 requires positive numeric serial numbers.', ModuleCode);
        end;
        exit(Number);
    end;

    procedure ActivateNextSeries(var Mapping: Record "AIRIQ No Series Mapping")
    var
        Series: Record "No. Series";
    begin
        Mapping.TestField("Next No. Series");
        if Mapping."Active No. Series" = Mapping."Next No. Series" then
            Error('Next No. Series cannot be the active series.');
        Series.Get(Mapping."Next No. Series");
        Series.TestField("Default Nos.", true);
        Mapping.Validate("Active No. Series", Mapping."Next No. Series");
        Mapping."Next No. Series" := '';
        Mapping.Modify(true);
    end;

    procedure InitializeMappings()
    begin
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
        AddIfMissing('COST-REVISION', 'Cost Revision history', 'CR', false);
        AddIfMissing('AIRLINE-INVENTORY-DUE', 'Airline Inventory Payment Due', 'AIR-LIN-INV-DUE', false);
        // AIRIQ-AQPR uses a custom No. Series - Single implementation.
        // It is NOT initialized here until its special compatibility rules are redesigned.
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
