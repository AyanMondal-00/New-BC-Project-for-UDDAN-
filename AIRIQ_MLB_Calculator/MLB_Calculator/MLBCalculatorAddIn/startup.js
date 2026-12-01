(function () {
  "use strict";
  var host = document.getElementById("controlAddIn") || document.body;
  if (typeof window.AIRIQMLBMount === "function") window.AIRIQMLBMount(host);
  if (window.Microsoft && Microsoft.Dynamics && Microsoft.Dynamics.NAV)
    Microsoft.Dynamics.NAV.InvokeExtensibilityMethod("AddInReady", []);
}());
