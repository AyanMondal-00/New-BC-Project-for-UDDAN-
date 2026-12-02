pageextension 50746 "AIRIQ Purch Invoice List Ext" extends "Purchase Invoices"
{
    layout
    {
        addafter("Vendor Invoice No.")
        {
            field(AIRIQPNR; Rec.PNR)
            {
                ApplicationArea = All;
                Caption = 'PNR';
                Editable = false;
                Visible = true;

                ToolTip = 'Specifies the PNR from the purchase invoice line.';
            }

            field(AIRIQTravelDate; Rec."Travel Date")
            {
                ApplicationArea = All;
                Caption = 'Travel Date';
                Editable = false;
                Visible = true;

                ToolTip = 'Specifies the travel date from the purchase invoice line.';
            }

            field(AIRIQEntryDate; Rec."Entry Date")
            {
                ApplicationArea = All;
                Caption = 'Entry Date';
                Editable = false;
                Visible = true;

                ToolTip = 'Specifies the entry date from the purchase invoice line.';
            }
        }
    }
}