tableextension 50521 "AIRIQ Purch Type Header" extends "Purchase Header"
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
