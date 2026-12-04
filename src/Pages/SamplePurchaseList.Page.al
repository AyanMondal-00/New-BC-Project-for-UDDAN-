page 50310 "Sample Purchase List"
{
    Caption = 'Sample Purchase Format';
    PageType = List;
    SourceTable = "Sample Purchase";
    ApplicationArea = All;
    UsageCategory = Lists;

    layout
    {
        area(content)
        {
            repeater(General)
            {
                field("Serial No."; Rec."Serial No.")
                {
                    ApplicationArea = All;
                    Editable = false;
                }

                field("Purchase Date"; Rec."Purchase Date")
                {
                    ApplicationArea = All;
                }

                field("Entry Date"; Rec."Entry Date")
                {
                    ApplicationArea = All;
                }

                field(Airline; Rec.Airline)
                {
                    ApplicationArea = All;

                    trigger OnLookup(var Text: Text): Boolean
                    var
                        Selection: Integer;
                    begin
                        Selection := StrMenu(
                            'Air India,IndiGo,SpiceJet',
                            1,
                            'Select Airline:');

                        if Selection <> 0 then begin
                            case Selection of
                                1:
                                    Text := 'Air India';
                                2:
                                    Text := 'IndiGo';
                                3:
                                    Text := 'SpiceJet';
                            end;

                            exit(true);
                        end;
                    end;
                }

                field("Supplier ID"; Rec."Supplier ID")
                {
                    ApplicationArea = All;
                }

                field("Cost Revision"; Rec."Cost Revision")
                {
                    ApplicationArea = All;
                    Editable = false;
                    ToolTip = 'Yes means the staging price differs from the last processed purchase invoice and needs to be applied.';
                }

                field("Select"; Rec."Select")
                {
                    ApplicationArea = All;
                }

                field("Invoice Created"; InvoiceCreatedText)
                {
                    ApplicationArea = All;
                    Caption = 'Invoice Created';
                    Editable = false;
                }

                field("Invoice Posted"; InvoicePostedText)
                {
                    ApplicationArea = All;
                    Caption = 'Invoice Posted';
                    Editable = false;
                }

                field("Item Created"; ItemCreatedText)
                {
                    ApplicationArea = All;
                    Caption = 'Item Created';
                    Editable = false;
                }

                field(PNR; Rec.PNR)
                {
                    ApplicationArea = All;
                }

                field("Total Pax"; Rec."Total Pax")
                {
                    ApplicationArea = All;
                }

                field("Travel Date"; Rec."Travel Date")
                {
                    ApplicationArea = All;
                }

                field(Sector; Rec.Sector)
                {
                    ApplicationArea = All;
                }

                field("Base Fare"; Rec."Base Fare")
                {
                    ApplicationArea = All;
                }

                field("Other Charges"; Rec."Other Charges")
                {
                    ApplicationArea = All;
                    Editable = false;
                }

                field(Rate; Rec.Rate)
                {
                    ApplicationArea = All;
                }

                field("Total Amount"; Rec."Total Amount")
                {
                    ApplicationArea = All;
                }

                field(Type; Rec.Type)
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            // ============================================
            // GROUP 1 - DATA IMPORT
            // ============================================

            group(DataImportGroup)
            {
                Caption = 'Data Import';
                Image = Import;

                action("Import from Excel")
                {
                    ApplicationArea = All;
                    Caption = 'Import from Excel';
                    Image = ImportExcel;

                    trigger OnAction()
                    var
                        SamplePurchaseExcelImport:
                            Codeunit "Sample Purchase Excel Import";
                    begin
                        SamplePurchaseExcelImport.ImportFromExcel();

                        CurrPage.Update(false);
                    end;
                }

                action(ImportFromAPIByDateRange)
                {
                    ApplicationArea = All;
                    Caption = 'Import From API by Date Range';
                    Image = Import;
                    ToolTip = 'Import Sample Purchase records from the original AIRIQ API using an Entry Date range. Duplicate PNRs will be skipped.';

                    trigger OnAction()
                    var
                        SamplePurchaseAPIMgt:
                            Codeunit "Sample Purchase API Management";
                        DateDialog:
                            Page "Sample Purchase Date Dialog";
                        FromDate: Date;
                        ToDate: Date;
                    begin
                        DateDialog.SetDates(Today, Today);

                        if DateDialog.RunModal() <> Action::OK then
                            exit;

                        DateDialog.GetDates(
                            FromDate,
                            ToDate);

                        if (FromDate = 0D) or (ToDate = 0D) then
                            Error(
                                'Please select both From Date and To Date.');

                        if FromDate > ToDate then
                            Error(
                                'From Date cannot be later than To Date.');

                        SamplePurchaseAPIMgt.ImportSamplePurchaseByDate(
                            FromDate,
                            ToDate);

                        CurrPage.Update(false);
                    end;
                }
            }

            // ============================================
            // GROUP 2 - PURCHASE PROCESSING
            // ============================================

            group(PurchaseProcessingGroup)
            {
                Caption = 'Purchase Processing';
                Image = CreateDocument;

                action("Create Items")
                {
                    ApplicationArea = All;
                    Caption = 'Create Items';
                    Image = NewItem;

                    trigger OnAction()
                    var
                        SamplePurchaseItemManagement:
                            Codeunit "Sample Purchase Item Mngt";
                        SelectedSamplePurchase:
                            Record "Sample Purchase";
                    begin
                        if not GetSelectedSamplePurchases(
                            SelectedSamplePurchase)
                        then
                            exit;

                        SamplePurchaseItemManagement.CreateItems(
                            SelectedSamplePurchase);

                        CurrPage.Update(false);
                    end;
                }

                action("Create Purchase Invoice action")
                {
                    ApplicationArea = All;
                    Caption = 'Create Purchase Invoice';
                    Image = CreateDocument;

                    trigger OnAction()
                    var
                        SamplePurchaseInvoiceMgt:
                            Codeunit "Sample Purchase Invoice Mngt";
                        SelectedSamplePurchase:
                            Record "Sample Purchase";
                    begin
                        if not GetSelectedSamplePurchases(
                            SelectedSamplePurchase)
                        then
                            exit;

                        SamplePurchaseInvoiceMgt.CreatePurchaseInvoices(
                            SelectedSamplePurchase);

                        CurrPage.Update(false);
                    end;
                }

                action("Create & Post Purchase Invoices")
                {
                    ApplicationArea = All;
                    Caption = 'Create & Post Purchase Invoices';
                    Image = Post;

                    trigger OnAction()
                    var
                        SamplePurchaseInvoiceMgt:
                            Codeunit "Sample Purchase Invoice Mngt";
                        SelectedSamplePurchase:
                            Record "Sample Purchase";
                    begin
                        if not GetSelectedSamplePurchases(
                            SelectedSamplePurchase)
                        then
                            exit;

                        SamplePurchaseInvoiceMgt.CreateAndPostPurchaseInvoices(
                            SelectedSamplePurchase);

                        CurrPage.Update(false);
                    end;
                }
            }

            // ============================================
            // GROUP 3 - COST REVISION
            // ============================================

            group(CostRevisionGroup)
            {
                Caption = 'Cost Revision';
                Image = History;

                action(EnableCostRevisionTracking)
                {
                    Caption = 'Cost Revision: OFF - Turn ON';
                    ApplicationArea = All;
                    Image = Check;
                    Visible = not CostRevisionEnabled;
                    ToolTip = 'Enable cost revision tracking for the current user.';

                    trigger OnAction()
                    var
                        Tracking: Codeunit "AIRIQ Cost Revision Tracking";
                    begin
                        Tracking.SetEnabled(true);
                        CostRevisionEnabled := Tracking.GetEnabled();
                        CurrPage.Update(false);
                    end;
                }

                action(DisableCostRevisionTracking)
                {
                    Caption = 'Cost Revision: ON - Turn OFF';
                    ApplicationArea = All;
                    Image = Cancel;
                    Visible = CostRevisionEnabled;
                    ToolTip = 'Disable cost revision tracking for the current user.';

                    trigger OnAction()
                    var
                        Tracking: Codeunit "AIRIQ Cost Revision Tracking";
                    begin
                        Tracking.SetEnabled(false);
                        CostRevisionEnabled := Tracking.GetEnabled();
                        CurrPage.Update(false);
                    end;
                }

                action("Import For Cost Reversion")
                {
                    ApplicationArea = All;
                    Caption = 'Import For Cost Revision';
                    Image = ImportExcel;
                    ToolTip =
                        'Stage changed prices by PNR; history is recorded only after Create Purchase Invoice updates the draft invoice.';

                    trigger OnAction()
                    var
                        FareAlterationImport:
                            Codeunit "Fare Alteration Import";
                    begin
                        FareAlterationImport.ImportFareAlteration();

                        CurrPage.Update(false);
                    end;
                }

                action(ViewCostRevisionStatement)
                {
                    Caption = 'Purchase Cost Revision Statement';
                    ApplicationArea = All;
                    Image = History;
                    ToolTip = 'Open the PNR-wise grouped cost revision history and export it to Excel.';

                    trigger OnAction()
                    begin
                        Page.Run(
                            Page::"AIRIQ Cost Revision Statement");
                    end;
                }
            }
        }

        // ============================================
        // SINGLE PROMOTED ACTION DROPDOWN
        // ============================================

        area(Promoted)
        {
            group(AIRIQActionMenu)
            {
                Caption = 'Action';
                ShowAs = SplitButton;

                // ====================================
                // DATA IMPORT
                // ====================================

                actionref(ExcelImport_Promoted; "Import from Excel")
                {
                }

                actionref(APIImport_Promoted; ImportFromAPIByDateRange)
                {
                }

                // ====================================
                // PURCHASE PROCESSING
                // ====================================

                actionref(CreateItems_Promoted; "Create Items")
                {
                }

                actionref(CreateInvoice_Promoted; "Create Purchase Invoice action")
                {
                }

                actionref(CreatePostInvoice_Promoted; "Create & Post Purchase Invoices")
                {
                }

                // ====================================
                // COST REVISION
                // ====================================

                actionref(EnableCostRevision_Promoted; EnableCostRevisionTracking)
                {
                }

                actionref(DisableCostRevision_Promoted; DisableCostRevisionTracking)
                {
                }

                actionref(ImportCostRevision_Promoted; "Import For Cost Reversion")
                {
                }

                actionref(CostRevisionStatement_Promoted; ViewCostRevisionStatement)
                {
                }
            }
        }
    }

    // ============================================
    // GLOBAL VARIABLES
    // ============================================

    var
        InvoiceCreatedText: Text[3];
        InvoicePostedText: Text[3];
        ItemCreatedText: Text[3];
        CostRevisionEnabled: Boolean;

    // ============================================
    // PAGE TRIGGERS
    // ============================================

    trigger OnOpenPage()
    var
        Tracking: Codeunit "AIRIQ Cost Revision Tracking";
    begin
        CostRevisionEnabled := Tracking.GetEnabled();
    end;

    trigger OnAfterGetRecord()
    begin
        SetCreatedStatusText();
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        SetCreatedStatusText();
    end;

    // ============================================
    // COMMON BULK SELECTION HANDLER
    // ============================================

    local procedure GetSelectedSamplePurchases(
        var SelectedSamplePurchase: Record "Sample Purchase"
    ): Boolean
    begin
        // Priority 1: Existing Select checkbox.

        SelectedSamplePurchase.Reset();
        SelectedSamplePurchase.SetRange("Select", true);

        if not SelectedSamplePurchase.IsEmpty() then
            exit(true);

        // Priority 2: BC row selection.

        SelectedSamplePurchase.Reset();

        CurrPage.SetSelectionFilter(
            SelectedSamplePurchase);

        if SelectedSamplePurchase.IsEmpty() then begin
            Message(
                'Please select at least one Sample Purchase record.');

            exit(false);
        end;

        exit(true);
    end;

    // ============================================
    // STATUS DISPLAY
    // ============================================

    local procedure SetCreatedStatusText()
    begin
        if Rec."Purchase Invoice No." <> '' then
            InvoiceCreatedText := 'Yes'
        else
            InvoiceCreatedText := 'No';

        if Rec."Invoice Posted" then
            InvoicePostedText := 'Yes'
        else
            InvoicePostedText := 'No';

        if Rec."Item Created" then
            ItemCreatedText := 'Yes'
        else
            ItemCreatedText := 'No';
    end;

    // ============================================
    // DATE-BASED CHECKBOX SELECTION
    // ============================================

    local procedure SetSelectionByEntryDate(
        NewSelect: Boolean)
    var
        DateDialog: Page "Sample Purchase Date Dialog";
        SamplePurchaseRec: Record "Sample Purchase";
        FromEntryDate: Date;
        ToEntryDate: Date;
        StartDateTime: DateTime;
        EndDateTime: DateTime;
        UpdatedCount: Integer;
    begin
        DateDialog.SetDates(Today, Today);

        if DateDialog.RunModal() = Action::OK then begin
            DateDialog.GetDates(
                FromEntryDate,
                ToEntryDate);

            if (FromEntryDate = 0D) or
               (ToEntryDate = 0D)
            then
                Error(
                    'Please select both From Entry Date and To Entry Date.');

            if FromEntryDate > ToEntryDate then
                Error(
                    'From Entry Date cannot be later than To Entry Date.');

            StartDateTime :=
                CreateDateTime(
                    FromEntryDate,
                    0T);

            EndDateTime :=
                CreateDateTime(
                    ToEntryDate,
                    235959.999T);

            SamplePurchaseRec.Reset();

            SamplePurchaseRec.SetRange(
                "Entry Date",
                StartDateTime,
                EndDateTime);

            if SamplePurchaseRec.IsEmpty() then begin
                Message(
                    'No Sample Purchase records found for the specified Entry Date range.');

                exit;
            end;

            if SamplePurchaseRec.FindSet(true) then
                repeat
                    SamplePurchaseRec."Select" :=
                        NewSelect;

                    SamplePurchaseRec.Modify();

                    UpdatedCount += 1;
                until SamplePurchaseRec.Next() = 0;

            CurrPage.Update(false);

            if NewSelect then
                Message(
                    '%1 record(s) were selected.',
                    UpdatedCount)
            else
                Message(
                    '%1 record(s) were unselected.',
                    UpdatedCount);
        end;
    end;
}