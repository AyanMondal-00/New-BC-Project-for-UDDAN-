
codeunit 50704 "AIRIQ TP SR Excel Export"
{
    procedure ExportToExcel(var SelectedSales: Record "Third Party Sales Return")
    var
        ExcelBuffer: Record "Excel Buffer" temporary;
        Sales: Record "Third Party Sales Return";
        Passenger: Record "TP Sales Return Passenger";
        PassengerNames: Text;
        PassengerIDs: Text;
        PassengerTypes: Text;
        RowCount: Integer;
        PassengerCount: Integer;
        FileName: Text;
    begin
        Sales.Copy(SelectedSales);

        if Sales.IsEmpty() then begin
            Message('No Third Party Sales Return records found to export.');
            exit;
        end;

        ExcelBuffer.DeleteAll();
        AddHeaders(ExcelBuffer);

        if Sales.FindSet() then
            repeat
                Clear(PassengerNames);
                Clear(PassengerIDs);
                Clear(PassengerTypes);
                PassengerCount := 0;

                Passenger.Reset();
                Passenger.SetCurrentKey(
                    "Return No.", PNR, "SL No.");

                Passenger.SetRange(
                    "Return No.",
                    Sales."Return No.");

                Passenger.SetRange(PNR, Sales.PNR);

                if Passenger.FindSet() then
                    repeat
                        AppendValue(
                            PassengerNames,
                            Passenger."Passenger Name", PassengerCount);

                        AppendValue(
                            PassengerIDs,
                            Format(Passenger.ID, 0, 9), PassengerCount);

                        AppendValue(
                            PassengerTypes,
                            Passenger.Type, PassengerCount);
                        PassengerCount += 1;
                    until Passenger.Next() = 0;

                ExcelBuffer.NewRow();

                AddText(ExcelBuffer, FormatBoolean(Sales."Select"));
                AddText(ExcelBuffer, FormatBoolean(Sales."Sales Credit Memo Created"));
                AddText(ExcelBuffer, Sales."Serial No.");
                AddDateTime(ExcelBuffer, Sales."Entry Date");
                AddText(ExcelBuffer, Sales."Bill No.");
                AddText(ExcelBuffer, Sales."Invoice No.");
                AddText(ExcelBuffer, Sales."Return No.");
                AddText(ExcelBuffer, Sales."Agency ID");
                AddText(ExcelBuffer, Sales."A/C Name");
                AddText(ExcelBuffer, Sales."Country");
                AddText(ExcelBuffer, Sales."State");
                AddText(ExcelBuffer, Sales."City");
                AddText(ExcelBuffer, Sales."Sector");
                AddText(ExcelBuffer, Sales."Type");
                AddDateTime(ExcelBuffer, Sales."Travel Date");
                AddTime(ExcelBuffer, Sales."Flight Time");
                AddText(ExcelBuffer, Sales."Airline");
                AddText(ExcelBuffer, Sales."Airline Code");
                AddText(ExcelBuffer, Sales."PNR");
                AddText(ExcelBuffer, PassengerNames);
                AddText(ExcelBuffer, PassengerIDs);
                AddText(ExcelBuffer, PassengerTypes);
                AddText(ExcelBuffer, Sales."Narration");
                ExcelBuffer.AddColumn(Sales."PAX", false, '', false, false, false, '0', ExcelBuffer."Cell Type"::Number);
                AddNumber(ExcelBuffer, Sales."RATE");
                AddNumber(ExcelBuffer, Sales."Sold Value");
                AddNumber(ExcelBuffer, Sales."XXLN Charges");
                AddNumber(ExcelBuffer, Sales."Refund Amount");
                AddText(ExcelBuffer, Sales."Sale Type");
                AddText(ExcelBuffer, Sales."Supplier");

                RowCount += 1;
            until Sales.Next() = 0;

        ExcelBuffer.CreateNewBook('Third Party Sales Return');
        ExcelBuffer.WriteSheet(
            'Third Party Sales Return Export',
            CompanyName(),
            UserId());

        ExcelBuffer.CloseBook();

        FileName := 'Third_Party_Sales_Return_Export.xlsx';
        ExcelBuffer.SetFriendlyFilename(FileName);
        ExcelBuffer.OpenExcel();

        Message(
            '%1 Third Party Sales Return record(s) prepared for Excel export.',
            RowCount);
    end;

    local procedure AddHeaders(
        var ExcelBuffer: Record "Excel Buffer" temporary)
    begin
        ExcelBuffer.NewRow();

        AddHeader(ExcelBuffer, 'Select');
        AddHeader(ExcelBuffer, 'Sales Credit Memo Created');
        AddHeader(ExcelBuffer, 'Serial No.');
        AddHeader(ExcelBuffer, 'Entry Date');
        AddHeader(ExcelBuffer, 'Bill No.');
        AddHeader(ExcelBuffer, 'Invoice No.');
        AddHeader(ExcelBuffer, 'Return No.');
        AddHeader(ExcelBuffer, 'Agency ID');
        AddHeader(ExcelBuffer, 'A/C Name');
        AddHeader(ExcelBuffer, 'Country');
        AddHeader(ExcelBuffer, 'State');
        AddHeader(ExcelBuffer, 'City');
        AddHeader(ExcelBuffer, 'Sector');
        AddHeader(ExcelBuffer, 'Type');
        AddHeader(ExcelBuffer, 'Travel Date');
        AddHeader(ExcelBuffer, 'Time');
        AddHeader(ExcelBuffer, 'Airline');
        AddHeader(ExcelBuffer, 'Airline Code');
        AddHeader(ExcelBuffer, 'PNR');
        AddHeader(ExcelBuffer, 'View Passenger');
        AddHeader(ExcelBuffer, 'Passenger ID');
        AddHeader(ExcelBuffer, 'Passenger Type');
        AddHeader(ExcelBuffer, 'Narration');
        AddHeader(ExcelBuffer, 'PAX');
        AddHeader(ExcelBuffer, 'RATE');
        AddHeader(ExcelBuffer, 'Sold Value');
        AddHeader(ExcelBuffer, 'XXLN Charges');
        AddHeader(ExcelBuffer, 'Refund Amount');
        AddHeader(ExcelBuffer, 'Sale Type');
        AddHeader(ExcelBuffer, 'Supplier');
    end;

    local procedure AddHeader(
        var ExcelBuffer: Record "Excel Buffer" temporary;
        Value: Text)
    begin
        ExcelBuffer.AddColumn(
            Value,
            false,
            '',
            true,
            false,
            false,
            '',
            ExcelBuffer."Cell Type"::Text);
    end;

    local procedure AddText(
        var ExcelBuffer: Record "Excel Buffer" temporary;
        Value: Text)
    begin
        ExcelBuffer.AddColumn(
            Value,
            false,
            '',
            false,
            false,
            false,
            '',
            ExcelBuffer."Cell Type"::Text);
    end;

    local procedure AddNumber(
        var ExcelBuffer: Record "Excel Buffer" temporary;
        Value: Decimal)
    begin
        ExcelBuffer.AddColumn(
            Value,
            false,
            '',
            false,
            false,
            false,
            '0.00',
            ExcelBuffer."Cell Type"::Number);
    end;

    local procedure AddDateTime(
        var ExcelBuffer: Record "Excel Buffer" temporary;
        Value: DateTime)
    begin
        if Value = 0DT then begin
            AddText(ExcelBuffer, '');
            exit;
        end;

        AddText(
            ExcelBuffer,
            Format(Value, 0, '<Day,2>-<Month,2>-<Year4> <Hours24,2>:<Minutes,2>'));
    end;

    local procedure AddTime(
        var ExcelBuffer: Record "Excel Buffer" temporary;
        Value: Time)
    begin
        if Value = 0T then
            AddText(ExcelBuffer, '')
        else
            AddText(ExcelBuffer, Format(Value, 0, '<Hours24,2>:<Minutes,2>:<Seconds,2>'));
    end;

    local procedure AppendValue(
        var ResultText: Text;
        NewValue: Text;
        PassengerCount: Integer)
    begin
        if PassengerCount > 0 then
            ResultText += ',';

        ResultText += NewValue;
    end;

    local procedure FormatBoolean(Value: Boolean): Text
    begin
        if Value then
            exit('Yes');

        exit('No');
    end;
}
