codeunit 50710 "AIRIQ SP Item Worker"
{
    TableNo = "Sample Purchase";

    trigger OnRun()
    var
        Purchase: Record "Sample Purchase";
        Item: Record Item;
    begin
        // One record per Codeunit.Run transaction: errors roll back the worker's writes.
        Purchase.LockTable();
        Purchase.Get(Rec."Serial No.");
        Purchase.TestField(PNR);
        if Item.Get(Purchase.PNR) then begin
            if not Purchase."Item Created" then begin
                Purchase."Item Created" := true;
                Purchase.Modify(true);
            end;
            exit;
        end;

        Item.Init();
        Item."No." := Purchase.PNR;
        Item.Description := Purchase.PNR;
        Item.Validate(Type, Item.Type::Inventory);
        Item.Validate("Inventory Posting Group", 'RESALE');
        Item.Validate("Gen. Prod. Posting Group", 'RETAIL');
        Item.Validate("GST Group Code", 'S1800');
        Item.Validate("HSN/SAC Code", '998551');
        Item.Validate("GST Credit", Item."GST Credit"::Availment);
        Item.Insert(true);
        Item.Validate("Base Unit of Measure", 'PAX');
        Item.Modify(true);
        Purchase."Item Created" := true;
        Purchase.Modify(true);
    end;
}
