codeunit 50690 "AIRIQ Deposit Vendor Mapping"
{
    procedure FetchVendor(VendorNo: Text): Text
    var
        VendorRec: Record Vendor;
        StateRec: Record State;
        Result: JsonObject;
        ResultText: Text;
        StateName: Text;
    begin
        Result.Add('requestNo', VendorNo);
        if (VendorNo = '') or (StrLen(VendorNo) > MaxStrLen(VendorRec."No.")) then begin
            Result.Add('ok', false);
            Result.Add('message', 'Enter a valid Vendor No.');
        end else
            if VendorRec.Get(CopyStr(VendorNo, 1, MaxStrLen(VendorRec."No."))) then begin
                if VendorRec."State Code" <> '' then
                    if StateRec.Get(VendorRec."State Code") then
                        StateName := StateRec.Description;
                Result.Add('ok', true);
                Result.Add('airline', VendorRec.Name);
                Result.Add('airlineState', StateName);
            end else begin
                Result.Add('ok', false);
                Result.Add('message', 'Vendor not found.');
            end;
        Result.WriteTo(ResultText);
        exit(ResultText);
    end;
}
