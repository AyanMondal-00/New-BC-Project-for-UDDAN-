codeunit 50322 "Sample Purchase Item Mngt"
{
    procedure CreateItems(var SelectedSamplePurchase: Record "Sample Purchase")
    var
        Batch: Codeunit "AIRIQ SP Item Batch";
    begin
        Batch.CreateItems(SelectedSamplePurchase);
    end;
}
