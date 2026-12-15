
pageextension 50421 "Airline Commission Navigation" extends "Business Manager Role Center"
{
    actions
    {
        addlast(Action39)
        {
            group(AirlineCommissionCalculator)
            {
                Caption = 'Airline Commission Calculator';

                action(PLB)
                {
                    ApplicationArea = All;
                    Caption = 'PLB';
                    RunObject = page "PLB";
                    ToolTip = 'Open the PLB Statement.';
                }

                action(MLB)
                {
                    ApplicationArea = All;
                    Caption = 'MLB';
                    RunObject = page "MLB";
                    ToolTip = 'Open the MLB Statement.';
                }

                action(AnnualPLB)
                {
                    ApplicationArea = All;
                    Caption = 'Annual PLB';
                    RunObject = page "Annual PLB";
                    ToolTip = 'Open the Annual PLB Statement.';
                }

                action(TargetIncentive)
                {
                    ApplicationArea = All;
                    Caption = 'Target Incentive';
                    RunObject = page "Target Incentive";
                    ToolTip = 'Open the Target Incentive Statement.';
                }

                action(CashBack)
                {
                    ApplicationArea = All;
                    Caption = 'Cashback';
                    RunObject = page "Cash Back";
                    ToolTip = 'Open the Cashback Statement.';
                }

                action(CMFTFFE)
                {
                    ApplicationArea = All;
                    Caption = 'CMF/TFEE';
                    RunObject = page "CMF TFFE";
                    ToolTip = 'Open the CMF/TFEE Statement.';
                }

                action(DepositIncentive)
                {
                    ApplicationArea = All;
                    Caption = 'Deposit Incentive';
                    RunObject = page "Deposit Incentive Statement";
                    ToolTip = 'Open the Deposit Incentive Statement.';
                }
            }
        }
    }
}
