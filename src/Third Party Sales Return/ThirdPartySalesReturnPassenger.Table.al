
table 50468 "TP Sales Return Passenger"
{
    Caption = 'Third Party Sales Return Passenger';
    DataClassification = CustomerContent;
    DrillDownPageId = "TP Sales Return Passenger List";
    LookupPageId = "TP Sales Return Passenger List";

    fields
    {
        field(1; "Return No."; Code[50])
        {
            Caption = 'Return No.';
            Editable = false;
        }
        field(2; PNR; Text[50])
        {
            Caption = 'PNR';
            Editable = false;
        }
        field(3; "SL No."; Code[20])
        {
            Caption = 'Serial No.';
            Editable = false;
        }
        field(4; "Passenger Name"; Text[100])
        {
            Caption = 'Passenger Name';
        }
        field(5; ID; BigInteger)
        {
            Caption = 'Passenger ID';
        }
        field(6; Type; Text[50])
        {
            Caption = 'Passenger Type';
        }
    }

    keys
    {
        key(PK; "Return No.", PNR, "SL No.")
        {
            Clustered = true;
        }
        key(SLNoLookup; "SL No.")
        {
            Unique = true;
        }
    }
    trigger OnInsert()
    var
        ExistingPassenger: Record "TP Sales Return Passenger";
        AIRIQSeries: Codeunit "AIRIQ Dynamic No Series";
    begin
        TestField("Return No.");
        TestField(PNR);
        ExistingPassenger.LockTable();
        // Always allocate here; Init() does not clear primary-key fields.
        "SL No." := AIRIQSeries.GetNextNo('TP-RETURN-PASSENGER');
        TestField("SL No.");
        ExistingPassenger.SetRange("SL No.", "SL No.");
        if not ExistingPassenger.IsEmpty() then
            Error('Passenger Serial No. %1 already exists. Check the No. Series setup.', "SL No.");
    end;
}
