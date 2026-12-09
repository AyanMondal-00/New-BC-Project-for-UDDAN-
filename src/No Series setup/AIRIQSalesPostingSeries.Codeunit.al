codeunit 50745 "AIRIQ Sales Posting Series"
{
    // Select the series only; standard Sales-Post allocates the posted number.
    // Subscribe to the shared posting engine, including background posting.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Sales-Post", 'OnBeforePostSalesDoc', '', false, false)]
    local procedure SetAIRIQPostedSeries(var SalesHeader: Record "Sales Header"; var IsHandled: Boolean)
    var
        AIRIQSeries: Codeunit "AIRIQ Dynamic No Series";
        ModuleKey: Code[50];
    begin
        if IsHandled then
            exit;
        // Never replace a number already reserved by standard posting.
        if SalesHeader."Posting No." <> '' then
            exit;

        case SalesHeader."Document Type" of
            SalesHeader."Document Type"::Invoice:
                begin
                    // Own Sales is the default option even on ordinary BC invoices.
                    // AIRIQ invoice creators all require and populate AQ Number.
                    if SalesHeader."AQ Number" = 0 then
                        exit;
                    case SalesHeader."Sales Type" of
                        SalesHeader."Sales Type"::"Own Sales":
                            ModuleKey := 'OWN-SALES-POSTED-INVOICE';
                        SalesHeader."Sales Type"::"API Sales":
                            ModuleKey := 'API-SALES-POSTED-INVOICE';
                        SalesHeader."Sales Type"::"Third Party Sales":
                            ModuleKey := 'TP-SALES-POSTED-INVOICE';
                    end;
                end;
            SalesHeader."Document Type"::"Credit Memo":
                begin
                    if SalesHeader."AIRIQ Return No." = '' then
                        exit;
                    // Use the return classification, not Sales Type: normal return
                    // creation does not explicitly assign Sales Type.
                    case SalesHeader."Sales Return Type" of
                        SalesHeader."Sales Return Type"::"Normal Sales Return":
                            ModuleKey := 'OWN-SALES-POSTED-CM';
                        SalesHeader."Sales Return Type"::"API Sales Return":
                            ModuleKey := 'API-SALES-POSTED-CM';
                        SalesHeader."Sales Return Type"::"Third Party Sales Return":
                            ModuleKey := 'TP-SALES-POSTED-CM';
                    end;
                end;
        end;

        if ModuleKey = '' then
            exit;
        // Fail closed for classified AIRIQ documents if setup is missing.
        // Do not allocate a number, commit, or change a posted header here.
        SalesHeader."Posting No. Series" := AIRIQSeries.GetSeriesCode(ModuleKey);
    end;
}
