codeunit 50501 "AIRIQ TP Purch Return Posting"
{
    Permissions = tabledata "Third Party Purchase Return" = rm;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Purch.-Post", 'OnBeforePostPurchaseDoc', '', false, false)]
    local procedure CheckSourceLink(var PurchaseHeader: Record "Purchase Header"; PreviewMode: Boolean; CommitIsSupressed: Boolean; var HideProgressWindow: Boolean; var ItemJnlPostLine: Codeunit "Item Jnl.-Post Line"; var IsHandled: Boolean)
    var
        Source: Record "Third Party Purchase Return";
        Posted: Record "Purch. Cr. Memo Hdr.";
        OriginalInvoice: Record "Purch. Inv. Header";
    begin
        if PurchaseHeader."AIRIQ TP PR Serial" = 0 then
            exit;
        PurchaseHeader.TestField("Document Type", PurchaseHeader."Document Type"::"Credit Memo");
        if not Source.Get(PurchaseHeader."AIRIQ TP PR Serial") then
            Error('Source Purchase Return %1 is missing. Restore the source before posting.', PurchaseHeader."AIRIQ TP PR Serial");
        Source.TestField("AIRIQ Credit Memo No.", PurchaseHeader."No.");
        if PurchaseHeader."AIRIQ Original Purch Invoice" <> '' then begin
            OriginalInvoice.Get(PurchaseHeader."AIRIQ Original Purch Invoice");
            PurchaseHeader.TestField("Buy-from Vendor No.", OriginalInvoice."Buy-from Vendor No.");
            PurchaseHeader.TestField("Pay-to Vendor No.", OriginalInvoice."Pay-to Vendor No.");
            PurchaseHeader.TestField("Currency Code", OriginalInvoice."Currency Code");
            if PurchaseHeader."Applies-to Doc. No." <> '' then begin
                PurchaseHeader.TestField("Applies-to Doc. Type", PurchaseHeader."Applies-to Doc. Type"::Invoice);
                PurchaseHeader.TestField("Applies-to Doc. No.", OriginalInvoice."No.");
            end;
        end;
        PurchaseHeader.TestField("Vendor Cr. Memo No.", Source."AIRIQ Vendor Cr. Memo No.");
        Posted.SetRange("AIRIQ TP PR Serial", Source."Serial No.");
        if Posted.FindFirst() then
            Error('Purchase Return %1 already has posted Purchase Credit Memo %2.', Source."Serial No.", Posted."No.");
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Purch.-Post", 'OnBeforePurchCrMemoHeaderInsert', '', false, false)]
    local procedure CopyHeader(var PurchCrMemoHdr: Record "Purch. Cr. Memo Hdr."; var PurchHeader: Record "Purchase Header"; CommitIsSupressed: Boolean)
    begin
        if PurchHeader."AIRIQ TP PR Serial" = 0 then
            exit;
        PurchCrMemoHdr."AIRIQ Original Purch Invoice" := PurchHeader."AIRIQ Original Purch Invoice";
        PurchCrMemoHdr."AIRIQ TP PR Serial" := PurchHeader."AIRIQ TP PR Serial";
        PurchCrMemoHdr."AIRIQ Refund Date" := PurchHeader."AIRIQ Refund Date";
        PurchCrMemoHdr."AIRIQ Return Bill No." := PurchHeader."AIRIQ Return Bill No.";
        PurchCrMemoHdr."AIRIQ Return Invoice No." := PurchHeader."AIRIQ Return Invoice No.";
        PurchCrMemoHdr."AIRIQ Purch Return No." := PurchHeader."AIRIQ Purch Return No.";
        PurchCrMemoHdr."AIRIQ Voucher Number" := PurchHeader."AIRIQ Voucher Number";
        PurchCrMemoHdr."AIRIQ Entry Date" := PurchHeader."AIRIQ Entry Date";
        PurchCrMemoHdr."AIRIQ Purchase Date" := PurchHeader."AIRIQ Purchase Date";
        PurchCrMemoHdr."AIRIQ Reference" := PurchHeader."AIRIQ Reference";
        PurchCrMemoHdr."AIRIQ Narration" := PurchHeader."AIRIQ Narration";
        PurchCrMemoHdr."AIRIQ Airline ID" := PurchHeader."AIRIQ Airline ID";
        // Vendor Cr. Memo No. is a standard field transferred by Purch.-Post.
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Purch.-Post", 'OnBeforePurchCrMemoLineInsert', '', false, false)]
    local procedure CopyLine(var PurchCrMemoLine: Record "Purch. Cr. Memo Line"; var PurchCrMemoHdr: Record "Purch. Cr. Memo Hdr."; var PurchLine: Record "Purchase Line"; CommitIsSupressed: Boolean; var xPurchaseLine: Record "Purchase Line")
    begin
        if PurchCrMemoHdr."AIRIQ TP PR Serial" = 0 then
            exit;
        if PurchLine.Type <> PurchLine.Type::Item then
            exit;
        PurchCrMemoLine."Sample Entry Date" := PurchLine."Sample Entry Date";
        PurchCrMemoLine."Sample Purchase Date" := PurchLine."Sample Purchase Date";
        PurchCrMemoLine."Sample Airline" := PurchLine."Sample Airline";
        PurchCrMemoLine."AIRIQ PNR" := PurchLine."AIRIQ PNR";
        PurchCrMemoLine."Sample Sector" := PurchLine."Sample Sector";
        PurchCrMemoLine."AIRIQ Country" := PurchLine."AIRIQ Country";
        PurchCrMemoLine."Sample Flight Type" := PurchLine."Sample Flight Type";
        PurchCrMemoLine."AIRIQ Pax" := PurchLine."AIRIQ Pax";
        PurchCrMemoLine."Sample Base Fare" := PurchLine."Sample Base Fare";
        PurchCrMemoLine."Sample Other Charges" := PurchLine."Sample Other Charges";
        PurchCrMemoLine."AIRIQ Rate" := PurchLine."AIRIQ Rate";
        PurchCrMemoLine."AIRIQ Refund Date" := PurchLine."AIRIQ Refund Date";
        PurchCrMemoLine."AIRIQ Cost Value" := PurchLine."AIRIQ Cost Value";
        PurchCrMemoLine."AIRIQ Discount" := PurchLine."AIRIQ Discount";
        PurchCrMemoLine."AIRIQ XXLN Charges" := PurchLine."AIRIQ XXLN Charges";
        PurchCrMemoLine."AIRIQ Return Amount" := PurchLine."AIRIQ Return Amount";
        PurchCrMemoLine."Sample Travel Date" := PurchLine."Sample Travel Date";
        PurchCrMemoLine."AIRIQ Flight No." := PurchLine."AIRIQ Flight No.";
        PurchCrMemoLine."AIRIQ Departure Time" := PurchLine."AIRIQ Departure Time";
        PurchCrMemoLine."AIRIQ Arrival Time" := PurchLine."AIRIQ Arrival Time";
        PurchCrMemoLine."AIRIQ Cost Revision" := PurchLine."AIRIQ Cost Revision";
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Purch.-Post", 'OnAfterPurchCrMemoHeaderInsert', '', false, false)]
    local procedure TrackPosted(var PurchCrMemoHdr: Record "Purch. Cr. Memo Hdr."; var PurchHeader: Record "Purchase Header"; CommitIsSupressed: Boolean; PreviewMode: Boolean)
    var
        Source: Record "Third Party Purchase Return";
    begin
        if PreviewMode or (PurchHeader."AIRIQ TP PR Serial" = 0) then
            exit;
        if Source.Get(PurchHeader."AIRIQ TP PR Serial") then begin
            Source."AIRIQ Posted Cr. Memo No." := PurchCrMemoHdr."No.";
            Source.Modify(false);
        end;
    end;
}
