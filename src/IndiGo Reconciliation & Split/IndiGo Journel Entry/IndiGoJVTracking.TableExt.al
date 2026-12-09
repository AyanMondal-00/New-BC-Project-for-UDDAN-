tableextension 50744 "AIRIQ IndiGo JV Tracking" extends "IndiGo Reconciliation"
{
    fields
    {
        field(50744; "JV Created"; Boolean) { DataClassification = CustomerContent; Editable = false; }
        field(50745; "JV Document No."; Code[20]) { DataClassification = CustomerContent; Editable = false; }
        field(50746; "JV Journal Template"; Code[10]) { DataClassification = CustomerContent; Editable = false; }
        field(50747; "JV Journal Batch"; Code[10]) { DataClassification = CustomerContent; Editable = false; }
        field(50748; "JV Journal Line No."; Integer) { DataClassification = CustomerContent; Editable = false; }
    }
    trigger OnBeforeDelete()
    begin
        if Rec."JV Created" then
            Error('A journal voucher has already been created for reconciliation entry %1. Deletion is blocked to preserve the source reference.', Rec."SL. No.");
    end;
}
