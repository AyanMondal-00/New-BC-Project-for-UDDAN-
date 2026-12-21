
table 50404 "Own Sales Passenger Name"
{
    Caption = 'Own Sales Passenger Name';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Ref No./AQ Number"; BigInteger)
        {
            Caption = 'Ref No./AQ Number';
            DataClassification = CustomerContent;
        }

        field(2; PNR; Text[10])
        {
            Caption = 'PNR';
            DataClassification = SystemMetadata;
        }

        field(3; "SL No."; Code[20])
        {
            Caption = 'Serial No.';
            Editable = false;
            DataClassification = SystemMetadata;
        }

        field(4; "Passenger Name"; Text[100])
        {
            Caption = 'Passenger Name';
            DataClassification = CustomerContent;
        }

        field(5; ID; BigInteger)
        {
            Caption = 'Passenger ID';
            DataClassification = CustomerContent;
        }

        field(6; Type; Text[50])
        {
            Caption = 'Passenger Type';
            DataClassification = CustomerContent;
        }

        field(10; "Invoice Number"; Code[50])
        {
            Caption = 'Invoice Number';
            DataClassification = CustomerContent;
            ObsoleteState = Pending;
            ObsoleteReason = 'Field is obsolete. Replaced by Ref No./AQ Number.';
        }

        field(13; "Source Position"; Integer)
        {
            Caption = 'API Source Position';
            DataClassification = CustomerContent;
            Editable = false;
        }
    }

    keys
    {
        key(PK; "Ref No./AQ Number", PNR, "SL No.")
        {
            Clustered = true;
        }

        key(SLNoLookup; "SL No.")
        {
            Unique = true;
        }
        key(SourcePosition; "Ref No./AQ Number", PNR, "Source Position")
        {
            Unique = true;
        }
    }
    trigger OnInsert()
    var
        ExistingPassenger: Record "Own Sales Passenger Name";
        AIRIQSeries: Codeunit "AIRIQ Dynamic No Series";
    begin
        ExistingPassenger.LockTable();
        // API array position is independent of the configurable serial number.
        ExistingPassenger.SetRange("Ref No./AQ Number", "Ref No./AQ Number");
        ExistingPassenger.SetRange(PNR, PNR);
        if "Source Position" = 0 then begin
            "Source Position" := 1;
            ExistingPassenger.SetRange("Source Position", "Source Position");
            while not ExistingPassenger.IsEmpty() do begin
                "Source Position" += 1;
                ExistingPassenger.SetRange("Source Position", "Source Position");
            end;
        end;
        if "Source Position" < 1 then
            Error('Source Position must be positive.');
        ExistingPassenger.SetRange("Source Position", "Source Position");
        if not ExistingPassenger.IsEmpty() then
            Error('Passenger source position %1 already exists for this reference and PNR.', "Source Position");
        ExistingPassenger.Reset();
        // Always allocate here; Init() does not clear primary-key fields.
        "SL No." := AIRIQSeries.GetNextNo('OWN-SALES-PASSENGER');
        TestField("SL No.");
        ExistingPassenger.SetRange("SL No.", "SL No.");
        if not ExistingPassenger.IsEmpty() then
            Error('Passenger Serial No. %1 already exists. Check the No. Series setup.', "SL No.");
    end;
}
