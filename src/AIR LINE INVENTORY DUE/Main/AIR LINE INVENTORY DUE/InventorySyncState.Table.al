table 50741 "AIRIQ Inventory Sync State"
{
    DataClassification = CustomerContent;
    Caption = 'Inventory Sync State';

    fields
    {
        field(1; Code; Code[10])
        {
        }

        field(2; Phase; Option)
        {
            OptionMembers =
                MapLegacy,
                SyncSource,
                BuildSummary,
                Ready,
                ClearContribution,
                ClearPNR,
                ClearAirline;

            OptionCaption =
                'Map legacy,Sync source,Build summary,Ready,Clear contributions,Clear PNR,Clear airline';
        }

        field(3; "Last Serial No."; Code[20])
        {
        }

        field(4; "Batch Size"; Integer)
        {
            MinValue = 1;
            MaxValue = 50000;
            InitValue = 1000;
        }

        field(5; "Processed Records"; BigInteger)
        {
        }

        field(6; "Last Batch At"; DateTime)
        {
        }

        field(7; "Last Sync At"; DateTime)
        {
        }
    }

    keys
    {
        key(PK; Code)
        {
            Clustered = true;
        }
    }
}