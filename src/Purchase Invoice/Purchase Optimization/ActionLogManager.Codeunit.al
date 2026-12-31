codeunit 50709 "AIRIQ SP Audit Manager"
{
    procedure StartAction(ActionType: Text[80]; SelectedCount: Integer): Integer
    var
        Header: Record "AIRIQ SP Action Log";
    begin
        Header.Init();
        Header."Action Type" := ActionType;
        Header."Triggered By" := CopyStr(UserId(), 1, MaxStrLen(Header."Triggered By"));
        Header."Company Name" := CopyStr(CompanyName(), 1, MaxStrLen(Header."Company Name"));
        Header."Started At" := CurrentDateTime();
        Header.Status := Header.Status::Running;
        Header."Selected Count" := SelectedCount;
        Header.Insert(true);
        // Persist action identity independently of later worker transaction failures.
        Commit();
        exit(Header."Entry No.");
    end;

    procedure StoreError(ActionEntryNo: Integer; SerialNo: Code[20]; PNRValue: Text[10]; ErrorText: Text; StackText: Text; ValidationError: Boolean)
    var
        Detail: Record "AIRIQ SP Action Error";
        OutStream: OutStream;
    begin
        Detail.Init();
        Detail."Action Log Entry No." := ActionEntryNo;
        Detail."Serial No." := SerialNo;
        Detail.PNR := PNRValue;
        Detail."Occurred At" := CurrentDateTime();
        Detail."Error Message" := CopyStr(ErrorText, 1, MaxStrLen(Detail."Error Message"));
        if ValidationError then
            Detail."Error Category" := Detail."Error Category"::Validation
        else
            Detail."Error Category" := Detail."Error Category"::Processing;
        Detail."Error Call Stack".CreateOutStream(OutStream, TextEncoding::UTF8);
        OutStream.WriteText(StackText);
        Detail.Insert(true);
        Commit();
    end;

    procedure FinishAction(ActionEntryNo: Integer; Created: Integer; Reused: Integer; Skipped: Integer; Failed: Integer; LastSerial: Code[20]; LastErrorText: Text)
    var
        Header: Record "AIRIQ SP Action Log";
    begin
        Header.Get(ActionEntryNo);
        Header."Created Count" := Created;
        Header."Reused Count" := Reused;
        Header."Skipped Count" := Skipped;
        Header."Failed Count" := Failed;
        Header."Last Processed Serial No." := LastSerial;
        Header."Last Error" := CopyStr(LastErrorText, 1, MaxStrLen(Header."Last Error"));
        Header."Completed At" := CurrentDateTime();
        if Failed > 0 then begin
            if (Created + Reused) > 0 then
                Header.Status := Header.Status::"Completed with Errors"
            else
                Header.Status := Header.Status::Failed;
        end else
            Header.Status := Header.Status::Completed;
        Header.Modify(true);
        Commit();
    end;
}
