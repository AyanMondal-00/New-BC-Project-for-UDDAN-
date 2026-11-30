
page 50470 "Third Party Sales Return"
{
    Caption = 'Third Party Sales Return';
    PageType = List;
    SourceTable = "Third Party Sales Return";
    ApplicationArea = All;
    UsageCategory = Lists;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field("Select"; Rec."Select")
                {
                    ApplicationArea = All;
                }
                field("Sales Credit Memo Created"; Rec."Sales Credit Memo Created")
                {
                    ApplicationArea = All;
                }
                field("Serial No."; Rec."Serial No.")
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field("Entry Date"; Rec."Entry Date")
                {
                    ApplicationArea = All;
                }
                field("Bill No."; Rec."Bill No.")
                {
                    ApplicationArea = All;
                }
                field("Invoice No."; Rec."Invoice No.")
                {
                    ApplicationArea = All;
                }
                field("Return No."; Rec."Return No.")
                {
                    ApplicationArea = All;
                }
                field("Agency ID"; Rec."Agency ID")
                {
                    ApplicationArea = All;
                }
                field("A/C Name"; Rec."A/C Name")
                {
                    ApplicationArea = All;
                }
                field(Country; Rec.Country)
                {
                    ApplicationArea = All;
                }
                field(State; Rec.State)
                {
                    ApplicationArea = All;
                }
                field(City; Rec.City)
                {
                    ApplicationArea = All;
                }
                field(Sector; Rec.Sector)
                {
                    ApplicationArea = All;
                }
                field(Type; Rec.Type)
                {
                    ApplicationArea = All;
                }
                field("Travel Date"; Rec."Travel Date")
                {
                    ApplicationArea = All;
                }
                field("Flight Time"; Rec."Flight Time")
                {
                    ApplicationArea = All;
                }
                field(Airline; Rec.Airline)
                {
                    ApplicationArea = All;
                }
                field("Airline Code"; Rec."Airline Code")
                {
                    ApplicationArea = All;
                }
                field(PNR; Rec.PNR)
                {
                    ApplicationArea = All;
                }
                field("View Passenger"; ViewPassengerText)
                {
                    ApplicationArea = All;
                    Caption = 'View Passenger';
                    Editable = false;
                    DrillDown = true;

                    trigger OnDrillDown()
                    var
                        PassengerList: Page "TP Sales Return Passenger List";
                    begin
                        if Rec.Pax <= 0 then
                            Error('First enter Pax count.');

                        if Rec."Return No." = '' then
                            Error('Return No. is blank.');

                        if Rec.PNR = '' then
                            Error('PNR is blank.');

                        Clear(PassengerList);

                        PassengerList.SetReturnDetails(
                            Rec."Return No.",
                            Rec.PNR);

                        PassengerList.SetExpectedPax(Rec.Pax);
                        PassengerList.RunModal();
                    end;
                }
                field(Narration; Rec.Narration)
                {
                    ApplicationArea = All;
                }
                field(PAX; Rec.PAX)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Passenger: Record "TP Sales Return Passenger";
                        PaxValidation: Codeunit "AIRIQ Pax Validation";
                    begin
                        if (Rec.Pax <> xRec.Pax) and (Rec."Return No." <> '') then begin
                            Passenger.SetRange("Return No.", Rec."Return No.");
                            Passenger.SetRange(PNR, Rec.PNR);
                            PaxValidation.NotifyPaxChange(Rec.Pax, Passenger.Count());
                        end;
                    end;
                }
                field(RATE; Rec.RATE)
                {
                    ApplicationArea = All;
                }
                field("Sold Value"; Rec."Sold Value")
                {
                    ApplicationArea = All;
                }
                field("XXLN Charges"; Rec."XXLN Charges")
                {
                    ApplicationArea = All;
                }
                field("Refund Amount"; Rec."Refund Amount")
                {
                    ApplicationArea = All;
                }
                field("Sale Type"; Rec."Sale Type")
                {
                    ApplicationArea = All;
                }
                field(Supplier; Rec.Supplier)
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
            action("Export to Excel")
            {
                ApplicationArea = All;
                Caption = 'Export to Excel';
                ToolTip = 'Export selected Third Party Sales Return records with passenger names, IDs and types.';
                Image = ExportToExcel;

                trigger OnAction()
                var
                    ExportMgt: Codeunit "AIRIQ TP SR Excel Export";
                    SelectedSales: Record "Third Party Sales Return";
                begin
                    CurrPage.SaveRecord();
                    SelectedSales.Copy(Rec);
                    CurrPage.SetSelectionFilter(SelectedSales);
                    ExportMgt.ExportToExcel(SelectedSales);
                end;
            }

            action(AIRIQCreateTPMemo)
            {
                Caption = 'Create Sales Credit Memo';
                ApplicationArea = All;
                Image = CreditMemo;
                Promoted = true;
                PromotedCategory = Process;
                ToolTip = 'Creates an unposted sales credit memo for the current Third Party Sales Return.';

                trigger OnAction()
                var
                    Creator: Codeunit "AIRIQ TP SR Create Memo";
                    Header: Record "Sales Header";
                    SelectedReturn: Record "Third Party Sales Return";
                    CreatedCount: Integer;
                    TotalCount: Integer;
                begin
                    CurrPage.SaveRecord();
                    CurrPage.SetSelectionFilter(SelectedReturn);
                    // Explicit multi-row selection takes precedence over checkbox selection.
                    if SelectedReturn.Count() <= 1 then begin
                        SelectedReturn.Reset();
                        SelectedReturn.CopyFilters(Rec);
                        SelectedReturn.SetRange("Select", true);
                        if SelectedReturn.IsEmpty() then begin
                            SelectedReturn.Reset();
                            CurrPage.SetSelectionFilter(SelectedReturn);
                        end;
                    end;
                    TotalCount := SelectedReturn.Count();
                    if TotalCount = 0 then
                        Error('No sales return records were selected.');

                    // Keep the existing fail-fast error and transaction behavior.
                    // Do not catch errors or commit individual records.
                    if SelectedReturn.FindSet() then
                        repeat
                            Clear(Header);
                            Creator.Create(SelectedReturn."Serial No.", Header);
                            CreatedCount += 1;
                        until SelectedReturn.Next() = 0;

                    CurrPage.Update(false);
                    Message(
                        'Sales Credit Memo Creation Successful.\Total Selected Records: %1\Successfully Created: %2\Failed: 0\\Verify GST Statistics and Preview Posting before posting.',
                        TotalCount, CreatedCount);

                    // Preserve the existing document opening for a single return.
                    if CreatedCount = 1 then
                        Page.Run(Page::"Sales Credit Memo", Header);
                end;
            }
            action("Refresh Posted Invoice Values")
            {
                ApplicationArea = All;
                Image = Refresh;
                trigger OnAction()
                begin
                    Rec.RefreshPostedInvoiceData();
                    Rec.Modify(true);
                    CurrPage.Update(false);
                end;
            }
            action(ImportExcel)
            {
                Caption = 'Import Excel';
                ApplicationArea = All;
                Image = ImportExcel;
                Promoted = true;
                PromotedCategory = Process;

                trigger OnAction()
                var
                    ImportMgt: Codeunit "TP Sales Return Excel Import";
                begin
                    ImportMgt.ImportFromExcel();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        ViewPassengerText := 'View Passenger';
    end;

    var
        ViewPassengerText: Text[30];
}
