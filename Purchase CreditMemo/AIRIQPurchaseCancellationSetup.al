tableextension 50737 "AIRIQ Purch Cancellation Setup" extends "Purchases & Payables Setup"
{
    fields
    {
        field(50737; "Purchase Cancellation G/L"; Code[20])
        {
            Caption = 'Cancellation Charges G/L Account for Purchase';
            DataClassification = CustomerContent;
            TableRelation = "G/L Account"."No.";
        }
    }
}

pageextension 50737 "AIRIQ Purch Cancel Setup Page" extends "Purchases & Payables Setup"
{
    layout
    {
        addafter("Posted Credit Memo Nos.")
        {
            field("Purchase Cancellation G/L"; Rec."Purchase Cancellation G/L")
            {
                ApplicationArea = All;
                ToolTip = 'Specifies the G/L account for purchase credit memo cancellation charges.';
            }
        }
    }
}
