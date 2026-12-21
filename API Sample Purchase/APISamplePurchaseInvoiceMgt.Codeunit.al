codeunit 50327 "API SP Purchase Invoice Mgt"
{
    Permissions = tabledata "API Sample Purchase" = rimd,
                  tabledata "Purchase Header" = rimd,
                  tabledata "Purch. Inv. Header" = r;

    procedure CreatePurchaseInvoices(var SelectedPurchases: Record "API Sample Purchase")
    var
        Purchase: Record "API Sample Purchase";
        Fresh: Record "API Sample Purchase";
        CreatedCount: Integer;
        SkippedCount: Integer;
        FailedCount: Integer;
        Details: Text;
    begin
        Purchase.Copy(SelectedPurchases);
        if Purchase.IsEmpty() then
            Error('Select at least one API Sample Purchase record.');

        if Purchase.FindSet() then
            repeat
                if Fresh.Get(Purchase."Serial No.") then begin
                    if Fresh."Invoice Posted" or (Fresh."Purchase Invoice No." <> '') then
                        SkippedCount += 1
                    else begin
                        ClearLastError();
                        if Codeunit.Run(Codeunit::"API SP Purchase Inv Worker", Fresh) then
                            CreatedCount += 1
                        else begin
                            FailedCount += 1;
                            Details += StrSubstNo('\Serial No. %1: %2', Purchase."Serial No.", GetLastErrorText());
                        end;
                    end;
                end;
            until Purchase.Next() = 0;

        Message('Purchase Invoice creation complete. Created: %1, skipped: %2, failed: %3%4',
            CreatedCount, SkippedCount, FailedCount, Details);
    end;
}
