(function () {
  "use strict";
  var root,
    rows = [],
    data = { pbase: 0, pyq: 0, rbase: 0, ryq: 0 },
    fetchedKey = "", pendingKey = "", requestSequence = 0;
  var slabs = [{from:100,pct:1},{from:75,pct:0.5}];
  var savingBatch = null, deletingId = null, previewSequence = 0;
  var lookupData = {vendors: [], groups: []}, lookupReady = false, selectedVendor = null, selectedGroup = null;
  var fmt = new Intl.NumberFormat("en-IN", {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2,
  });
  var states = [
    "Andaman and Nicobar Islands",
    "Andhra Pradesh",
    "Arunachal Pradesh",
    "Assam",
    "Bihar",
    "Chandigarh",
    "Chhattisgarh",
    "Dadra and Nagar Haveli and Daman and Diu",
    "Delhi",
    "Goa",
    "Gujarat",
    "Haryana",
    "Himachal Pradesh",
    "Jammu and Kashmir",
    "Jharkhand",
    "Karnataka",
    "Kerala",
    "Ladakh",
    "Lakshadweep",
    "Madhya Pradesh",
    "Maharashtra",
    "Manipur",
    "Meghalaya",
    "Mizoram",
    "Nagaland",
    "Odisha",
    "Puducherry",
    "Punjab",
    "Rajasthan",
    "Sikkim",
    "Tamil Nadu",
    "Telangana",
    "Tripura",
    "Uttar Pradesh",
    "Uttarakhand",
    "West Bengal",
  ];
  var round = function (v) {
    return Math.round((v + Number.EPSILON) * 100) / 100;
  };
  var val = function (n) {
    return fmt.format(round(n));
  };
  var get = function (id) {
    return root.querySelector('[data-id="' + id + '"]');
  };
  var read = function (id) {
    var n = parseFloat(get(id).value);
    return Number.isFinite(n) ? n : 0;
  };
  var set = function (id, text) {
    get(id).textContent = text;
    if (id === "message" && get("actionMessage")) get("actionMessage").textContent = text;
  };
  var inp = function (label, id, type, value, other) {
    return (
      '<div class="field ' +
      (other || "") +
      '"><label for="target-' +
      id +
      '">' +
      label +
      '</label><input data-id="' +
      id +
      '" id="target-' +
      id +
      '" type="' +
      (type || "text") +
      '" ' +
      (value !== undefined ? 'value="' + value + '"' : "") +
      " " +
      (type === "number" ? 'min="0" step="0.01"' : "") +
      "></div>"
    );
  };
  var sel = function (label, id, opts) {
    return (
      '<div class="field"><label for="target-' +
      id +
      '">' +
      label +
      '</label><select id="target-' +
      id +
      '" data-id="' +
      id +
      '">' +
      opts
        .map(function (x) {
          return '<option value="' + x[0] + '">' + x[1] + "</option>";
        })
        .join("") +
      "</select></div>"
    );
  };
  var group = function (title, contents, id) {
    return (
      '<div class="group" data-group="' +
      id +
      '"><h3>' +
      title +
      '</h3><div class="group-grid">' +
      contents +
      "</div></div>"
    );
  };
  var card = function (area, number, title, body) {
    return (
      '<section class="card ' +
      area +
      '"><div class="card-head"><span class="head-icon">' +
      number +
      '</span><div><div class="eyebrow">' +
      area.toUpperCase() +
      "</div><h2>" +
      title +
      "</h2></div></div>" +
      body +
      "</section>"
    );
  };
  var line = function (name, key, css) {
    return (
      '<div class="line ' +
      (css || "") +
      '"><span>' +
      name +
      '</span><span data-id="' +
      key +
      '">0.00</span></div>'
    );
  };
  var period = function (f, t) {
    return f || t
      ? (f || "Any date") + " to " + (t || "Any date")
      : "No limit set";
  };
  var esc = function (s) {
    return String(s == null ? "" : s).replace(/[&<>"']/g, function (ch) {
      return {
        "&": "&amp;",
        "<": "&lt;",
        ">": "&gt;",
        '"': "&quot;",
        "'": "&#39;",
      }[ch];
    });
  };

  function lookupField(label, id) {
    return '<div class="field target-lookup"><label for="target-'+id+'">'+label+'</label>' +
      '<div class="target-lookup-input"><input id="target-'+id+'" data-id="'+id+'" type="text" autocomplete="off" role="combobox" aria-autocomplete="list" aria-expanded="false" aria-controls="target-list-'+id+'" placeholder="Search or select"><button type="button" data-lookup="'+id+'" aria-label="Open '+label+'">&#9662;</button></div>' +
      '<div class="target-lookup-list" id="target-list-'+id+'" role="listbox" hidden></div></div>';
  }
  function closeLookups() {
    ["airlinename", "ids"].forEach(function(id){
      var el = get(id); if (!el) return;
      root.querySelector("#target-list-"+id).hidden = true;
      el.setAttribute("aria-expanded", "false");
      el.removeAttribute("aria-activedescendant");
    });
  }
  function invalidateScope() {
    fetchedKey = ""; pendingKey = ""; renderRows();
    if (get("src").value === "posted") {
      ["pbase","pyq","rbase","ryq"].forEach(function(k){get(k).value="0";});
      set("message", "Selection changed. Fetch BC Posted Data again.");
    }
  }
  function applyState(value) {
    var raw = String(value || "").trim();
    if (raw.toUpperCase() === "WB") raw = "West Bengal";
    var option = Array.prototype.find.call(get("airstate").options,function(o){return o.value.toLowerCase() === raw.toLowerCase();});
    get("airstate").value = option ? option.value : "";
  }
  function chooseLookup(id, entry) {
    selectedVendor = id === "airlinename" ? entry : null;
    selectedGroup = id === "ids" ? entry : null;
    get("airlinename").value = selectedVendor ? selectedVendor.name : "";
    get("airline").value = selectedVendor ? selectedVendor.no : "";
    get("ids").value = selectedGroup ? selectedGroup.code : "";
    applyState(selectedVendor ? selectedVendor.state : (selectedGroup ? selectedGroup.state : ""));
    invalidateScope(); closeLookups(); calculate();
    if (selectedGroup) {
      set("message", selectedGroup.rateError || ("Vendor Posting Group " + selectedGroup.code + " selected. Rate is determined by target slabs."));
    }
  }
  function validSelection() {
    if (!!selectedVendor === !!selectedGroup) {
      set("message", "Select one Airline Name or Vendor Posting Group from the dropdown."); return false;
    }
    if (selectedGroup && selectedGroup.rateError) {
      set("message", selectedGroup.rateError); return false;
    }
    return true;
  }
  function setupLookup(id) {
    var input = get(id), list = root.querySelector("#target-list-"+id), active = -1, matches = [];
    function label(e) {return id === "airlinename" ? e.name : e.code;}
    function details(e) {return id === "airlinename" ? e.no : (e.description || "");}
    function norm(v) {return String(v || "").toLowerCase().trim();}
    function show(all) {
      closeLookups(); active = -1; list.textContent = "";
      var q = all ? "" : norm(input.value), terms = q.split(/\s+/).filter(Boolean);
      var source = id === "airlinename" ? lookupData.vendors : lookupData.groups;
      matches = source.map(function(e){
        var name = norm(label(e)), detail = norm(details(e)), search = name+" "+detail+" "+norm(e.searchName);
        if (!terms.every(function(t){return search.indexOf(t)>=0;})) return null;
        return {entry:e, rank:!q?0:name===q||detail===q?0:name.indexOf(q)===0||detail.indexOf(q)===0?1:2};
      }).filter(Boolean).sort(function(a,b){return a.rank-b.rank||label(a.entry).localeCompare(label(b.entry));}).map(function(x){return x.entry;});
      var fragment = document.createDocumentFragment();
      matches.forEach(function(e,i){
        var option=document.createElement("div"); option.className="target-lookup-option"; option.id="target-opt-"+id+"-"+i; option.setAttribute("role","option"); option.setAttribute("aria-selected","false");
        var title=document.createElement("span"), sub=document.createElement("small"); title.textContent=label(e); sub.textContent=details(e); option.appendChild(title); option.appendChild(sub);
        option.addEventListener("mousedown",function(ev){ev.preventDefault();}); option.addEventListener("click",function(){chooseLookup(id,e);}); fragment.appendChild(option);
      });
      if (!matches.length) {var empty=document.createElement("div");empty.className="target-lookup-empty";empty.textContent=lookupReady?"No matching records":"Loading BC master data...";fragment.appendChild(empty);}
      list.appendChild(fragment); list.hidden=false; input.setAttribute("aria-expanded","true");
    }
    function highlight(i) {
      if (!matches.length) return;
      active = (i+matches.length)%matches.length;
      Array.prototype.forEach.call(list.querySelectorAll('[role="option"]'),function(el,j){el.setAttribute("aria-selected",String(j===active));});
      var el=list.querySelectorAll('[role="option"]')[active]; input.setAttribute("aria-activedescendant",el.id); el.scrollIntoView({block:"nearest"});
    }
    input.addEventListener("focus",function(){show(true);});
    input.addEventListener("click",function(){if(list.hidden)show(true);});
    input.addEventListener("input",function(){
      selectedVendor=null; selectedGroup=null; get("airline").value="";
      get(id === "airlinename" ? "ids" : "airlinename").value="";
      get("pct").value=""; applyState(""); invalidateScope(); show(false); calculate();
    });
    input.addEventListener("keydown",function(e){
      if(e.key==="ArrowDown"||e.key==="ArrowUp"){e.preventDefault();if(list.hidden)show(true);highlight(active<0?(e.key==="ArrowDown"?0:matches.length-1):active+(e.key==="ArrowDown"?1:-1));}
      else if(e.key==="Enter"&&!list.hidden){e.preventDefault();if(active>=0)chooseLookup(id,matches[active]);else if(matches.length===1)chooseLookup(id,matches[0]);}
      else if(e.key==="Escape"||e.key==="Tab")closeLookups();
    });
    root.querySelector('[data-lookup="'+id+'"]').addEventListener("mousedown",function(e){e.preventDefault();});
    root.querySelector('[data-lookup="'+id+'"]').addEventListener("click",function(){if(list.hidden){input.focus();show(true);}else closeLookups();});
  }
  window.SetLookupData = function(payload) {
    try {lookupData=JSON.parse(payload); lookupReady=true; closeLookups(); set("message", "BC vendor and posting group lists loaded.");}
    catch(e){set("message", "Unable to load BC lookup data: "+e.message);}
  };

  function mount(host) {
    root = document.createElement("div");
    root.className = "airiq-target";
    host.appendChild(root);
    var stateOpts = [["", "Select state"]].concat(
      states.map(function (s) {
        return [s, s];
      }),
    );
    var rule =
      '<div class="fields">' +
      inp("Vendor No.", "airline", "text", "") +
      lookupField("Airline Name", "airlinename") +
      lookupField("Vendor Posting Group", "ids") +
      sel("Commission basis", "basis", [
        ["booking", "Booking date"],
        ["travel", "Travel (flown) date"],
        ["combined", "Combined"],
      ]) +
      sel("Calculation base", "calcbase", [
        ["base", "Base fare"],
        ["yq", "Other Charges"],
        ["both", "Base fare + Other Charges"],
      ]) +
      inp("Applied commission % (from target)", "pct", "number", "0") +
      inp("TDS % on commission", "tdspct", "number", "2") +
      inp("GST % on commission", "gstpct", "number", "18") +
      sel("Our state", "ourstate", stateOpts) +
      sel("Airline state", "airstate", stateOpts) +
      sel("GST type", "gsttype", [
        ["auto", "Auto (by state)"],
        ["igst", "IGST"],
        ["cgst", "CGST + SGST"],
      ]) +
      '<div class="field" data-group="reversal"><label>Return reversal %</label><input data-id="rev" type="number" value="100" min="0" step="0.01"></div></div>';
    var dates =
      '<div class="fields">' +
      '<div data-group="bookFrom">' +
      inp("Booking date from", "bfrom", "date") +
      "</div>" +
      '<div data-group="bookTo">' +
      inp("Booking date to", "bto", "date") +
      "</div>" +
      '<div data-group="flownFrom">' +
      inp("Flown date from", "ffrom", "date") +
      "</div>" +
      '<div data-group="flownTo">' +
      inp("Flown date to", "fto", "date") +
      '</div><div class="group wide target-slabs"><h3>TARGET SLABS (ACHIEVEMENT IN CRORE)</h3><div data-id="slabrows"></div><button data-act="slabadd">Add target</button><p class="hint">Highest achieved threshold applies to the entire eligible base. Below the lowest target: Nil. 1 Crore = 1,00,00,000.</p></div></div>';
    var amounts =
      '<div class="fields">' +
      sel("Amounts from", "src", [
        ["manual", "Manual totals"],
        ["posted", "BC posted documents"],
      ]) +
      inp("PNR (optional)", "pnr", "text", "") +
      sel("Transaction", "ttype", [
        ["purchase", "Purchase"],
        ["return", "Purchase return"],
        ["both", "Both (net of purchase and return)"],
      ]) +
      group(
        "PURCHASE",
        inp("Base fare", "pbase", "number", "0") +
          inp("Other Charges", "pyq", "number", "0") +
          inp("Total", "ptotal", "text", "0.00"),
        "purchase",
      ) +
      group(
        "PURCHASE RETURN",
        inp("Base fare", "rbase", "number", "0") +
          inp("Other Charges", "ryq", "number", "0") +
          inp("Total", "rtotal", "text", "0.00"),
        "return",
      ) +
      group(
        "NET (PURCHASE MINUS RETURN)",
        inp("Base fare", "nbase", "text", "0.00") +
          inp("Other Charges", "nyq", "text", "0.00") +
          inp("Total", "ntotal", "text", "0.00"),
        "net",
      ) +
      "</div>";
    var breakdown =
      '<div class="breakdown"><span class="pill" data-id="pill">Purchase</span><div class="checks" data-id="periodText"></div>' +
      line("Base fare", "o-base") +
      line("Other Charges", "o-yq") +
      line("Total", "o-total", "strong") +
      line("Achievement (Cr)", "o-ach") +
      line("Target slab", "o-slab") +
      line("Commission base", "o-cb") +
      line("Commission %", "o-pct") +
      line("Purchase commission", "o-pcomm") +
      line("Return reversal", "o-rcomm") +
      line("Total commission", "o-totalcomm", "strong") +
      line("IGST", "o-igst") +
      line("CGST", "o-cgst") +
      line("SGST", "o-sgst") +
      line("Total GST (type not determined)", "o-gst-unclassified") +
      line("Invoice amount (with GST)", "o-invoice", "strong") +
      line("TDS on commission", "o-tds") +
      line("Net receivable", "o-net", "strong") +
      '<div class="fields" style="padding:12px 0 0">' +
      inp("Received on", "recdate", "date") +
      inp("Received in (bank / ID)", "recin", "text") +
      "</div>" +
      '<div role="status" aria-live="polite" data-id="actionMessage" class="status"></div><div class="actions"><button class="primary" data-act="fetch">Fetch BC Posted Data</button><button data-act="add">Add to Statement</button><button data-act="reset">Clear amounts</button></div></div>';
    var cols = [
      "Serial No.",
      "PNR",
      "Airline",
      "Airline IDs",
      "Vendor No.",
      "Vendor Posting Group",
      "Type",
      "Basis",
      "Period",
      "Commission base",
      "%",
      "Commission",
      "GST",
      "Invoice amount",
      "TDS",
      "Net receivable",
      "GST %",
      "GST Type",
      "TDS %",
      "Received on",
      "Received in",
      "Status",
      "Delete",
    ];
    root.innerHTML =
      '<div class="target-title"><div class="eyebrow">AIRIQ 365 LIMITED</div><h1>Target Incentive Calculator</h1></div>' +
      '<div class="hub"><div class="target-left-column">' +
      card("rule", "01", "Target Incentive rule", rule) +
      card("amounts", "03", "Ticket", amounts) +
      "</div>" +
      '<div class="center"><div class="core"><div class="eyebrow">NET RECEIVABLE</div><strong data-id="central">0.00</strong><div class="sub" data-id="centralComm">Commission 0.00</div><div class="sub" data-id="centralGST">GST 0.00</div><div class="sub" data-id="centralTDS">TDS 0.00</div></div></div>' +
      '<div class="target-right-column">' +
      card("period", "02", "Rule period", dates) +
      card("result", "04", "Breakdown", breakdown) +
      "</div></div>" +
      '<section class="card statement"><div class="statement-head"><div><div class="eyebrow">STATEMENT · PREVIEW & SAVED THIS SESSION</div><h2>Target Incentive statement</h2></div>' +
      '<div class="statement-buttons"><span class="status" data-id="totstatus">Received 0.00 | Pending 0.00</span><button data-act="copy">Copy for Excel</button><button data-act="clear">Clear view</button></div></div>' +
      '<div class="table-scroll"><table><thead><tr>' +
      cols
        .map(function (c) {
          return "<th>" + c + "</th>";
        })
        .join("") +
      '</tr></thead><tbody data-id="tableBody"></tbody><tfoot><tr><td colspan="11">Saved totals</td><td class="number" data-id="sumcomm">0.00</td><td class="number" data-id="sumgst">0.00</td><td class="number" data-id="suminvoice">0.00</td><td class="number" data-id="sumtds">0.00</td><td class="number" data-id="sumnet">0.00</td><td colspan="7"></td></tr></tfoot></table></div><div class="empty" data-id="empty">No preview or saved entries in this session. Fetch posted data to preview.</div><div class="status" data-id="message" style="padding:0 20px 15px"></div></section>';
    ["ptotal", "rtotal", "nbase", "nyq", "ntotal"].forEach(function (k) {
      get(k).readOnly = true;
    });
    get("ourstate").value = "West Bengal";
    get("pnr").maxLength = 10;
    get("src").value = "posted";
    renderSlabs();
    setupLookup("airlinename");
    setupLookup("ids");
    root.addEventListener("click", function(e) {
      if (!e.target.closest(".target-lookup")) closeLookups();
    });
    root.addEventListener("input", function (e) {
      if (["pnr", "basis", "bfrom", "bto", "ffrom", "fto", "ttype", "src"].indexOf(e.target.dataset.id) >= 0) { fetchedKey = ""; pendingKey = ""; renderRows(); }
      if (e.target.dataset.slabField) slabs[+e.target.dataset.index][e.target.dataset.slabField] = e.target.value === "" ? NaN : Number(e.target.value);
      if (e.target.matches("input,select")) calculate();
    });
    root.addEventListener("change", function (e) {
      if (e.target.matches("input,select")) {
        var id = e.target.getAttribute("data-id");
        if (["pnr", "basis", "bfrom", "bto", "ffrom", "fto", "ttype", "src"].indexOf(id) >= 0 && (get("src").value === "posted" || id === "src")) {
          ["pbase", "pyq", "rbase", "ryq"].forEach(function (k) { get(k).value = "0"; });
          fetchedKey = ""; pendingKey = ""; renderRows();
          set("message", "Filters changed. Click Fetch BC Posted Data to refresh totals.");
        }
        calculate();
      }
    });
    root.addEventListener("click", function (e) {
      var button = e.target.closest("button[data-act]");
      if (!button) return;
      var action = button.dataset.act;
      if (savingBatch || deletingId) return;
      if (action === "slabadd") { slabs.push({from:0,pct:0}); renderSlabs(); calculate(); }
      else if (action === "slabremove") { slabs.splice(+button.dataset.index,1); renderSlabs(); calculate(); }
      else if (action === "fetch") fetchPosted();
      else if (action === "add") add();
      else if (action === "reset") reset();
      else if (action === "clear") {
        rows = []; fetchedKey = ""; pendingKey = "";
        renderRows();
        set("message", "View cleared only. BC records are unchanged.");
      } else if (action === "copy") copy();
      else if (action === "remove") {
        deleteRow(button.dataset.recordId);
      }
    });
    calculate();
    renderRows();
  }
  function renderSlabs() {
    var host = get("slabrows"); host.innerHTML = "";
    slabs.forEach(function(s,i) {
      var row = document.createElement("div"); row.className = "target-slab-row";
      [["At or above (Cr)","from"],["Commission %","pct"]].forEach(function(pair) {
        var label = document.createElement("label"); label.textContent = pair[0];
        var input = document.createElement("input"); input.type="number"; input.min="0"; input.step="any";
        input.value = Number.isFinite(s[pair[1]]) ? s[pair[1]] : "";
        input.dataset.slabField=pair[1]; input.dataset.index=i;
        label.appendChild(input); row.appendChild(label);
      });
      var b=document.createElement("button"); b.type="button"; b.dataset.act="slabremove"; b.dataset.index=i; b.textContent="Remove"; row.appendChild(b); host.appendChild(row);
    });
  }
  function selectSlab(base, targets) {
    var seen = new Set();
    var valid = targets.every(function(s) {
      if (!Number.isFinite(s.from) || !Number.isFinite(s.pct) || s.from < 0 || s.pct < 0 || seen.has(s.from)) return false;
      seen.add(s.from); return true;
    });
    if (!valid) return {valid:false, hit:null, pct:0};
    var hit=targets.slice().sort(function(a,b){return b.from-a.from;}).find(function(s){return base/1e7>=s.from;});
    return {valid:true,hit:hit||null,pct:hit?hit.pct:0};
  }
  function toggle(group, yes) {
    root.querySelectorAll('[data-group="' + group + '"]').forEach(function (x) {
      x.hidden = !yes;
    });
  }
  function calculate() {
    if (!root) return null;
    var basis = get("basis").value,
      mode = get("ttype").value,
      src = get("src").value;
    toggle("bookFrom", basis !== "travel");
    toggle("bookTo", basis !== "travel");
    toggle("flownFrom", basis !== "booking");
    toggle("flownTo", basis !== "booking");
    toggle("purchase", mode !== "return");
    toggle("return", mode !== "purchase");
    toggle("net", mode === "both");
    toggle("reversal", mode !== "purchase");
    var posted = src === "posted";
    get("gstpct").value = "18";
    get("gstpct").readOnly = true;
    get("airline").readOnly = true;
    get("pct").readOnly = true;
    get("airstate").disabled = false; // Allow manual state selection
    ["pbase", "pyq", "rbase", "ryq"].forEach(function (k) {
      get(k).readOnly = posted;
    });

    var pb = mode !== "return" ? read("pbase") : 0,
      py = mode !== "return" ? read("pyq") : 0;
    var rb = mode !== "purchase" ? read("rbase") : 0,
      ry = mode !== "purchase" ? read("ryq") : 0;
    get("ptotal").value = val(pb + py);
    get("rtotal").value = val(rb + ry);
    get("nbase").value = val(pb - rb);
    get("nyq").value = val(py - ry);
    get("ntotal").value = val(pb + py - rb - ry);
    var cbf = function (b, y) {
      return get("calcbase").value === "base"
        ? b
        : get("calcbase").value === "yq"
          ? y
          : b + y;
    };
    var cp = cbf(pb, py),
      cr = cbf(rb, ry),
      slab = selectSlab(cp-cr, slabs),
      pct = slab.pct,
      rev = get("rev").value === "" ? 100 : read("rev");
    var slabLabel = !slab.valid ? "Invalid / duplicate target slabs" : slab.hit ? "At or above " + slab.hit.from + " Cr" : "Below target (Nil)";
    get("pct").value = pct;
    set("o-ach", val((cp-cr)/1e7) + " Cr");
    set("o-slab", slabLabel);
    var commP = round((cp * pct) / 100),
      commR = round((((cr * pct) / 100) * rev) / 100),
      comm = round(commP - commR);
    var gstPct = read("gstpct"),
      tdsPct = read("tdspct"),
      gst = round((comm * gstPct) / 100),
      tds = round((comm * tdsPct) / 100);
    var invoice = round(comm + gst),
      net = round(invoice - tds),
      gstChoice = get("gsttype").value;
    var our = get("ourstate").value,
      air = get("airstate").value;
    var gstType =
      gstChoice === "auto"
        ? selectedGroup && (!our || !air)
          ? "unclassified"
          : our && air && our === air
            ? "cgst"
            : "igst"
        : gstChoice;
    var cgst = gstType === "cgst" ? round(gst / 2) : 0,
      sgst = gstType === "cgst" ? round(gst - cgst) : 0,
      igst = gstType === "igst" ? gst : 0;
    var trans =
      mode === "purchase"
        ? "Purchase"
        : mode === "return"
          ? "Purchase return"
          : "Net of purchase and return";
    trans += " (" + slabLabel + ")";
    var basisLabel =
      basis === "booking"
        ? "Booking date"
        : basis === "travel"
          ? "Travel date"
          : "Combined";
    var dates = [];
    if (basis !== "travel")
      dates.push("Booking " + period(get("bfrom").value, get("bto").value));
    if (basis !== "booking")
      dates.push("Flown " + period(get("ffrom").value, get("fto").value));
    set("pill", trans);
    set("periodText", dates.join(" | "));
    [
      ["o-base", pb - rb],
      ["o-yq", py - ry],
      ["o-total", pb + py - rb - ry],
      ["o-cb", cp - cr],
      ["o-pcomm", commP],
      ["o-rcomm", -commR],
      ["o-totalcomm", comm],
      ["o-igst", igst],
      ["o-cgst", cgst],
      ["o-sgst", sgst],
      ["o-gst-unclassified", gst],
      ["o-invoice", invoice],
      ["o-tds", -tds],
      ["o-net", net],
      ["central", net],
    ].forEach(function (e) {
      set(e[0], val(e[1]));
    });
    set("o-pct", val(pct) + "%");
    set("centralComm", "Commission " + val(comm));
    set("centralGST", "GST " + val(gst));
    set("centralTDS", "TDS " + val(tds));
    // GST rows show the exact interstate/intrastate split, as in the source HTML.
    ["o-igst", "o-cgst", "o-sgst"].forEach(function (k) {
      get(k).parentNode.hidden =
        gstType === "unclassified" || (gstType === "igst" ? k !== "o-igst" : k === "o-igst");
    });
    get("o-gst-unclassified").parentNode.hidden = gstType !== "unclassified";
    return {
      slabValid: slab.valid,
      ref: get("pnr").value.trim().toUpperCase(),
      airline: selectedVendor ? selectedVendor.name : (selectedGroup ? selectedGroup.code : ""),
      ids: selectedVendor ? selectedVendor.no : (selectedGroup ? selectedGroup.code : ""),
      vendorNo: selectedVendor ? selectedVendor.no : "",
      postingGroup: selectedGroup ? selectedGroup.code : "",
      type: trans,
      basis: basisLabel,
      period: dates.join(" | "),
      base: round(cp - cr),
      pct: pct,
      comm: comm,
      gst: gst,
      invoice: invoice,
      tds: tds,
      net: net,
      recdate: get("recdate").value,
      recin: get("recin").value.trim(),
      gstType: gstType,
      gstPct: gstPct,
      tdsPct: tdsPct,
    };
  }
  function reset() {
    ["pbase", "pyq", "rbase", "ryq", "recdate", "recin"].forEach(
      function (k) {
        get(k).value = "";
      },
    );
    get("src").value = "manual";
    fetchedKey = ""; pendingKey = ""; renderRows();
    set("message", "");
    calculate();
  }
  function queuePreview(r) {
    if (!r.slabValid) { set("message", "Enter valid non-negative target slabs with unique thresholds."); return false; }
    r.previewId = "preview-" + (++previewSequence);
    rows.push(r);
    renderRows();
    return true;
  }
  function add() {
    if (savingBatch || deletingId) return;
    if (pendingKey) { set("message", "Wait for the current fetch to finish before saving."); return; }
    if (!window.Microsoft || !Microsoft.Dynamics || !Microsoft.Dynamics.NAV) {
      set("message", "Business Central connection unavailable."); return;
    }
    var batch = rows.filter(function(r) { return !r.statementId; });
    // Preserve the original direct Add flow for manual totals when no previews exist.
    if (!batch.length && get("src").value === "manual") {
      if (!validSelection()) return;
      if (!queuePreview(calculate())) return;
      batch = rows.filter(function(r) { return !r.statementId; });
    }
    if (!batch.length) { set("message", "No unsaved previews. Fetch BC Posted Data first."); return; }
    savingBatch = batch;
    renderRows();
    set("message", "Saving " + batch.length + " statement(s) in Business Central...");
    try {
      Microsoft.Dynamics.NAV.InvokeExtensibilityMethod("StatementSaveRequested", [JSON.stringify(batch)], false, function () {}, saveFailed);
    } catch (e) { saveFailed(); }
  }
  function saveFailed() {
    savingBatch = null;
    renderRows();
    set("message", "Batch save not confirmed. Previews retained. Check the BC Statement list before retrying.");
  }
  window.StatementsSaved = function (responseJson) {
    if (!savingBatch) return;
    try {
      var result = JSON.parse(responseJson);
      if (!Array.isArray(result) || result.length !== savingBatch.length) throw new Error("Unexpected batch result");
      var seen = Object.create(null);
      result.forEach(function(item, i) {
        if (item.previewId !== savingBatch[i].previewId || !item.serialNo || !item.statementId || seen[item.statementId]) throw new Error("Invalid statement identity");
        seen[item.statementId] = true;
      });
      result.forEach(function(item, i) {
        savingBatch[i].serialNo = item.serialNo;
        savingBatch[i].statementId = item.statementId;
      });
      var count = savingBatch.length;
      savingBatch = null;
      fetchedKey = "";
      renderRows();
      set("message", count + " statement(s) saved in Business Central. Clear view does not delete BC records.");
    } catch(e) { saveFailed(); }
  };
  function deleteRow(id) {
    if (deletingId || savingBatch) return;
    var preview = rows.find(function(r) { return !r.statementId && r.previewId === id; });
    if (preview) {
      rows = rows.filter(function(r) { return r !== preview; });
      renderRows();
      set("message", "Unsaved preview removed. No BC record was deleted."); return;
    }
    var row = rows.find(function(r){ return r.statementId === id; });
    if (!row || !id) return;
    deletingId = id;
    renderRows();
    set("message", "Confirm deletion in Business Central: " + row.serialNo);
    function failed() {
      if (deletingId !== id) return;
      deletingId = null;
      renderRows();
      set("message", "Delete not confirmed. Check the BC Statement list before retrying.");
    }
    try {
      Microsoft.Dynamics.NAV.InvokeExtensibilityMethod("StatementDeleteRequested", [row.serialNo, id], false, function(){}, failed);
    } catch(e) { failed(); }
  }
  window.StatementDeleted = function(id, deleted) {
    if (deletingId !== id) return;
    if (deleted) rows = rows.filter(function(r){ return r.statementId !== id; });
    deletingId = null;
    renderRows();
    set("message", deleted ? "Statement permanently deleted from Business Central." : "Deletion cancelled. Statement unchanged.");
  };
  function renderRows() {
    var body = get("tableBody");
    body.innerHTML = "";
    var sums = {
      comm: 0,
      gst: 0,
      invoice: 0,
      tds: 0,
      net: 0,
      received: 0,
      pending: 0,
    };
    rows.forEach(function (r, i) {
      var tr = document.createElement("tr");
      var vals = [
        r.serialNo || "",
        r.ref,
        r.airline,
        r.ids,
        r.vendorNo,
        r.postingGroup,
        r.type,
        r.basis,
        r.period,
        val(r.base),
        val(r.pct) + "%",
        val(r.comm),
        val(r.gst),
        val(r.invoice),
        val(r.tds),
        val(r.net),
        val(r.gstPct) + "%",
        r.gstType,
        val(r.tdsPct) + "%",
        r.recdate,
        r.recin,
        r.statementId ? (r.recdate ? "Received" : "Pending") : "Not saved (" + (r.recdate ? "Received" : "Pending") + ")",
      ];
      vals.forEach(function (v, j) {
        var td = document.createElement("td");
        td.textContent = v;
        if (j === 12 && r.gstType === "unclassified") {
          td.textContent = v + " *";
          td.title = "Total GST only; tax type not determined. Verify classification before tax invoicing.";
        }
        if (j >= 9 && j <= 15) td.className = "number";
        tr.appendChild(td);
      });
      var td = document.createElement("td"),
        b = document.createElement("button");
      b.className = "small-btn danger";
      b.textContent = "Delete";
      b.title = r.statementId ? "Permanently delete " + r.serialNo : "Remove unsaved preview";
      b.disabled = !!deletingId || !!savingBatch;
      b.dataset.act = "remove";
      b.dataset.recordId = r.statementId || r.previewId;
      td.appendChild(b);
      tr.appendChild(td);
      body.appendChild(tr);
      if (!r.statementId) { tr.classList.add("target-draft"); return; }
      ["comm", "gst", "invoice", "tds", "net"].forEach(function (k) {
        sums[k] += r[k];
      });
      sums[r.recdate ? "received" : "pending"] += r.net;
    });
    ["comm", "gst", "invoice", "tds", "net"].forEach(function (k) {
      set("sum" + k, val(sums[k]));
    });
    set(
      "totstatus",
      "Saved: Received " + val(sums.received) + " | Pending " + val(sums.pending) + " | Unsaved (" + rows.filter(function(r){return !r.statementId;}).length + ") " + val(rows.reduce(function(total,r){return total + (r.statementId ? 0 : r.net);},0)),
    );
    get("empty").hidden = rows.length > 0;
    root.querySelector('[data-act="add"]').disabled = !!savingBatch || !!deletingId || !!pendingKey;
    root.querySelector('[data-act="fetch"]').disabled = !!savingBatch || !!deletingId || !!pendingKey;
  }
  function copy() {
    if (!rows.some(function(r){return !!r.statementId;})) {
      set("message", "No saved statements to copy.");
      return;
    }
    var lines = [
      [
        "Serial No.",
        "PNR",
        "Airline",
        "Airline IDs",
        "Vendor No.",
        "Vendor Posting Group",
        "Type",
        "Basis",
        "Period",
        "Commission base",
        "%",
        "Commission",
        "GST",
        "Invoice amount",
        "TDS",
        "Net receivable",
        "GST %",
      "GST Type",
      "TDS %",
      "Received on",
        "Received in",
        "Status",
      ].join("\t"),
    ];
    rows.filter(function(r){return !!r.statementId;}).forEach(function (r) {
      lines.push(
        [
          r.serialNo,
          r.ref,
          r.airline,
          r.ids,
          r.vendorNo,
          r.postingGroup,
          r.type,
          r.basis,
          r.period,
          r.base.toFixed(2),
          r.pct.toFixed(2),
          r.comm.toFixed(2),
          r.gst.toFixed(2),
          r.invoice.toFixed(2),
          r.tds.toFixed(2),
          r.net.toFixed(2),
          val(r.gstPct) + "%",
        r.gstType,
        val(r.tdsPct) + "%",
        r.recdate,
          r.recin,
          r.recdate ? "Received" : "Pending",
        ].join("\t"),
      );
    });
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(lines.join("\n")).then(
        function () {
          set("message", "Copied for Excel.");
        },
        function () {
          set("message", "Clipboard was blocked by the browser.");
        },
      );
    } else set("message", "Clipboard is unavailable in this client.");
  }
  window.AIRIQTargetIncentiveMount = mount;
  function fetchPosted() {
    if (get("src").value !== "posted") {
      set("message", "Select Amounts from: BC posted documents first.");
      return;
    }
    var payload = {
      vendorNo: selectedVendor ? selectedVendor.no : "",
      postingGroup: selectedGroup ? selectedGroup.code : "",
      pnr: get("pnr").value.trim().toUpperCase(),
      basis: get("basis").value,
      ttype: get("ttype").value,
      bfrom: get("bfrom").value,
      bto: get("bto").value,
      ffrom: get("ffrom").value,
      fto: get("fto").value,
    };
    if (!validSelection()) return;
    if (!selectSlab(0, slabs).valid) { set("message", "Enter valid non-negative target slabs with unique thresholds."); return; }
    if ((payload.basis === "booking" || payload.basis === "combined") && (!payload.bfrom || !payload.bto)) {
      set("message", "Select both Booking date From and To.");
      return;
    }
    if ((payload.basis === "travel" || payload.basis === "combined") && (!payload.ffrom || !payload.fto)) {
      set("message", "Select both Flown date From and To.");
      return;
    }
    if ((payload.basis === "booking" || payload.basis === "combined") && payload.bfrom > payload.bto ||
        (payload.basis === "travel" || payload.basis === "combined") && payload.ffrom > payload.fto) {
      set("message", "Date From cannot be later than Date To.");
      return;
    }
    if (!window.Microsoft || !Microsoft.Dynamics || !Microsoft.Dynamics.NAV) {
      set("message", "Business Central add-in bridge is not available.");
      return;
    }
    payload.requestId = String(++requestSequence);
    fetchedKey = ""; renderRows();
    pendingKey = payload.requestId;
    renderRows();
    ["pbase", "pyq", "rbase", "ryq"].forEach(function(k){ get(k).value = "0"; });
    calculate();
    set("message", "Fetching matching posted purchase/return lines for the selected scope...");
    var request = pendingKey;
    function failed() {
      if (pendingKey !== request) return;
      pendingKey = ""; fetchedKey = "";
      renderRows();
      set("message", "BC fetch failed. Check the selected filters and try again.");
    }
    try {
      Microsoft.Dynamics.NAV.InvokeExtensibilityMethod("PostedDataRequested", [JSON.stringify(payload)], false, function(){}, failed);
    } catch(e) { failed(); }
  }
  window.AIRIQTargetIncentiveMount = mount;
  window.SetPostedData = function (payload) {
    try {
      var d = JSON.parse(payload);
      // Ignore a response if the user changed filters while the BC call was running.
      if (!pendingKey || d.requestId !== pendingKey || get("src").value !== "posted") return;
      if (!d.ok) {
        pendingKey = ""; renderRows();
        set("message", d.message || "Posted data could not be fetched.");
        return;
      }
      if (!get("airstate").value) applyState(d.airlineState);
      get("pbase").value = d.pbase || 0;
      get("pyq").value = d.pyq || 0;
      get("rbase").value = d.rbase || 0;
      get("ryq").value = d.ryq || 0;
      fetchedKey = pendingKey; pendingKey = "";
      if (!queuePreview(calculate())) { renderRows(); return; }
      set(
        "message",
        (d.message || "Posted data fetched.") + " Preview added; click Add to Statement to save." +
          (!get("airstate").value
            ? (selectedGroup ? " Group state is unavailable or mixed. Total GST can be saved; verify tax classification before invoicing." : " Vendor state could not be matched to the calculator state list; verify GST type before using the result.")
            : ""),
      );
    } catch (e) {
      pendingKey = ""; fetchedKey = ""; renderRows();
      set("message", "Invalid BC data response: " + e.message);
    }
  };
})();
