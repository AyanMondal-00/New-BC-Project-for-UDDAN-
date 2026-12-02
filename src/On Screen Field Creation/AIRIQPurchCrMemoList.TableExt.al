tableextension 50711 "AIRIQ Purch Cr Memo List Ext" extends "Purchase Header"
{
    fields
    {
        field(50711; "AIRIQ Return PNR"; Text[50])
        {
            Caption = 'PNR';
            FieldClass = FlowField;
            Editable = false;

            CalcFormula = lookup("Purchase Line"."AIRIQ PNR"
                where(
                    "Document Type" = field("Document Type"),
                    "Document No." = field("No."),
                    Type = const(Item)
                ));
        }

        field(50712; "AIRIQ Return Travel Date"; DateTime)
        {
            Caption = 'Travel Date';
            FieldClass = FlowField;
            Editable = false;

            CalcFormula = lookup("Purchase Line"."Sample Travel Date"
                where(
                    "Document Type" = field("Document Type"),
                    "Document No." = field("No."),
                    Type = const(Item)
                ));
        }

        field(50713; "AIRIQ Return Entry Date"; DateTime)
        {
            Caption = 'Entry Date';
            FieldClass = FlowField;
            Editable = false;

            CalcFormula = lookup("Purchase Line"."Sample Entry Date"
                where(
                    "Document Type" = field("Document Type"),
                    "Document No." = field("No."),
                    Type = const(Item)
                ));
        }
    }
}