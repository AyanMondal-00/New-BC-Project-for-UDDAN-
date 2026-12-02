tableextension 50746 "AIRIQ Purch Invoice Fields" extends "Purchase Header"
{
    fields
    {
        field(50745; "Travel Date"; DateTime)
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

        field(50746; "Entry Date"; DateTime)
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

        field(50747; "PNR"; Text[100])
        {
            Caption = 'PNR';
            FieldClass = FlowField;
            Editable = false;

            CalcFormula = lookup("Purchase Line".Description
                where(
                    "Document Type" = field("Document Type"),
                    "Document No." = field("No."),
                    Type = const(Item)
                ));
        }
    }
}