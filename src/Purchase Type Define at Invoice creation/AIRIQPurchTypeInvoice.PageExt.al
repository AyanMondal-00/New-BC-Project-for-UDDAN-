pageextension 50523 "AIRIQ Purch Type Invoice" extends "Purchase Invoice"
{
    layout
    {
        addlast(General)
        {
            field(AIRIQPurchaseType; Rec."Purchase Type")
            {
                ApplicationArea = All;
                Caption = 'Purchase Type';
                Editable = true;
                ToolTip = 'Specifies the purchase source classification.';
            }
        }
    }
}
