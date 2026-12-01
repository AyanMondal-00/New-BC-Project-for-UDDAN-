tableextension 50522 "AIRIQ Purch Type Posted" extends "Purch. Inv. Header"
{
    fields
    {
        field(50520; "Purchase Type"; Enum "AIRIQ Purchase Type")
        {
            Caption = 'Purchase Type';
            DataClassification = CustomerContent;
        }
    }
}
