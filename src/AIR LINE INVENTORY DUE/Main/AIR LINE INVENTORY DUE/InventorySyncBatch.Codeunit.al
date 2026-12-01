codeunit 50738 "AIRIQ Inventory Sync Batch"
{
    TableNo = "Job Queue Entry";

    Permissions = tabledata "AIRIQ Inventory Sync State" = rimd,
                  tabledata "AIRIQ Inventory Contribution" = rimd,
                  tabledata "AIRIQ Airline Saved Summary" = rimd,
                  tabledata "AIRIQ PNR Saved Summary" = rimd,
                  tabledata "Airline Inventory Payment Due" = rimd,
                  tabledata "Sample Purchase" = r;

    trigger OnRun()
    var
        State: Record "AIRIQ Inventory Sync State";
        StartedAt: DateTime;
        BatchNo: Integer;
    begin
        StartedAt := CurrentDateTime();

        // Only the scheduled runner commits between batches.
        // Live event subscribers never commit.

        repeat
            RunNextBatch();
            Commit();

            BatchNo += 1;

            State.Get('SETUP');

        until (State.Phase = State.Phase::Ready) or
              (BatchNo >= 10) or
              (CurrentDateTime() - StartedAt >= 20000);
    end;

    procedure Initialize()
    var
        State: Record "AIRIQ Inventory Sync State";
    begin
        State.LockTable();

        if State.Get('SETUP') then
            exit;

        State.Init();
        State.Code := 'SETUP';
        State.Phase := State.Phase::MapLegacy;
        State."Batch Size" := 1000;

        State.Insert();
    end;

    procedure StartRebuild()
    var
        State: Record "AIRIQ Inventory Sync State";
    begin
        State.LockTable();
        State.Get('SETUP');

        if State.Phase <> State.Phase::Ready then
            Error(
                'Complete the current initialization/rebuild first.');

        State.Phase := State.Phase::ClearContribution;

        Clear(State."Last Serial No.");
        Clear(State."Processed Records");

        State.Modify();
    end;

    procedure RunNextBatch()
    var
        State: Record "AIRIQ Inventory Sync State";
    begin
        State.LockTable();

        if not State.Get('SETUP') then
            Error(
                'Initialize AIRIQ Inventory Sync Admin first.');

        if State.Phase = State.Phase::Ready then
            exit;

        State.TestField("Batch Size");

        // Maximum Batch Size increased from 5000 to 50000.
        if (State."Batch Size" < 1) or
           (State."Batch Size" > 50000)
        then
            Error('Batch size must be between 1 and 50000.');

        case State.Phase of

            State.Phase::MapLegacy,
            State.Phase::BuildSummary:
                ProcessInventory(State);

            State.Phase::SyncSource:
                ProcessSource(State);

            State.Phase::ClearContribution:
                ClearContributions(State);

            State.Phase::ClearPNR:
                ClearPNRs(State);

            State.Phase::ClearAirline:
                ClearAirlines(State);
        end;

        State."Last Batch At" := CurrentDateTime();

        if State.Phase = State.Phase::Ready then
            State."Last Sync At" := State."Last Batch At";

        State.Modify();

        // No COMMIT inside:
        // The job queue / page action commits a successful batch.
        // Errors roll back the complete batch,
        // including its checkpoint.
    end;

    local procedure ProcessInventory(
        var State: Record "AIRIQ Inventory Sync State")
    var
        Inventory: Record "Airline Inventory Payment Due";
        Sync: Codeunit "Sample Purchase Inventory Sync";
        Mgt: Codeunit "AIRIQ Inventory Summary Mgt";
        N: Integer;
    begin
        Inventory.SetCurrentKey("Serial No.");

        if State."Last Serial No." <> '' then
            Inventory.SetFilter(
                "Serial No.",
                '>%1',
                State."Last Serial No.");

        // Find('-') uses a self-tuning TOP query.

        if Inventory.Find('-') then
            repeat

                if State.Phase = State.Phase::MapLegacy then
                    Sync.MapLegacy(Inventory)
                else
                    Mgt.ProjectInventory(Inventory);

                State."Last Serial No." :=
                    Inventory."Serial No.";

                State."Processed Records" += 1;

                N += 1;

                if N >= State."Batch Size" then
                    exit;

            until Inventory.Next() = 0;

        if State.Phase = State.Phase::MapLegacy then
            State.Phase := State.Phase::SyncSource
        else
            State.Phase := State.Phase::Ready;

        Clear(State."Last Serial No.");
    end;

    local procedure ProcessSource(
        var State: Record "AIRIQ Inventory Sync State")
    var
        Source: Record "Sample Purchase";
        Sync: Codeunit "Sample Purchase Inventory Sync";
        N: Integer;
    begin
        Source.SetCurrentKey("Serial No.");

        if State."Last Serial No." <> '' then
            Source.SetFilter(
                "Serial No.",
                '>%1',
                State."Last Serial No.");

        if Source.Find('-') then
            repeat

                Sync.SyncSamplePurchase(Source);

                State."Last Serial No." :=
                    Source."Serial No.";

                State."Processed Records" += 1;

                N += 1;

                if N >= State."Batch Size" then
                    exit;

            until Source.Next() = 0;

        State.Phase := State.Phase::BuildSummary;

        Clear(State."Last Serial No.");
    end;

    local procedure ClearContributions(
        var State: Record "AIRIQ Inventory Sync State")
    var
        C: Record "AIRIQ Inventory Contribution";
        N: Integer;
    begin
        while N < State."Batch Size" do begin

            if not C.FindFirst() then begin
                State.Phase := State.Phase::ClearPNR;
                exit;
            end;

            C.Delete();

            N += 1;
        end;
    end;

    local procedure ClearPNRs(
        var State: Record "AIRIQ Inventory Sync State")
    var
        P: Record "AIRIQ PNR Saved Summary";
        N: Integer;
    begin
        while N < State."Batch Size" do begin

            if not P.FindFirst() then begin
                State.Phase := State.Phase::ClearAirline;
                exit;
            end;

            P.Delete();

            N += 1;
        end;
    end;

    local procedure ClearAirlines(
        var State: Record "AIRIQ Inventory Sync State")
    var
        A: Record "AIRIQ Airline Saved Summary";
        N: Integer;
    begin
        while N < State."Batch Size" do begin

            if not A.FindFirst() then begin
                State.Phase := State.Phase::BuildSummary;
                exit;
            end;

            A.Delete();

            N += 1;
        end;
    end;

    procedure LinkLegacyManually(
        InventoryNo: Code[20];
        SourceNo: Code[20])
    var
        State: Record "AIRIQ Inventory Sync State";
        Inventory: Record "Airline Inventory Payment Due";
        Source: Record "Sample Purchase";
        Sync: Codeunit "Sample Purchase Inventory Sync";
    begin
        State.LockTable();

        State.Get('SETUP');

        if State.Phase <> State.Phase::MapLegacy then
            Error(
                'Manual legacy linking is allowed only during Map legacy phase.');

        Inventory.Get(InventoryNo);

        if not IsNullGuid(Inventory."Source Purchase ID") then
            Error(
                'This inventory record already has a source link.');

        Source.Get(SourceNo);

        Sync.LinkLegacy(Inventory, Source);
    end;

    procedure KeepLegacyStandalone(
        InventoryNo: Code[20])
    var
        State: Record "AIRIQ Inventory Sync State";
        Inventory: Record "Airline Inventory Payment Due";
    begin
        State.LockTable();

        State.Get('SETUP');

        if State.Phase <> State.Phase::MapLegacy then
            Error(
                'Standalone review is allowed only during Map legacy phase.');

        Inventory.Get(InventoryNo);

        if not IsNullGuid(Inventory."Source Purchase ID") then
            Error(
                'This inventory record is already linked to Sample Purchase.');

        Inventory."Keep Standalone" := true;

        Inventory.Modify(false);
    end;
}