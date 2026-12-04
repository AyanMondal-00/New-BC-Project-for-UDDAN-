tableextension 50734 "AIRIQ IndiGo Recon Keys" extends "IndiGo Reconciliation"
{
    keys
    {
        key(ReconHistory; "Source Organisation Code", "Record Locator", "Payment Date", "Payment Number") { }
        key(ReconEvent; "Source Organisation Code", "Record Locator", "Payment Number") { }
        key(ReconPair; "Source Organisation Code", "Payment Date", "Payment Amount") { }
    }
}
