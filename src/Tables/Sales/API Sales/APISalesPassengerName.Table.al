
table 50405 "API Sales Passenger Name"
{
    Caption = 'API Sales Passenger Name';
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
            Caption = 'ID';
            DataClassification = CustomerContent;
        }

        field(6; Type; Text[50])
        {
            Caption = 'Type';
            DataClassification = CustomerContent;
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
    }
    trigger OnInsert()
    var
        ExistingPassenger: Record "API Sales Passenger Name";
        AIRIQSeries: Codeunit "AIRIQ Dynamic No Series";
    begin
        ExistingPassenger.LockTable();
        // Always allocate here; Init() does not clear primary-key fields.
        "SL No." := AIRIQSeries.GetNextNo('API-SALES-PASSENGER');
        TestField("SL No.");
        ExistingPassenger.SetRange("SL No.", "SL No.");
        if not ExistingPassenger.IsEmpty() then
            Error('Passenger Serial No. %1 already exists. Check the No. Series setup.', "SL No.");
    end;
}
