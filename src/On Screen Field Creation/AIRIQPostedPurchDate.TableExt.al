tableextension 50749 "AIRIQ Posted Purch Date Ext" extends "Purch. Inv. Header"
{
    fields
    {
        field(50748; "Travel Date"; DateTime)
        {
            Caption = 'Travel Date';
            FieldClass = FlowField;
            Editable = false;

            CalcFormula = lookup("Purch. Inv. Line"."Sample Travel Date"
                where("Document No." = field("No.")));
        }

        field(50749; "Entry Date"; DateTime)
        {
            Caption = 'Entry Date';
            FieldClass = FlowField;
            Editable = false;

            CalcFormula = lookup("Purch. Inv. Line"."Sample Entry Date"
                where("Document No." = field("No.")));
        }

        field(50750; "PNR"; Text[100])
        {
            Caption = 'PNR';
            FieldClass = FlowField;
            Editable = false;

            CalcFormula = lookup("Purch. Inv. Line".Description
                where(
                    "Document No." = field("No."),
                    Type = const(Item)
                ));
        }
    }
}