codeunit 50354 "AIRIQ SP Audit Cleanup"
{
    // Schedule this codeunit with a standard Business Central Job Queue entry.
    trigger OnRun()
    var
        Setup: Record "AIRIQ SP Audit Setup";
        Header: Record "AIRIQ SP Action Log";
        Detail: Record "AIRIQ SP Action Error";
        Cutoff: DateTime;
    begin
        if not Setup.Get('') then
            exit;
        if not Setup."Cleanup Enabled" then
            exit;
        Setup.TestField("Retention Days");
        Cutoff := CreateDateTime(CalcDate(StrSubstNo('<-%1D>', Setup."Retention Days"), Today()), 0T);
        Header.SetFilter("Started At", '<%1', Cutoff);
        Header.SetFilter(Status, '<>%1&<>%2', Header.Status::Running, Header.Status::Interrupted);
        if Header.FindSet(false) then
            repeat
                Detail.SetRange("Action Log Entry No.", Header."Entry No.");
                Detail.DeleteAll(true);
                Header.Delete(true);
            until Header.Next() = 0;
    end;
}
