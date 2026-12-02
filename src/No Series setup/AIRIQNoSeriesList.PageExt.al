pageextension 50738 "AIRIQ No Series Navigation" extends "No. Series"
{
    actions
    {
        addlast(Processing)
        {
            action(AIRIQNoSeriesMappings)
            {
                Caption = 'AIRIQ Number Series Setup';
                ApplicationArea = All;
                Image = Setup;
                RunObject = page "AIRIQ No Series Setup";
            }
        }
    }
}
