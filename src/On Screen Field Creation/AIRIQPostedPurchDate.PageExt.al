pageextension 50749 "AIRIQ Posted Purch Date Page" extends "Posted Purchase Invoices"
{
    layout
    {
        addafter("Location Code")
        {

            field(AIRIQPNR; Rec.PNR)
            {
                ApplicationArea = All;
                Caption = 'PNR';
                Editable = false;
                Visible = true;

                ToolTip = 'Specifies the PNR from the posted purchase invoice line.';
            }
            field(TravelDate; Rec."Travel Date")
            {
                ApplicationArea = All;
                Caption = 'Travel Date';
                Editable = false;
                Visible = true;

                ToolTip = 'Specifies the travel date from the posted purchase invoice line.';
            }

            field(EntryDate; Rec."Entry Date")
            {
                ApplicationArea = All;
                Caption = 'Entry Date';
                Editable = false;
                Visible = true;

                ToolTip = 'Specifies the entry date from the posted purchase invoice line.';
            }
        }
    }
}