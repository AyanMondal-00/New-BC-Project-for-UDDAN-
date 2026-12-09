using Microsoft.Finance.GeneralLedger.Journal;
using Microsoft.Purchases.Vendor;

codeunit 50744 "AIRIQ IndiGo JV Creation"
{
    procedure CreateVoucher(SerialNo: Code[20]): Code[20]
    var
        Recon: Record "IndiGo Reconciliation";
        Vendor: Record Vendor;
        JournalTemplate: Record "Gen. Journal Template";
        JournalBatch: Record "Gen. Journal Batch";
        LastLine: Record "Gen. Journal Line";
        JournalLine: Record "Gen. Journal Line";
        ExistingLine: Record "Gen. Journal Line";
        NextLineNo: Integer;
        DocumentNo: Code[20];
    begin
        // Re-read under lock; never trust a stale page buffer.
        Recon.LockTable();
        Recon.Get(SerialNo);
        if Recon."JV Created" then
            Error('Journal voucher %1 has already been created for entry %2.', Recon."JV Document No.", SerialNo);
        Recon.TestField("AG", 'AG');
        if not (UpperCase(Recon.Remarks) in ['REPAYMENT', 'ADDITIONAL CHARGES']) then
            Error('Journal vouchers are supported only for REPAYMENT and ADDITIONAL CHARGES.');
        if Recon."Payment Amount" <= 0 then
            Error('Payment Amount must be greater than zero.');
        ResolveVendor(Recon."Source Organisation Code", Vendor);
        FindJournalBatch(JournalTemplate, JournalBatch);
        JournalBatch.TestField("No. Series");

        // Serialize line-number allocation and document-number selection.
        LastLine.LockTable();
        LastLine.SetRange("Journal Template Name", JournalTemplate.Name);
        LastLine.SetRange("Journal Batch Name", JournalBatch.Name);
        if LastLine.FindLast() then
            NextLineNo := LastLine."Line No." + 10000
        else begin
            LastLine.Init();
            LastLine."Journal Template Name" := JournalTemplate.Name;
            LastLine."Journal Batch Name" := JournalBatch.Name;
            NextLineNo := 10000;
        end;

        JournalLine.Init();
        JournalLine."Journal Template Name" := JournalTemplate.Name;
        JournalLine."Journal Batch Name" := JournalBatch.Name;
        JournalLine."Line No." := NextLineNo;
        // Standard journal initialization: respect the batch numbering policy.
        JournalLine.SetUpNewLine(LastLine, 0, true);
        JournalLine.Validate("Posting Date", WorkDate());
        JournalLine.TestField("Document No.");
        DocumentNo := JournalLine."Document No.";
        ExistingLine.SetRange("Journal Template Name", JournalTemplate.Name);
        ExistingLine.SetRange("Journal Batch Name", JournalBatch.Name);
        ExistingLine.SetRange("Document No.", DocumentNo);
        if not ExistingLine.IsEmpty() then
            Error('Document number %1 is already in journal batch %2. Check journal number series before retrying.', DocumentNo, JournalBatch.Name);

        JournalLine.Validate("Document Type", JournalLine."Document Type"::Payment);
        JournalLine.Validate("Party Type", JournalLine."Party Type"::Vendor);
        JournalLine.Validate("Party Code", Vendor."No.");
        JournalLine.Validate("Account Type", JournalLine."Account Type"::Vendor);
        JournalLine.Validate("Account No.", Vendor."No.");
        // Account Name and Description are intentionally left to BC validation.
        JournalLine.Validate("Currency Code", '');
        JournalLine.Validate("Bal. Account Type", JournalLine."Bal. Account Type"::"G/L Account");
        JournalLine.Validate("Bal. Account No.", '10015');
        JournalLine.Validate(Amount, Recon."Payment Amount");
        JournalLine.TestField("Party Code", Vendor."No.");
        JournalLine.TestField("Account No.", Vendor."No.");
        JournalLine.TestField(Amount, Recon."Payment Amount");
        JournalLine.Insert(true);

        // No COMMIT and no posting: source tracking and journal insert are atomic.
        Recon."JV Created" := true;
        Recon."JV Document No." := JournalLine."Document No.";
        Recon."JV Journal Template" := JournalLine."Journal Template Name";
        Recon."JV Journal Batch" := JournalLine."Journal Batch Name";
        Recon."JV Journal Line No." := JournalLine."Line No.";
        Recon.Modify(true);
        exit(JournalLine."Document No.");
    end;

    local procedure ResolveVendor(SourceCode: Text; var MatchedVendor: Record Vendor)
    var
        Candidate: Record Vendor;
        SearchCode: Text;
        MatchedNo: Code[20];
    begin
        // Same literal case-insensitive name matching as V7; no posting group filter.
        SearchCode := UpperCase(DelChr(SourceCode, '<>', ' '));
        if SearchCode = '' then
            Error('Source Organisation Code is blank.');
        Candidate.SetLoadFields(Name);
        if DelChr(SearchCode, '=', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789') = '' then
            Candidate.SetFilter(Name, '@*' + SearchCode + '*');
        if Candidate.FindSet() then
            repeat
                if StrPos(UpperCase(Candidate.Name), SearchCode) > 0 then begin
                    if MatchedNo <> '' then
                        Error('Multiple vendor names match source organisation code %1. Resolve the vendor ambiguity before creating a journal voucher.', SourceCode);
                    MatchedNo := Candidate."No.";
                end;
            until Candidate.Next() = 0;
        if MatchedNo = '' then
            Error('No vendor name contains source organisation code %1.', SourceCode);
        MatchedVendor.Get(MatchedNo);
    end;

    local procedure FindJournalBatch(var JournalTemplate: Record "Gen. Journal Template"; var JournalBatch: Record "Gen. Journal Batch")
    var
        Candidate: Record "Gen. Journal Template";
        FoundTemplate: Code[10];
    begin
        // The actual template name is company-specific; match the Journal Voucher page.
        Candidate.SetRange("Page ID", Page::"Journal Voucher");
        Candidate.SetRange(Recurring, false);
        if Candidate.FindSet() then
            repeat
                if JournalBatch.Get(Candidate.Name, 'DEFAULT') then begin
                    if FoundTemplate <> '' then
                        Error('More than one Journal Voucher template has a DEFAULT batch. Configure a unique target before creating vouchers.');
                    FoundTemplate := Candidate.Name;
                end;
            until Candidate.Next() = 0;
        if FoundTemplate = '' then
            Error('No non-recurring Journal Voucher template with batch DEFAULT was found. Check General Journal Templates and Page ID.');
        JournalTemplate.Get(FoundTemplate);
        JournalBatch.Get(FoundTemplate, 'DEFAULT');
    end;
}
