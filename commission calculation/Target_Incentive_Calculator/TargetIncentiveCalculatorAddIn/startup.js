(function () {
  "use strict";
  var host = document.getElementById("controlAddIn") || document.body;
  if (typeof window.AIRIQTargetIncentiveMount === "function") window.AIRIQTargetIncentiveMount(host);
  if (window.Microsoft && Microsoft.Dynamics && Microsoft.Dynamics.NAV)
    Microsoft.Dynamics.NAV.InvokeExtensibilityMethod("AddInReady", []);
}());
