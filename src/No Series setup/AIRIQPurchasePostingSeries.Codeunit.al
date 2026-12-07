codeunit 50746 "AIRIQ Purchase Posting Series"
{
    // The series is chosen at posting time, not a posted document No. itself.
    // This runs only for AIRIQ Purchase Types / Return Types and when configured.
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Purch.-Post", 'OnBeforePostPurchaseDoc', '', false, false)]
    local procedure SetAIRIQPostedSeries(var PurchaseHeader: Record "Purchase Header"; PreviewMode: Boolean; CommitIsSupressed: Boolean; var HideProgressWindow: Boolean; var ItemJnlPostLine: Codeunit "Item Jnl.-Post Line"; var IsHandled: Boolean)
    var
        Mapping: Record "AIRIQ No Series Mapping";
        Series: Record "No. Series";
        ModuleKey: Code[50];
    begin
        // The posted number has already been allocated or reserved: leave untouched.
        if PurchaseHeader."Posting No." <> '' then
            exit;

        case PurchaseHeader."Document Type" of
            PurchaseHeader."Document Type"::Invoice:
                case PurchaseHeader."Purchase Type" of
                    PurchaseHeader."Purchase Type"::"Normal Purchase":
                        ModuleKey := 'NORMAL-PURCHASE-POSTED-INVOICE';
                    PurchaseHeader."Purchase Type"::"API Purchase":
                        ModuleKey := 'API-PURCHASE-POSTED-INVOICE';
                    PurchaseHeader."Purchase Type"::"Third Party Purchase":
                        ModuleKey := 'TP-PURCHASE-POSTED-INVOICE';
                end;
            PurchaseHeader."Document Type"::"Credit Memo":
                case PurchaseHeader."Purchase Return Type" of
                    PurchaseHeader."Purchase Return Type"::"Normal Purchase Return":
                        ModuleKey := 'NORMAL-PURCHASE-POSTED-CM';
                    PurchaseHeader."Purchase Return Type"::"API Purchase Return":
                        ModuleKey := 'API-PURCHASE-POSTED-CM';
                    PurchaseHeader."Purchase Return Type"::"Third Party Purchase Return":
                        ModuleKey := 'TP-PURCHASE-POSTED-CM';
                end;
        end;

        if ModuleKey = '' then
            exit;
        // Missing mapping preserves BC's current posted numbering until configured.
        if not Mapping.Get(ModuleKey) then
            exit;
        Mapping.TestField("Active No. Series");
        Series.Get(Mapping."Active No. Series");
        Series.TestField("Default Nos.", true);

        // Standard Purch.-Post will allocate and write the posted document number.
        // Never write the posted header or its primary key here.
        PurchaseHeader."Posting No. Series" := Mapping."Active No. Series";
    end;
}
