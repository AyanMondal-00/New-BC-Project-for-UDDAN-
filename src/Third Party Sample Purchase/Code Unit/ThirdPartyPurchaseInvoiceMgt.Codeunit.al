codeunit 50665 "TP Purchase Invoice Mgt"
{
    Permissions = tabledata "Third Party Sample Purchase" = rimd,
                  tabledata "Purchase Header" = rimd,
                  tabledata "Purch. Inv. Header" = r;

    procedure CreatePurchaseInvoices(var SelectedPurchases: Record "Third Party Sample Purchase")
    begin
        ProcessPurchases(SelectedPurchases);
    end;

    local procedure ProcessPurchases(var SelectedPurchases: Record "Third Party Sample Purchase")
    var
        Purchase: Record "Third Party Sample Purchase";
        Fresh: Record "Third Party Sample Purchase";
        CreatedCount: Integer;
        SkippedCount: Integer;
        FailedCount: Integer;
        Details: Text;
    begin
        Purchase.Copy(SelectedPurchases);
        if Purchase.IsEmpty() then
            Error('Select at least one Third Party Sample Purchase record.');

        if Purchase.FindSet() then
            repeat
                if Fresh.Get(Purchase."Serial No.") then begin
                    if Fresh."Invoice Posted" then
                        SkippedCount += 1
                    else begin
                        if Fresh."Purchase Invoice No." = '' then begin
                            ClearLastError();
                            if Codeunit.Run(Codeunit::"TP Purchase Inv Worker", Fresh) then
                                CreatedCount += 1
                            else begin
                                FailedCount += 1;
                                Details += StrSubstNo('\Serial No. %1: %2', Purchase."Serial No.", GetLastErrorText());
                            end;
                        end else
                            SkippedCount += 1;
                    end;
                end;
            until Purchase.Next() = 0;

        Message('Purchase Invoice creation complete. Created: %1, skipped: %2, failed: %3%4',
            CreatedCount, SkippedCount, FailedCount, Details);
    end;
}
