pageextension 50524 "AIRIQ Purch Type Posted Page" extends "Posted Purchase Invoice"
{
    layout
    {
        addlast(General)
        {
            field(AIRIQPurchaseType; Rec."Purchase Type")
            {
                ApplicationArea = All;
                Caption = 'Purchase Type';
                Editable = false;
                ToolTip = 'Specifies the purchase source classification.';
            }
        }
    }
}
