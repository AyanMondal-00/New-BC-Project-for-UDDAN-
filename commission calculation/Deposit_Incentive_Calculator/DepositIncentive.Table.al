table 50690 "Deposit Incentive"
{
    Caption = 'Deposit Incentive';
    DataClassification = CustomerContent;
    fields
    {
        field(1; "Serial No."; Code[20])
        {
            Caption = 'Serial No.';
            DataClassification = CustomerContent;
            Editable = false;
        }
        field(2; "Ref"; Text[50])
        {
            Caption = 'Ref';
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
        field(5; "Date Range"; Text[250])
        {
            Caption = 'Date Range';
            DataClassification = CustomerContent;
        }
        field(6; "Base Amount"; Decimal)
        {
            Caption = 'Base Amount';
            DataClassification = CustomerContent;
            DecimalPlaces = 2 : 2;
        }
        field(7; "Calculation"; Text[100])
        {
            Caption = 'Calculation';
            DataClassification = CustomerContent;
        }
        field(8; "Incentive Amount"; Decimal)
        {
            Caption = 'Incentive Amount';
            DataClassification = CustomerContent;
            DecimalPlaces = 2 : 2;
        }
        field(9; "GST Percent"; Decimal)
        {
            Caption = 'GST Percent';
            DataClassification = CustomerContent;
            DecimalPlaces = 2 : 4;
        }
        field(10; "GST Type"; Text[50])
        {
            Caption = 'GST Type';
            DataClassification = CustomerContent;
        }
        field(11; "GST"; Decimal)
        {
            Caption = 'GST';
            DataClassification = CustomerContent;
            DecimalPlaces = 2 : 2;
        }
        field(12; "Invoice Amount"; Decimal)
        {
            Caption = 'Invoice Amount';
            DataClassification = CustomerContent;
            DecimalPlaces = 2 : 2;
        }
        field(13; "TDS Percent"; Decimal)
        {
            Caption = 'TDS Percent';
            DataClassification = CustomerContent;
            DecimalPlaces = 2 : 4;
        }
        field(14; "TDS"; Decimal)
        {
            Caption = 'TDS';
            DataClassification = CustomerContent;
            DecimalPlaces = 2 : 2;
        }
        field(15; "Net Receivable"; Decimal)
        {
            Caption = 'Net Receivable';
            DataClassification = CustomerContent;
            DecimalPlaces = 2 : 2;
        }
        field(16; "Received On"; Date)
        {
            Caption = 'Received On';
            DataClassification = CustomerContent;
            trigger OnValidate()
            begin
                UpdateStatus();
            end;
        }
        field(17; "Received In"; Text[100])
        {
            Caption = 'Received In';
            DataClassification = CustomerContent;
        }
        field(18; "Status"; Text[100])
        {
            Caption = 'Status';
            DataClassification = CustomerContent;
            Editable = false;
        }
    }
    keys
    {
        key(PK; "Serial No.") { Clustered = true; }
    }
    trigger OnInsert()
    begin
        if "Serial No." = '' then
            GenerateSerialNo();
        UpdateStatus();
    end;

    local procedure GenerateSerialNo()
    var
        AIRIQSeries: Codeunit "AIRIQ Dynamic No Series";
        ExistingStatement: Record "Deposit Incentive";
        NextSerialNo: Code[20];
    begin
        NextSerialNo := AIRIQSeries.GetNextNo('COMMISSION-DEPOSIT-INC');
        if NextSerialNo = '' then
            Error('No. Series returned a blank serial number for Deposit Incentive Statement.');
        if ExistingStatement.Get(NextSerialNo) then
            Error('Deposit Incentive Statement Serial No. %1 already exists. Check the Active No. Series for COMMISSION-DEPOSIT-INC.', NextSerialNo);
        "Serial No." := NextSerialNo;
    end;

    trigger OnModify()
    begin
        UpdateStatus();
    end;
    local procedure UpdateStatus()
    begin
        if "Received On" = 0D then
            "Status" := 'Pending'
        else
            "Status" := 'Received';
    end;
}
