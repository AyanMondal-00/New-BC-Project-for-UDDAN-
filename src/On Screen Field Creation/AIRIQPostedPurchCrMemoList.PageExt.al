pageextension 50712 "AIRIQ Posted Cr Memo List Page" extends "Posted Purchase Credit Memos"
{
    layout
    {
        addafter("Due Date")
        {
            field(AIRIQReturnPNR; Rec."AIRIQ Return PNR")
            {
                ApplicationArea = All;
                Caption = 'PNR';
                Editable = false;
                Visible = true;

                ToolTip = 'Specifies the PNR from the posted purchase credit memo line.';
            }

            field(AIRIQReturnTravelDate; Rec."AIRIQ Return Travel Date")
            {
                ApplicationArea = All;
                Caption = 'Travel Date';
                Editable = false;
                Visible = true;

                ToolTip = 'Specifies the travel date from the posted purchase credit memo line.';
            }

            field(AIRIQReturnEntryDate; Rec."AIRIQ Return Entry Date")
            {
                ApplicationArea = All;
                Caption = 'Entry Date';
                Editable = false;
                Visible = true;

                ToolTip = 'Specifies the entry date from the posted purchase credit memo line.';
            }
        }
    }
}