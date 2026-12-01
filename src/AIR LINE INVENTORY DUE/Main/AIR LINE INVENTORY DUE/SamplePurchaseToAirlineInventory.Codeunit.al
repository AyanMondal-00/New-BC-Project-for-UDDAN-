codeunit 50321 "Sample Purchase Inventory Sync"
{
    Permissions = tabledata "Airline Inventory Payment Due" = rimd,
                  tabledata "Sample Purchase" = r;

    procedure SyncAllSamplePurchases()
    var
        Mgt: Codeunit "AIRIQ Inventory Summary Mgt";
    begin
        Mgt.RequireReady();
    end;

    internal procedure SyncSamplePurchase(Source: Record "Sample Purchase")
    var
        Inventory: Record "Airline Inventory Payment Due";
        Old: Record "Airline Inventory Payment Due";
        IsNew: Boolean;
    begin
        Inventory.SetCurrentKey("Source Purchase ID");
        Inventory.SetRange("Source Purchase ID", Source.SystemId);
        IsNew := not Inventory.FindFirst();

        // Skip new source records with blank PNR.
        if IsNew and (Source.PNR = '') then
            exit;

        if not IsNew then begin
            if Inventory.Count() <> 1 then
                Error(
                    'Multiple inventory rows are linked to Sample Purchase %1.',
                    Source."Serial No.");

            Old := Inventory;
        end else begin
            Inventory.Init();
            Clear(Inventory."Serial No.");
            Inventory."Source Purchase ID" := Source.SystemId;
        end;

        Inventory."Purchase Date" := Source."Purchase Date";
        Inventory."Travel Date" := Source."Travel Date";
        Inventory.Sector := Source.Sector;
        Inventory.PNR := Source.PNR;
        Inventory."PAX Count" := Source."Total Pax";
        Inventory."Per PAX Rate" := Source.Rate;
        Inventory.Airline := Source.Airline;
        Inventory."Supplier ID" := Source."Supplier ID";

        Inventory."Total Value" :=
            Inventory."PAX Count" * Inventory."Per PAX Rate";

        Inventory."Balance Due" :=
            Inventory."Total Value" - Inventory."Amount Paid";

        if Inventory."Balance Due" = 0 then
            Inventory.Remark := 'NO DUE'
        else
            if Inventory."Balance Due" > 0 then
                Inventory.Remark := 'PAYMENT PENDING'
            else
                Inventory.Remark := 'EXCESS PAYMENT';

        if IsNew then
            Inventory.Insert(true)
        else
            if (Old."Purchase Date" <> Inventory."Purchase Date") or
               (Old."Travel Date" <> Inventory."Travel Date") or
               (Old.Sector <> Inventory.Sector) or
               (Old.PNR <> Inventory.PNR) or
               (Old."PAX Count" <> Inventory."PAX Count") or
               (Old."Per PAX Rate" <> Inventory."Per PAX Rate") or
               (Old.Airline <> Inventory.Airline) or
               (Old."Supplier ID" <> Inventory."Supplier ID") or
               (Old."Total Value" <> Inventory."Total Value") or
               (Old."Balance Due" <> Inventory."Balance Due") or
               (Old.Remark <> Inventory.Remark)
            then
                Inventory.Modify(true);
    end;

    internal procedure MapLegacy(var Inventory: Record "Airline Inventory Payment Due")
    var
        Source: Record "Sample Purchase";
    begin
        // Skip blank PNR without stopping the batch.
        if Inventory.PNR = '' then
            exit;

        if (not IsNullGuid(Inventory."Source Purchase ID")) or
           Inventory."Keep Standalone"
        then
            exit;

        Source.SetCurrentKey(PNR);
        Source.SetRange(PNR, Inventory.PNR);

        if Source.Count() <> 1 then
            Error(
                'Legacy inventory %1 has no unique Sample Purchase match. Resolve it on AIRIQ Inventory Legacy Mapping.',
                Inventory."Serial No.");

        Source.FindFirst();

        if (Source.Airline <> Inventory.Airline) or
           (Source."Supplier ID" <> Inventory."Supplier ID")
        then
            Error(
                'Airline or Supplier differs for legacy inventory %1. Resolve it manually before resuming.',
                Inventory."Serial No.");

        if (Inventory."Amount Paid" <> 0) and
           ((Inventory."Purchase Date" <> Source."Purchase Date") or
            (Inventory."Travel Date" <> Source."Travel Date"))
        then
            Error(
                'Dates differ on paid legacy inventory %1. Verify its payment link manually before resuming.',
                Inventory."Serial No.");

        LinkLegacy(Inventory, Source);
    end;

    internal procedure LinkLegacy(
        var Inventory: Record "Airline Inventory Payment Due";
        Source: Record "Sample Purchase")
    var
        Other: Record "Airline Inventory Payment Due";
    begin
        Other.SetCurrentKey("Source Purchase ID");
        Other.SetRange("Source Purchase ID", Source.SystemId);
        Other.SetFilter("Serial No.", '<>%1', Inventory."Serial No.");

        if not Other.IsEmpty() then
            Error(
                'Sample Purchase %1 already has an inventory link. Do not allocate payment twice.',
                Source."Serial No.");

        Inventory."Source Purchase ID" := Source.SystemId;
        Inventory."Keep Standalone" := false;

        Inventory.Modify(false);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Sample Purchase", 'OnBeforeInsertEvent', '', false, false)]
    local procedure BeforeInsert(
        var Rec: Record "Sample Purchase";
        RunTrigger: Boolean)
    begin
        if not Rec.IsTemporary() then
            GuardSourceWrite();
    end;

    [EventSubscriber(ObjectType::Table, Database::"Sample Purchase", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(
        var Rec: Record "Sample Purchase";
        var xRec: Record "Sample Purchase";
        RunTrigger: Boolean)
    begin
        if not Rec.IsTemporary() then
            GuardSourceWrite();
    end;

    [EventSubscriber(ObjectType::Table, Database::"Sample Purchase", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure BeforeDelete(
        var Rec: Record "Sample Purchase";
        RunTrigger: Boolean)
    begin
        if not Rec.IsTemporary() then
            GuardSourceWrite();
    end;

    [EventSubscriber(ObjectType::Table, Database::"Sample Purchase", 'OnBeforeRenameEvent', '', false, false)]
    local procedure BeforeRename(
        var Rec: Record "Sample Purchase";
        var xRec: Record "Sample Purchase";
        RunTrigger: Boolean)
    begin
        if not Rec.IsTemporary() then
            GuardSourceWrite();
    end;

    local procedure GuardSourceWrite()
    var
        Mgt: Codeunit "AIRIQ Inventory Summary Mgt";
    begin
        Mgt.LockReady();
    end;

    [EventSubscriber(ObjectType::Table, Database::"Sample Purchase", 'OnAfterInsertEvent', '', false, false)]
    local procedure AfterInsert(
        var Rec: Record "Sample Purchase";
        RunTrigger: Boolean)
    begin
        if not Rec.IsTemporary() then
            SyncSamplePurchase(Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Sample Purchase", 'OnAfterModifyEvent', '', false, false)]
    local procedure AfterModify(
        var Rec: Record "Sample Purchase";
        var xRec: Record "Sample Purchase";
        RunTrigger: Boolean)
    begin
        if not Rec.IsTemporary() then
            SyncSamplePurchase(Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Sample Purchase", 'OnAfterDeleteEvent', '', false, false)]
    local procedure AfterDelete(
        var Rec: Record "Sample Purchase";
        RunTrigger: Boolean)
    var
        Inventory: Record "Airline Inventory Payment Due";
    begin
        if Rec.IsTemporary() then
            exit;

        Inventory.SetCurrentKey("Source Purchase ID");
        Inventory.SetRange("Source Purchase ID", Rec.SystemId);

        if Inventory.FindFirst() then begin
            if Inventory.Count() <> 1 then
                Error(
                    'Multiple inventory links exist for Sample Purchase %1.',
                    Rec."Serial No.");

            Inventory.Delete(true);
        end;
    end;
}