
table 50428 "Target Incentive"
{
    Caption = 'Target Incentive';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Serial No."; Code[20])
        {
            Caption = 'Serial No.';
            DataClassification = SystemMetadata;
            Editable = false;
        }

        field(2; "PNR"; Text[50])
        {
            Caption = 'PNR';
            DataClassification = CustomerContent;
        }

        field(3; "Airline"; Text[100])
        {
            Caption = 'Airline';
            DataClassification = CustomerContent;
        }

        field(4; "Airline IDs"; Text[250])
        {
            Caption = 'Airline IDs';
            DataClassification = CustomerContent;
        }

        field(5; "Type"; Text[100])
        {
            Caption = 'Type';
            DataClassification = CustomerContent;
        }

        field(6; "Basis"; Text[100])
        {
            Caption = 'Basis';
            DataClassification = CustomerContent;
        }

        field(7; "Period"; Text[250])
        {
            Caption = 'Period';
            DataClassification = CustomerContent;
        }

        field(8; "Commission Base"; Decimal)
        {
            Caption = 'Commission Base';
            DecimalPlaces = 2 : 2;
            DataClassification = CustomerContent;
        }

        field(9; "Percent"; Decimal)
        {
            Caption = 'Percent';
            DecimalPlaces = 2 : 4;
            DataClassification = CustomerContent;
        }

        field(10; "Commission Amount"; Decimal)
        {
            Caption = 'Commission Amount';
            DecimalPlaces = 2 : 2;
            DataClassification = CustomerContent;
        }

        field(11; "GST Percent"; Decimal)
        {
            Caption = 'GST Percent';
            DecimalPlaces = 2 : 4;
            DataClassification = CustomerContent;
        }

        field(12; "GST Type"; Text[50])
        {
            Caption = 'GST Type';
            DataClassification = CustomerContent;
        }

        field(13; "GST"; Decimal)
        {
            Caption = 'GST';
            DecimalPlaces = 2 : 2;
            DataClassification = CustomerContent;
        }

        field(14; "Invoice Amount"; Decimal)
        {
            Caption = 'Invoice Amount';
            DecimalPlaces = 2 : 2;
            DataClassification = CustomerContent;
        }

        field(15; "TDS Percent"; Decimal)
        {
            Caption = 'TDS Percent';
            DecimalPlaces = 2 : 4;
            DataClassification = CustomerContent;
        }

        field(16; "TDS"; Decimal)
        {
            Caption = 'TDS';
            DecimalPlaces = 2 : 2;
            DataClassification = CustomerContent;
        }

        field(17; "Net Receivable"; Decimal)
        {
            Caption = 'Net Receivable';
            DecimalPlaces = 2 : 2;
            DataClassification = CustomerContent;
        }

        field(18; "Received On"; Date)
        {
            Caption = 'Received On';
            DataClassification = CustomerContent;

            trigger OnValidate()
            begin
                UpdateStatus();
            end;
        }

        field(19; "Received In"; Text[100])
        {
            Caption = 'Received In';
            DataClassification = CustomerContent;
        }

        field(20; "Status"; Text[100])
        {
            Caption = 'Status';
            DataClassification = CustomerContent;
            Editable = false;
        }
        field(21; "Vendor No."; Code[20])
        {
            DataClassification = CustomerContent;
            TableRelation = Vendor."No.";
            Editable = false;
        }
        field(22; "Vendor Posting Group"; Code[20])
        {
            DataClassification = CustomerContent;
            TableRelation = "Vendor Posting Group".Code;
            Editable = false;
        }

    }

    keys
    {
        key(PK; "Serial No.")
        {
            Clustered = true;
        }
    }

    trigger OnInsert()
    begin
        if "Serial No." = '' then
            GenerateSerialNo();

        UpdateStatus();
    end;

    trigger OnModify()
    begin
        UpdateStatus();
    end;

    procedure UpdateStatus()
    begin
        if "Received On" <> 0D then
            "Status" := 'Received'
        else
            "Status" := 'Pending';
    end;

    local procedure GenerateSerialNo()
    var
        AIRIQSeries: Codeunit "AIRIQ Dynamic No Series";
        ExistingStatement: Record "Target Incentive";
        NextSerialNo: Code[20];
    begin
        NextSerialNo := AIRIQSeries.GetNextNo('COMMISSION-TARGET-INC');
        if NextSerialNo = '' then
            Error('No. Series returned a blank serial number for Target Incentive Statement.');
        if ExistingStatement.Get(NextSerialNo) then
            Error('Target Incentive Statement Serial No. %1 already exists. Check the Active No. Series for COMMISSION-TARGET-INC.', NextSerialNo);
        "Serial No." := NextSerialNo;
    end;
}
