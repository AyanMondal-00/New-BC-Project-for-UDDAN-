codeunit 50355 "AIRIQ SP Item Batch"
{
    procedure CreateItems(var SelectedPurchase: Record "Sample Purchase")
    var
        Selection: Record "Sample Purchase";
        WorkerPurchase: Record "Sample Purchase";
        Item: Record Item;
        Audit: Codeunit "AIRIQ SP Audit Manager";
        LogId: Integer;
        CreatedCount: Integer;
        ReusedCount: Integer;
        SkippedCount: Integer;
        FailedCount: Integer;
        LastSerial: Code[20];
        LastErrorText: Text;
        ErrorText: Text;
        ErrorStack: Text;
        WasExisting: Boolean;
        IsSuccess: Boolean;
    begin
        Selection.Copy(SelectedPurchase);
        if Selection.IsEmpty() then begin
            Message('No Sample Purchase records selected.');
            exit;
        end;

        LogId := Audit.StartAction('Create Items', Selection.Count());
        // No uncommitted modifications before a Boolean Codeunit.Run call.
        if Selection.FindSet(false) then
            repeat
                LastSerial := Selection."Serial No.";
                if Selection.PNR = '' then begin
                    SkippedCount += 1;
                    Audit.StoreError(LogId, Selection."Serial No.", Selection.PNR, 'Missing PNR: item not created.', '', true);
                end else begin
                    WasExisting := Item.Get(Selection.PNR);
                    Clear(WorkerPurchase);
                    WorkerPurchase := Selection;
                    ClearLastError();
                    IsSuccess := Codeunit.Run(Codeunit::"AIRIQ SP Item Worker", WorkerPurchase);
                    if IsSuccess then begin
                        if WasExisting then
                            ReusedCount += 1
                        else
                            CreatedCount += 1;
                    end else begin
                        ErrorText := GetLastErrorText();
                        ErrorStack := GetLastErrorCallStack();
                        LastErrorText := ErrorText;
                        FailedCount += 1;
                        Audit.StoreError(LogId, Selection."Serial No.", Selection.PNR, ErrorText, ErrorStack, false);
                    end;
                end;
            until Selection.Next() = 0;

        Audit.FinishAction(LogId, CreatedCount, ReusedCount, SkippedCount, FailedCount, LastSerial, LastErrorText);
        Message('Item creation batch %1 completed. Created: %2, Already existed: %3, Missing PNR: %4, Failed: %5. Open Sample Purchase Action Logs for details.', LogId, CreatedCount, ReusedCount, SkippedCount, FailedCount);
    end;
}
