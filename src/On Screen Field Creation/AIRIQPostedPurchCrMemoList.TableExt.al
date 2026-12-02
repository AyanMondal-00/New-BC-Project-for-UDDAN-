tableextension 50712 "AIRIQ Posted Cr Memo List Ext" extends "Purch. Cr. Memo Hdr."
{
    fields
    {
        field(50711; "AIRIQ Return PNR"; Text[50])
        {
            Caption = 'PNR';
            FieldClass = FlowField;
            Editable = false;

            CalcFormula = lookup("Purch. Cr. Memo Line"."AIRIQ PNR"
                where(
                    "Document No." = field("No."),
                    Type = const(Item)
                ));
        }

        field(50712; "AIRIQ Return Travel Date"; DateTime)
        {
            Caption = 'Travel Date';
            FieldClass = FlowField;
            Editable = false;

            CalcFormula = lookup("Purch. Cr. Memo Line"."Sample Travel Date"
                where(
                    "Document No." = field("No."),
                    Type = const(Item)
                ));
        }

        field(50713; "AIRIQ Return Entry Date"; DateTime)
        {
            Caption = 'Entry Date';
            FieldClass = FlowField;
            Editable = false;

            CalcFormula = lookup("Purch. Cr. Memo Line"."Sample Entry Date"
                where(
                    "Document No." = field("No."),
                    Type = const(Item)
                ));
        }
    }
}