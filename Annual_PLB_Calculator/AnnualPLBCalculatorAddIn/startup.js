(function () {
  "use strict";
  var host = document.getElementById("controlAddIn") || document.body;
  if (typeof window.AIRIQAnnualPLBMount === "function") window.AIRIQAnnualPLBMount(host);
  if (window.Microsoft && Microsoft.Dynamics && Microsoft.Dynamics.NAV)
    Microsoft.Dynamics.NAV.InvokeExtensibilityMethod("AddInReady", []);
}());
