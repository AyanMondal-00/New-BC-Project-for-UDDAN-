codeunit 50737 "AIRIQ Inventory Summary Mgt"
{
    Permissions = tabledata "AIRIQ Inventory Sync State" = rimd,
                  tabledata "AIRIQ Inventory Contribution" = rimd,
                  tabledata "AIRIQ Airline Saved Summary" = rimd,
                  tabledata "AIRIQ PNR Saved Summary" = rimd;

    procedure RequireReady()
    var
        State: Record "AIRIQ Inventory Sync State";
    begin
        if not State.Get('SETUP') then
            Error(
                'Inventory is not initialized. Ask an administrator to initialize AIRIQ Inventory Sync Admin.');

        if State.Phase <> State.Phase::Ready then
            Error(
                'Inventory initialization/rebuild is in progress. Current phase: %1.',
                State.Phase);
    end;

    internal procedure LockReady()
    var
        State: Record "AIRIQ Inventory Sync State";
    begin
        State.LockTable();

        if not State.Get('SETUP') then
            Error(
                'Initialize AIRIQ Inventory Sync Admin before changing Sample Purchase records.');

        if State.Phase <> State.Phase::Ready then
            Error(
                'Sample Purchase changes are paused during inventory migration/rebuild (%1).',
                State.Phase);
    end;

    local procedure LockState(
        var State: Record "AIRIQ Inventory Sync State")
    begin
        State.LockTable();

        if not State.Get('SETUP') then
            Error(
                'Initialize AIRIQ Inventory Sync Admin before changing inventory records.');
    end;

    internal procedure ProjectInventory(
        Inventory: Record "Airline Inventory Payment Due")
    var
        C: Record "AIRIQ Inventory Contribution";
        Exists: Boolean;
    begin
        Exists := C.Get(Inventory.SystemId);

        // Blank PNR must not contribute to any summary.
        // Remove an earlier contribution if one exists.
        if Inventory.PNR = '' then begin
            if Exists then begin
                ApplyDelta(
                    C.Airline,
                    C.PNR,
                    -1,
                    -C."Total Value",
                    -C."Amount Paid",
                    -C."Balance Due");

                C.Delete();
            end;

            exit;
        end;

        if Exists then begin
            if (C.Airline = Inventory.Airline) and
               (C.PNR = Inventory.PNR)
            then begin
                if (C."Total Value" = Inventory."Total Value") and
                   (C."Amount Paid" = Inventory."Amount Paid") and
                   (C."Balance Due" = Inventory."Balance Due")
                then
                    exit;

                ApplyDelta(
                    C.Airline,
                    C.PNR,
                    0,
                    Inventory."Total Value" - C."Total Value",
                    Inventory."Amount Paid" - C."Amount Paid",
                    Inventory."Balance Due" - C."Balance Due");
            end else begin
                ApplyDelta(
                    C.Airline,
                    C.PNR,
                    -1,
                    -C."Total Value",
                    -C."Amount Paid",
                    -C."Balance Due");

                ApplyDelta(
                    Inventory.Airline,
                    Inventory.PNR,
                    1,
                    Inventory."Total Value",
                    Inventory."Amount Paid",
                    Inventory."Balance Due");
            end;
        end else begin
            C.Init();
            C."Inventory ID" := Inventory.SystemId;

            ApplyDelta(
                Inventory.Airline,
                Inventory.PNR,
                1,
                Inventory."Total Value",
                Inventory."Amount Paid",
                Inventory."Balance Due");
        end;

        C.Airline := Inventory.Airline;
        C.PNR := Inventory.PNR;
        C."Total Value" := Inventory."Total Value";
        C."Amount Paid" := Inventory."Amount Paid";
        C."Balance Due" := Inventory."Balance Due";

        if Exists then
            C.Modify()
        else
            C.Insert();
    end;

    local procedure RemoveInventory(
        InventoryID: Guid;
        AllowMissing: Boolean)
    var
        C: Record "AIRIQ Inventory Contribution";
    begin
        if not C.Get(InventoryID) then begin
            // Blank PNR records have no summary contribution.
            if AllowMissing then
                exit;

            Error(
                'Inventory summary contribution is missing. Ask an administrator to rebuild the saved summary.');
        end;

        ApplyDelta(
            C.Airline,
            C.PNR,
            -1,
            -C."Total Value",
            -C."Amount Paid",
            -C."Balance Due");

        C.Delete();
    end;

    local procedure ApplyDelta(
        Airline: Text[100];
        PNR: Text[10];
        CountDelta: Integer;
        ValueDelta: Decimal;
        PaidDelta: Decimal;
        DueDelta: Decimal)
    var
        A: Record "AIRIQ Airline Saved Summary";
        P: Record "AIRIQ PNR Saved Summary";
        NewA: Boolean;
        NewP: Boolean;
        PNRDelta: Integer;
    begin
        NewA := not A.Get(Airline);
        NewP := not P.Get(Airline, PNR);

        if (NewA or NewP) and (CountDelta <= 0) then
            Error(
                'Saved summary is inconsistent for %1 / %2. Rebuild required.',
                Airline,
                PNR);

        if NewA then begin
            A.Init();
            A.Airline := Airline;
        end;

        if NewP then begin
            P.Init();
            P.Airline := Airline;
            P.PNR := PNR;

            if PNR <> '' then
                PNRDelta := 1;
        end;

        P."Record Count" += CountDelta;
        P."Total Value" += ValueDelta;
        P."Amount Paid" += PaidDelta;
        P."Balance Due" += DueDelta;

        P.Remark := GetRemark(P."Balance Due");

        if P."Record Count" < 0 then
            Error('Invalid PNR summary count.');

        if P."Record Count" = 0 then begin
            if (P."Total Value" <> 0) or
               (P."Amount Paid" <> 0) or
               (P."Balance Due" <> 0)
            then
                Error(
                    'Nonzero PNR amounts at zero record count. Rebuild required.');

            P.Delete();

            if PNR <> '' then
                PNRDelta := -1;
        end else
            if NewP then
                P.Insert()
            else
                P.Modify();

        A."Record Count" += CountDelta;
        A."PNR Count" += PNRDelta;
        A."Total Value" += ValueDelta;
        A."Amount Paid" += PaidDelta;
        A."Balance Due" += DueDelta;

        if (A."Record Count" < 0) or
           (A."PNR Count" < 0)
        then
            Error('Invalid airline summary count.');

        if A."Record Count" = 0 then begin
            if (A."PNR Count" <> 0) or
               (A."Total Value" <> 0) or
               (A."Amount Paid" <> 0) or
               (A."Balance Due" <> 0)
            then
                Error(
                    'Nonzero airline totals at zero record count. Rebuild required.');

            A.Delete();
        end else
            if NewA then
                A.Insert()
            else
                A.Modify();
    end;

    local procedure GetRemark(
        BalanceDue: Decimal): Text[50]
    begin
        if BalanceDue = 0 then
            exit('NO DUE');

        if BalanceDue > 0 then
            exit('PAYMENT PENDING');

        exit('EXCESS PAYMENT');
    end;

    procedure GetRemarkStyle(
        BalanceDue: Decimal): Text
    begin
        if BalanceDue = 0 then
            exit('Favorable');

        if BalanceDue > 0 then
            exit('Unfavorable');

        exit('Ambiguous');
    end;

    [EventSubscriber(ObjectType::Table, Database::"Airline Inventory Payment Due", 'OnBeforeInsertEvent', '', false, false)]
    local procedure BeforeInsert(
        var Rec: Record "Airline Inventory Payment Due";
        RunTrigger: Boolean)
    var
        State: Record "AIRIQ Inventory Sync State";
    begin
        if not Rec.IsTemporary() then
            LockState(State);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Airline Inventory Payment Due", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BeforeModify(
        var Rec: Record "Airline Inventory Payment Due";
        var xRec: Record "Airline Inventory Payment Due";
        RunTrigger: Boolean)
    var
        State: Record "AIRIQ Inventory Sync State";
    begin
        if not Rec.IsTemporary() then
            LockState(State);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Airline Inventory Payment Due", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure BeforeDelete(
        var Rec: Record "Airline Inventory Payment Due";
        RunTrigger: Boolean)
    var
        State: Record "AIRIQ Inventory Sync State";
        Source: Record "Sample Purchase";
    begin
        if Rec.IsTemporary() then
            exit;

        LockState(State);

        if Rec."Amount Paid" <> 0 then
            Error(
                'Inventory %1 has a nonzero Amount Paid. Reconcile the payment before deleting the source or inventory.',
                Rec."Serial No.");

        if not IsNullGuid(Rec."Source Purchase ID") then
            if Source.GetBySystemId(Rec."Source Purchase ID") then
                Error(
                    'Inventory %1 is linked to an existing Sample Purchase. Delete the source instead.',
                    Rec."Serial No.");
    end;

    [EventSubscriber(ObjectType::Table, Database::"Airline Inventory Payment Due", 'OnBeforeRenameEvent', '', false, false)]
    local procedure BeforeRename(
        var Rec: Record "Airline Inventory Payment Due";
        var xRec: Record "Airline Inventory Payment Due";
        RunTrigger: Boolean)
    var
        State: Record "AIRIQ Inventory Sync State";
    begin
        if not Rec.IsTemporary() then
            LockState(State);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Airline Inventory Payment Due", 'OnAfterInsertEvent', '', false, false)]
    local procedure AfterInsert(
        var Rec: Record "Airline Inventory Payment Due";
        RunTrigger: Boolean)
    begin
        OnInventoryChange(Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"Airline Inventory Payment Due", 'OnAfterModifyEvent', '', false, false)]
    local procedure AfterModify(
        var Rec: Record "Airline Inventory Payment Due";
        var xRec: Record "Airline Inventory Payment Due";
        RunTrigger: Boolean)
    begin
        OnInventoryChange(Rec);
    end;

    local procedure OnInventoryChange(
        Inventory: Record "Airline Inventory Payment Due")
    var
        State: Record "AIRIQ Inventory Sync State";
    begin
        if Inventory.IsTemporary() then
            exit;

        LockState(State);

        if State.Phase <> State.Phase::Ready then
            exit;

        ProjectInventory(Inventory);

        State."Last Sync At" := CurrentDateTime();
        State.Modify();
    end;

    [EventSubscriber(ObjectType::Table, Database::"Airline Inventory Payment Due", 'OnAfterDeleteEvent', '', false, false)]
    local procedure AfterDelete(
        var Rec: Record "Airline Inventory Payment Due";
        RunTrigger: Boolean)
    var
        State: Record "AIRIQ Inventory Sync State";
    begin
        if Rec.IsTemporary() then
            exit;

        LockState(State);

        if State.Phase <> State.Phase::Ready then
            exit;

        // Missing contribution is expected for blank PNR.
        RemoveInventory(
            Rec.SystemId,
            Rec.PNR = '');

        State."Last Sync At" := CurrentDateTime();
        State.Modify();
    end;
}