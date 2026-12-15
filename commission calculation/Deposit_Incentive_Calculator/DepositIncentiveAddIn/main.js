
window.AIRIQDepositMount = function(host){
  host.innerHTML = `<header><div class="hwrap"><div class="eyebrow">AIRIQ 365 LIMITED</div><h1>Deposit Incentive Calculator</h1></div></header>
  <div class="vendorlookup"><div class="fld"><label for="dep-vendor">Vendor No. (optional)</label><input class="inp" id="dep-vendor" maxlength="20" placeholder="V00010"></div><button type="button" class="btn ghost" id="dep-fetch">Fetch Vendor Details</button><span id="dep-fetch-msg" class="status" role="status"></span></div>
  <datalist id="airlines"><option value="IndiGo"><option value="SpiceJet"><option value="Air India"><option value="Akasa Air"></datalist><datalist id="recopts"></datalist><div id="panel-dep"></div>`;
  var $ = function(id){ return document.getElementById(id); };
  var fmt = new Intl.NumberFormat('en-IN',{minimumFractionDigits:2,maximumFractionDigits:2});
  function fitNum(el){ var n = el.textContent.length; el.style.fontSize = n <= 11 ? '' : (n <= 13 ? '24px' : (n <= 15 ? '20px' : '17px')); }
  function num(id){ var v = parseFloat($(id).value); return isFinite(v) ? v : 0; }
  function r2(n){ return Math.round((n + Number.EPSILON) * 100) / 100; }
  function pd(s){
    if(!s) return '';
    var d = new Date(s + 'T00:00:00');
    return d.toLocaleDateString('en-IN',{day:'2-digit',month:'short',year:'numeric'});
  }
  function rangeText(from, to){
    if(from && to) return pd(from) + ' to ' + pd(to);
    if(from) return 'from ' + pd(from);
    if(to) return 'up to ' + pd(to);
    return 'no limit set';
  }
  var session = Object.create(null);
  function loadJSON(key){ return session[key] || null; }
  function saveJSON(key,val){ session[key]=JSON.parse(JSON.stringify(val)); }
  function dropKey(key){ delete session[key]; }
  function strList(key){ return loadJSON(key) || []; }
  var allIds = [], banks = [], stmts = [];
  function stmtDel(st){ var i=stmts.indexOf(st); if(i>=0) stmts.splice(i,1); }
  /* ---------- suggestions for "Received in" ---------- */
  function recOptions(){
    var dl = $('recopts'); dl.textContent = '';
    var seen = {};
    allIds.concat(banks).forEach(function(v){
      if(seen[v]) return; seen[v] = 1;
      var o = document.createElement('option'); o.value = v; dl.appendChild(o);
    });
  }
  function rememberBank(v){
    if(v && banks.indexOf(v) < 0 && allIds.indexOf(v) < 0){ banks.push(v); saveJSON('airiq_banks', banks); recOptions(); }
  }

  /* ---------- Airline ID's multi-select (one per tab, shared list) ---------- */
  var msList = [];
  function refreshMs(){ msList.forEach(function(m){ m.render(); }); recOptions(); }
  function makeMs(p, onChange){
    var inst = { selected: [], onChange: onChange, dead: false };
    function q(b){ return $(p + b); }
    inst.ids = function(){ return allIds.filter(function(x){ return inst.selected.indexOf(x) > -1; }); };
    function text(){
      var s = inst.ids(), t = q('ms-text');
      if(!t) return;
      if(!s.length) t.textContent = "Select ID's";
      else if(s.length <= 2) t.textContent = s.join(', ');
      else t.textContent = s.length + ' selected';
    }
    inst.render = function(){
      if(inst.dead) return;
      var list = q('ms-list'); if(!list) return;
      list.textContent = '';
      if(!allIds.length){
        var e = document.createElement('li');
        e.className = 'ms-empty';
        e.textContent = "No ID's yet. Type one above and press Add.";
        list.appendChild(e);
      }
      allIds.forEach(function(id){
        var li = document.createElement('li'); li.className = 'ms-item';
        var lab = document.createElement('label');
        var cb = document.createElement('input'); cb.type = 'checkbox';
        cb.checked = inst.selected.indexOf(id) > -1;
        cb.addEventListener('change', function(){
          var i = inst.selected.indexOf(id);
          if(cb.checked && i < 0) inst.selected.push(id);
          if(!cb.checked && i > -1) inst.selected.splice(i, 1);
          text(); inst.onChange();
        });
        var sp = document.createElement('span'); sp.textContent = id;
        lab.appendChild(cb); lab.appendChild(sp);
        var rm = document.createElement('button');
        rm.type = 'button'; rm.className = 'rm'; rm.textContent = 'x';
        rm.setAttribute('aria-label', 'Remove ID ' + id);
        rm.addEventListener('click', function(){
          allIds.splice(allIds.indexOf(id), 1);
          msList.forEach(function(m){ var j = m.selected.indexOf(id); if(j > -1) m.selected.splice(j, 1); });
          saveJSON('airiq_ids', allIds); refreshMs();
          msList.forEach(function(m){ m.onChange(); });
        });
        li.appendChild(lab); li.appendChild(rm);
        list.appendChild(li);
      });
      text();
    };
    function add(){
      q('ms-new').value.split(',').forEach(function(x){
        var v = x.trim();
        if(!v) return;
        if(allIds.indexOf(v) < 0) allIds.push(v);
        if(inst.selected.indexOf(v) < 0) inst.selected.push(v);
      });
      q('ms-new').value = '';
      saveJSON('airiq_ids', allIds); refreshMs(); inst.onChange();
    }
    function open(o){
      q('ms-panel').hidden = !o;
      q('ms-btn').setAttribute('aria-expanded', o ? 'true' : 'false');
    }
    q('ms-btn').addEventListener('click', function(){ open(q('ms-panel').hidden); });
    q('ms-addbtn').addEventListener('click', add);
    q('ms-new').addEventListener('keydown', function(e){ if(e.key === 'Enter'){ e.preventDefault(); add(); } });
    q('ms-all').addEventListener('click', function(){ inst.selected = allIds.slice(); inst.render(); inst.onChange(); });
    q('ms-none').addEventListener('click', function(){ inst.selected = []; inst.render(); inst.onChange(); });
    document.addEventListener('click', function(e){
      if(inst.dead) return;
      var el = q('ms'); if(!el) return;
      if(!el.contains(e.target)) open(false);
    });
    q('ms').addEventListener('keydown', function(e){ if(e.key === 'Escape'){ open(false); q('ms-btn').focus(); } });
    inst.destroy = function(){ inst.dead = true; var i = msList.indexOf(inst); if(i > -1) msList.splice(i, 1); };
    msList.push(inst);
    return inst;
  }

  /* ---------- statement table (one per tab, saved in this browser) ---------- */
  function makeStatement(cfg){
    var st = { rows: [], label: cfg.label, kind: cfg.kind };
    var stored = loadJSON(cfg.store);
    if(Array.isArray(stored)) st.rows = stored.filter(function(r){ return r && typeof r === 'object' && typeof r.net === 'number'; });
    if(cfg.normalize) st.rows.forEach(cfg.normalize);
    function persist(){ saveJSON(cfg.store, st.rows); }
    st.persist = persist; stmts.push(st);
    function status(r){ return r.recDate ? 'Received' : 'Pending'; }
    function summary(){
      var keys = Object.keys(cfg.totals), tot = {}, rec = 0, pen = 0;
      keys.forEach(function(k){ tot[k] = 0; });
      st.rows.forEach(function(r){
        keys.forEach(function(k){ tot[k] += cfg.totals[k](r); });
        if(r.recDate) rec += r.net; else pen += r.net;
      });
      keys.forEach(function(k){ $(k).textContent = fmt.format(r2(tot[k])); });
      $(cfg.sum).textContent = 'Received ' + fmt.format(r2(rec)) + '  |  Pending ' + fmt.format(r2(pen));
      $(cfg.empty).hidden = st.rows.length > 0;
    }
    st.render = function(){
      var tb = $(cfg.tbody); tb.textContent = '';
      st.rows.forEach(function(r, i){
        var tr = document.createElement('tr');
        function td(t, cls){ var c = document.createElement('td'); c.textContent = t; if(cls) c.className = cls; tr.appendChild(c); return c; }
        cfg.cols.forEach(function(col){ td(col.f(r, i), col.cls); });

        var cd = document.createElement('td');
        var di = document.createElement('input'); di.type = 'date'; di.className = 'inp sm'; di.value = r.recDate || '';
        di.setAttribute('aria-label', 'Received on, line ' + (i + 1));
        di.readOnly = true;
        cd.appendChild(di); tr.appendChild(cd);

        var cb = document.createElement('td');
        var bi = document.createElement('input'); bi.type = 'text'; bi.className = 'inp sm'; bi.value = r.recIn || '';
        bi.setAttribute('list', 'recopts'); bi.setAttribute('placeholder', 'Bank or ID');
        bi.setAttribute('aria-label', 'Received in, line ' + (i + 1));
        bi.readOnly = true;
        cb.appendChild(bi); tr.appendChild(cb);

        var cs = td(status(r), 'stat ' + (r.recDate ? 'got' : 'wait'));
        di.addEventListener('change', function(){
          r.recDate = di.value; cs.textContent = status(r);
          cs.className = 'stat ' + (r.recDate ? 'got' : 'wait'); summary(); persist();
        });
        bi.addEventListener('change', function(){ r.recIn = bi.value.trim(); rememberBank(r.recIn); persist(); });

        var c = document.createElement('td');
        var b = document.createElement('button');
        b.type = 'button'; b.className = 'rm'; b.textContent = 'x';
        b.setAttribute('aria-label', 'Hide line ' + (i + 1));
        b.title = 'Hide from view only; BC record remains';
        b.addEventListener('click', function(){ st.rows.splice(i, 1); persist(); st.render(); $(cfg.status).textContent = 'Row hidden only. BC records unchanged.'; });
        c.appendChild(b); tr.appendChild(c);
        tb.appendChild(tr);
      });
      summary();
    };
    st.add = function(row){ st.rows.push(row); persist(); st.render(); };
    $(cfg.clear).addEventListener('click', function(){ st.rows = []; persist(); st.render(); $(cfg.status).textContent = 'View cleared only. BC records unchanged.'; });
    $(cfg.copy).addEventListener('click', function(){
      if(!st.rows.length){ $(cfg.status).textContent = 'Nothing to copy.'; return; }
      var lines = [cfg.copyHead.concat(['Received on','Received in','Status']).join('\t')];
      st.rows.forEach(function(r, i){
        lines.push(cfg.copyRow(r, i).concat([r.recDate || '', r.recIn || '', status(r)]).join('\t'));
      });
      try{
        navigator.clipboard.writeText(lines.join('\n')).then(
          function(){ $(cfg.status).textContent = 'Copied.'; },
          function(){ $(cfg.status).textContent = 'Copy blocked by the browser.'; }
        );
      }catch(e){ $(cfg.status).textContent = 'Copy blocked by the browser.'; }
    });
    return st;
  }

  /* =====================  TABS (commission, incentive types, new type)  ===================== */
  var ICON_PCT = '<path d="M19 5L5 19"/><circle cx="7" cy="7" r="2.5"/><circle cx="17" cy="17" r="2.5"/>';
  var ICON_CAL = '<rect x="3.5" y="5" width="17" height="15" rx="2.5"/><path d="M8 3v4M16 3v4M3.5 10h17"/>';
  var ICON_RES = '<rect x="5" y="3" width="14" height="18" rx="2.5"/><path d="M8.5 7.5h7M9 12h.01M12 12h.01M15 12h.01M9 16h.01M12 16h.01M15 16h.01"/>';
  var ICON_LIST = '<path d="M8 6h12M8 12h12M8 18h12M4 6h.01M4 12h.01M4 18h.01"/>';
  function head(cat, titleHtml, icon, numTxt, flush){
    return '<div class="chead' + (flush ? ' flush' : '') + '"><span class="ico"><svg viewBox="0 0 24 24" width="24" height="24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + icon + '</svg></span><div class="ctitle"><span class="eyebrow">' + cat + '</span><h2>' + titleHtml + '</h2></div>' + (numTxt ? '<span class="cnum">' + numTxt + '</span>' : '') + '</div>';
  }

  function tpl(k){
    return '<div class="ptop"><button type="button" class="lnk" id="' + k + '-del">Delete this tab</button></div>' +
    '<div class="hub three">' +
    '<svg class="links" viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true"><line x1="50" y1="50" x2="18" y2="24"/><line x1="50" y1="50" x2="18" y2="76"/><line x1="50" y1="50" x2="82" y2="50"/></svg>' +

    '<section class="card c1">' + head('RULE', '<span data-fill="name"></span> rule', ICON_PCT, '01') +
    '<div class="body">' +
      '<div class="fld"><label for="' + k + '-airline">Airline</label><input id="' + k + '-airline" class="inp" type="text" list="airlines" placeholder="IndiGo"></div>' +
      '<div class="fld ms" id="' + k + '-ms"><label for="' + k + '-ms-btn">Airline ID\'s</label>' +
        '<button type="button" id="' + k + '-ms-btn" class="inp ms-btn" aria-haspopup="true" aria-expanded="false"><span id="' + k + '-ms-text">Select ID\'s</span><span aria-hidden="true">&#9662;</span></button>' +
        '<div id="' + k + '-ms-panel" class="ms-panel" hidden>' +
          '<div class="ms-add"><input id="' + k + '-ms-new" class="inp" type="text" placeholder="Type ID, or several separated by commas" aria-label="New airline ID"><button type="button" id="' + k + '-ms-addbtn" class="btn primary">Add</button></div>' +
          '<div class="ms-tools"><button type="button" id="' + k + '-ms-all" class="lnk">Select all</button><button type="button" id="' + k + '-ms-none" class="lnk">Clear</button></div>' +
          '<ul id="' + k + '-ms-list" class="ms-list"></ul>' +
        '</div></div>' +
      '<div class="fld"><label for="' + k + '-mode">Calculation</label><select id="' + k + '-mode" class="inp"><option value="percent">Percentage</option><option value="fixed">Fixed amount</option></select></div>' +
      '<div class="fld" id="' + k + '-pct-w"><label for="' + k + '-pct">Percentage %</label><input id="' + k + '-pct" class="inp" type="number" inputmode="decimal" step="0.01" min="0" placeholder="0.00"></div>' +
      '<div class="fld" id="' + k + '-fixed-w" hidden><label for="' + k + '-fixed">Fixed amount</label><input id="' + k + '-fixed" class="inp" type="number" inputmode="decimal" step="0.01" min="0" placeholder="0.00"></div>' +
      '<div class="fld"><label for="' + k + '-tds">TDS %</label><input id="' + k + '-tds" class="inp" type="number" inputmode="decimal" step="0.01" min="0" value="2"></div>' +
      '<div class="fld"><label for="' + k + '-gstpct">GST %</label><input id="' + k + '-gstpct" class="inp" type="number" inputmode="decimal" step="0.01" min="0" value="18"></div>' +
      '<div class="fld"><label for="' + k + '-ourstate">Our state</label><select id="' + k + '-ourstate" class="inp">' + STATE_OPTS + '</select></div>' +
      '<div class="fld"><label for="' + k + '-airstate">Airline state</label><select id="' + k + '-airstate" class="inp">' + STATE_OPTS + '</select></div>' +
      '<div class="fld"><label for="' + k + '-gsttype">GST type</label><select id="' + k + '-gsttype" class="inp"><option value="auto">Auto (by state)</option><option value="igst">IGST</option><option value="cgst">CGST + SGST</option></select></div>' +
    '</div></section>' +

    '<section class="card c2">' + head('PERIOD', 'Date range and base amount', ICON_CAL, '02') +
    '<div class="body">' +
      '<div class="fld"><label for="' + k + '-from">Date from</label><input id="' + k + '-from" class="inp" type="date"></div>' +
      '<div class="fld"><label for="' + k + '-to">Date to</label><input id="' + k + '-to" class="inp" type="date"></div>' +
      '<div class="fld"><label for="' + k + '-base"><span data-fill="base"></span></label><input id="' + k + '-base" class="inp" type="number" inputmode="decimal" step="0.01" min="0" placeholder="0.00"></div>' +
      '<div class="fld"><label for="' + k + '-ref">Reference (optional)</label><input id="' + k + '-ref" class="inp" type="text"></div>' +
    '</div></section>' +

    '<div class="center" aria-live="polite"><div class="ring r1"></div><div class="ring r2"></div><div class="core">' +
      '<small>NET RECEIVABLE</small><strong id="' + k + '-o-comm">0.00</strong>' +
      '<span class="sub" id="' + k + '-o-sub-c">0.00</span><span class="sub" id="' + k + '-o-sub-g">GST 0.00</span><span class="sub" id="' + k + '-o-sub-t">TDS 0.00 (2.00%)</span>' +
    '</div></div>' +

    '<section class="card c4">' + head('RESULT', 'Breakdown', ICON_RES, '03') +
    '<div class="result"><span class="pill" data-fill="name"></span>' +
      '<ul class="checks"><li id="' + k + '-o-range">no limit set</li></ul>' +
      '<div class="rows">' +
        '<div class="row"><span>Base amount</span><span id="' + k + '-o-base">0.00</span></div>' +
        '<div class="row"><span id="' + k + '-o-calcl">Percentage</span><span id="' + k + '-o-calc">0.00%</span></div>' +
        '<div class="row strong"><span><span data-fill="name"></span> amount</span><span id="' + k + '-o-amt">0.00</span></div>' +
        '<div class="row" id="' + k + '-o-igstrow"><span>IGST (<span id="' + k + '-o-igstp" style="font-family:inherit">18.00%</span>)</span><span id="' + k + '-o-igst">0.00</span></div>' +
        '<div class="row" id="' + k + '-o-cgstrow" hidden><span>CGST (<span id="' + k + '-o-cgstp" style="font-family:inherit">9.00%</span>)</span><span id="' + k + '-o-cgst">0.00</span></div>' +
        '<div class="row" id="' + k + '-o-sgstrow" hidden><span>SGST (<span id="' + k + '-o-sgstp" style="font-family:inherit">9.00%</span>)</span><span id="' + k + '-o-sgst">0.00</span></div>' +
        '<div class="row strong"><span>Invoice amount (with GST)</span><span id="' + k + '-o-inv">0.00</span></div>' +
        '<div class="row"><span>TDS (<span id="' + k + '-o-tdsp" style="font-family:inherit">2.00%</span>) on amount</span><span id="' + k + '-o-tds">0.00</span></div>' +
        '<div class="row strong"><span>Net receivable</span><span id="' + k + '-o-net">0.00</span></div>' +
      '</div>' +
      '<div class="rec">' +
        '<div class="fld"><label for="' + k + '-recdate">Received on</label><input id="' + k + '-recdate" class="inp" type="date"></div>' +
        '<div class="fld"><label for="' + k + '-recin">Received in (bank / ID)</label><input id="' + k + '-recin" class="inp" type="text" list="recopts" placeholder="Bank or ID"></div>' +
      '</div>' +
      '<div class="btns"><button type="button" id="' + k + '-add" class="btn primary">Add to statement</button><button type="button" id="' + k + '-reset" class="btn ghost">Clear amounts</button></div>' +
    '</div></section></div>' +

    '<section class="card clip" style="margin-top:24px"><div class="stmt-head">' +
      head('STATEMENT - SAVED THIS SESSION', '<span data-fill="name"></span> statement', ICON_LIST, null, true) +
      '<div class="btns"><span id="' + k + '-sum" class="sumtxt"></span><span id="' + k + '-status" class="status" role="status"></span>' +
      '<button type="button" id="' + k + '-copy" class="btn ghost">Copy for Excel</button><button type="button" id="' + k + '-clear" class="btn ghost">Clear view</button></div></div>' +
      '<div class="scroll"><table><thead><tr>' +
        '<th>#</th><th>Ref</th><th>Airline</th><th>Airline ID\'s</th><th>Date range</th><th class="num">Base amount</th><th class="num">Calculation</th><th class="num">Amount</th><th class="num">GST</th><th class="num">Invoice amount</th><th class="num">TDS</th><th class="num">Net receivable</th><th>Received on</th><th>Received in</th><th>Status</th><th><span class="sr">Remove</span></th>' +
      '</tr></thead><tbody id="' + k + '-tbody"></tbody>' +
      '<tfoot><tr><td colspan="5">Totals</td><td class="num" id="' + k + '-t-base">0.00</td><td></td><td class="num" id="' + k + '-t-amt">0.00</td><td class="num" id="' + k + '-t-gst">0.00</td><td class="num" id="' + k + '-t-inv">0.00</td><td class="num" id="' + k + '-t-tds">0.00</td><td class="num" id="' + k + '-t-net">0.00</td><td colspan="4"></td></tr></tfoot>' +
      '</table></div><div id="' + k + '-empty" class="empty">No entries saved in this session. Open the BC Statement list for all records.</div></section>';
  }

  var DEP = {k:'dep', name:'Deposit Incentive', base:'Total deposits in the date range', mode:'percent'};
  var STATES = ['Andaman and Nicobar Islands','Andhra Pradesh','Arunachal Pradesh','Assam','Bihar','Chandigarh','Chhattisgarh','Dadra and Nagar Haveli and Daman and Diu','Delhi','Goa','Gujarat','Haryana','Himachal Pradesh','Jammu and Kashmir','Jharkhand','Karnataka','Kerala','Ladakh','Lakshadweep','Madhya Pradesh','Maharashtra','Manipur','Meghalaya','Mizoram','Nagaland','Odisha','Puducherry','Punjab','Rajasthan','Sikkim','Tamil Nadu','Telangana','Tripura','Uttar Pradesh','Uttarakhand','West Bengal'];
  var STATE_OPTS = '<option value="">Select state</option>' + STATES.map(function(x){ return '<option value="' + x + '">' + x + '</option>'; }).join('');
  function bindOurState(sel){
    var saved = loadJSON('airiq_ourstate');
    if(typeof saved === 'string') sel.value = saved;
    sel.addEventListener('change', function(){
      saveJSON('airiq_ourstate', sel.value);
      document.querySelectorAll('select[id$="-ourstate"]').forEach(function(o){
        if(o !== sel && o.value !== sel.value){ o.value = sel.value; o.dispatchEvent(new Event('change')); }
      });
    });
  }
  function gstDecide(sel, our, air){
    var type = sel === 'auto' ? ((our && air && our === air) ? 'cgst' : 'igst') : sel;
    var note = '';
    if(sel === 'auto'){
      if(our && air) note = our === air ? 'Same state (' + our + '): CGST + SGST' : 'Different states (' + our + ' to ' + air + '): IGST';
      else note = 'Select both states to decide the GST type (IGST assumed)';
    }
    return { type: type, note: note };
  }
  function addDescs(panel, map){
    Object.keys(map).forEach(function(c){
      var el = panel.querySelector('.hub .' + c + ' .ctitle');
      if(el){ var d = document.createElement('p'); d.className = 'cdesc'; d.textContent = map[c]; el.appendChild(d); }
    });
  }
  function setupType(t, top){
    var k = t.k, P = k + '-';
    var panel = document.createElement('div');
    panel.className = 'wrap'; panel.id = (top ? 'inner-' : 'panel-') + k;
    if(!top){ panel.setAttribute('role', 'tabpanel'); panel.setAttribute('aria-labelledby', 'tab-' + k); }
    panel.hidden = !top ? true : false;
    panel.innerHTML = tpl(k);
    panel.querySelectorAll('[data-fill]').forEach(function(el){
      var f = el.getAttribute('data-fill');
      el.textContent = (f === 'base' ? (t.base || 'Base amount in the date range') : t.name);
    });
    addDescs(panel, { c1:'Choose the airline, percentage and TDS.', c2:'Date range and the total for that range.', c4:'Net amount after TDS, with receipt details.' });
    if(top){
      $('panel-dep').appendChild(panel);
      var pt = $(P + 'del'); if(pt) pt.parentNode.remove();
    } else {
      $('panel-ac').insertBefore(panel, $('panel-new'));
      var tab = document.createElement('button');
      tab.type = 'button'; tab.id = 'tab-' + k; tab.className = 'tab';
      tab.setAttribute('role', 'tab'); tab.setAttribute('aria-selected', 'false'); tab.setAttribute('aria-controls', 'panel-' + k);
      tab.tabIndex = -1; tab.textContent = t.name;
      $('subbar').insertBefore(tab, $('tab-new'));
      orders.sub.push(k);
      register('sub', k, tab, panel);
    }

    bindOurState($(P + 'ourstate'));
    var savedAir2 = loadJSON('airiq_airstate_' + k);
    if(typeof savedAir2 === 'string') $(P + 'airstate').value = savedAir2;
    $(P + 'airstate').addEventListener('change', function(){ saveJSON('airiq_airstate_' + k, $(P + 'airstate').value); });
    $(P + 'mode').value = t.mode === 'fixed' ? 'fixed' : 'percent';
    var lastT = null;
    var ms = makeMs(P, function(){ calcT(); });
    var st = makeStatement({
      label: t.name, kind: 'dep',
      store:'airiq_rows_' + k,
      tbody:P + 'tbody', sum:P + 'sum', empty:P + 'empty', clear:P + 'clear', copy:P + 'copy', status:P + 'status',
      cols:[
        {f:function(r,i){ return String(i + 1); }},
        {f:function(r){ return r.ref || '-'; }},
        {f:function(r){ return r.airline || '-'; }},
        {f:function(r){ return r.ids || '-'; }},
        {f:function(r){ return r.period; }},
        {f:function(r){ return fmt.format(r.base); }, cls:'num'},
        {f:function(r){ return r.calcText; }, cls:'num'},
        {f:function(r){ return fmt.format(r.amt); }, cls:'num'},
        {f:function(r){ return fmt.format(r.gst || 0) + (r.gstPct ? ' (' + fmt.format(r.gstPct) + '% ' + (r.gstType === 'cgst' ? 'CGST+SGST' : 'IGST') + ')' : ''); }, cls:'num'},
        {f:function(r){ return fmt.format(typeof r.inv === 'number' ? r.inv : r.amt); }, cls:'num'},
        {f:function(r){ return fmt.format(r.tds) + ' (' + fmt.format(r.tdsPct) + '%)'; }, cls:'num'},
        {f:function(r){ return fmt.format(r.net); }, cls:'num strongcell'}
      ],
      totals:(function(){ var o = {}; o[P + 't-base'] = function(r){ return r.base; }; o[P + 't-amt'] = function(r){ return r.amt; }; o[P + 't-gst'] = function(r){ return r.gst || 0; }; o[P + 't-inv'] = function(r){ return typeof r.inv === 'number' ? r.inv : r.amt; }; o[P + 't-tds'] = function(r){ return r.tds; }; o[P + 't-net'] = function(r){ return r.net; }; return o; })(),
      copyHead:['#','Ref','Airline','Airline IDs','Date range','Base amount','Calculation','Amount','GST percent','GST type','GST','Invoice amount','TDS percent','TDS','Net receivable'],
      copyRow:function(r,i){ return [i + 1, r.ref, r.airline, r.ids, r.period, r.base.toFixed(2), r.calcText, r.amt.toFixed(2), (r.gstPct || 0).toFixed(2), r.gstType === 'cgst' ? 'CGST+SGST' : 'IGST', (r.gst || 0).toFixed(2), (typeof r.inv === 'number' ? r.inv : r.amt).toFixed(2), r.tdsPct.toFixed(2), r.tds.toFixed(2), r.net.toFixed(2)]; }
    });

    function calcT(){
      var mode = $(P + 'mode').value;
      $(P + 'pct-w').hidden = mode !== 'percent';
      $(P + 'fixed-w').hidden = mode !== 'fixed';
      var base = num(P + 'base'), pct = num(P + 'pct'), fixed = num(P + 'fixed');
      var tdsPct = $(P + 'tds').value === '' ? 0 : num(P + 'tds');
      var amt = mode === 'percent' ? r2(base * pct / 100) : r2(fixed);
      var gstPct = $(P + 'gstpct').value === '' ? 0 : num(P + 'gstpct');
      var gd = gstDecide($(P + 'gsttype').value, $(P + 'ourstate').value, $(P + 'airstate').value);
      var gstType = gd.type;
      var gst = r2(amt * gstPct / 100);
      var cgst = 0, sgst = 0, igst = 0;
      if(gstType === 'cgst'){ cgst = r2(gst / 2); sgst = r2(gst - cgst); } else { igst = gst; }
      var invTotal = r2(amt + gst);
      var tds = r2(amt * tdsPct / 100);
      var net = r2(invTotal - tds);
      var period = rangeText($(P + 'from').value, $(P + 'to').value);
      var calcText = mode === 'percent' ? fmt.format(pct) + '%' : 'Fixed';

      $(P + 'o-range').textContent = period;
      var gn = $(P + 'o-gstnote');
      if(!gn){ gn = document.createElement('li'); gn.id = P + 'o-gstnote'; $(P + 'o-range').parentNode.appendChild(gn); }
      gn.textContent = gd.note; gn.hidden = !gd.note;
      $(P + 'o-base').textContent = fmt.format(base);
      $(P + 'o-calcl').textContent = mode === 'percent' ? 'Percentage' : 'Calculation';
      $(P + 'o-calc').textContent = mode === 'percent' ? fmt.format(pct) + '%' : 'Fixed amount';
      $(P + 'o-amt').textContent = fmt.format(amt);
      var halfPct = r2(gstPct / 2);
      $(P + 'o-igstrow').hidden = gstType === 'cgst';
      $(P + 'o-cgstrow').hidden = gstType !== 'cgst'; $(P + 'o-sgstrow').hidden = gstType !== 'cgst';
      $(P + 'o-igstp').textContent = fmt.format(gstPct) + '%'; $(P + 'o-igst').textContent = fmt.format(igst);
      $(P + 'o-cgstp').textContent = fmt.format(halfPct) + '%'; $(P + 'o-cgst').textContent = fmt.format(cgst);
      $(P + 'o-sgstp').textContent = fmt.format(r2(gstPct - halfPct)) + '%'; $(P + 'o-sgst').textContent = fmt.format(sgst);
      $(P + 'o-inv').textContent = fmt.format(invTotal);
      $(P + 'o-tdsp').textContent = fmt.format(tdsPct) + '%';
      $(P + 'o-tds').textContent = '-' + fmt.format(tds);
      $(P + 'o-net').textContent = fmt.format(net);
      $(P + 'o-comm').textContent = fmt.format(net); fitNum($(P + 'o-comm'));
      $(P + 'o-sub-c').textContent = t.name + ' ' + fmt.format(amt);
      $(P + 'o-sub-g').textContent = 'GST ' + fmt.format(gst) + ' (' + fmt.format(gstPct) + '%)';
      $(P + 'o-sub-t').textContent = 'TDS ' + fmt.format(tds) + ' (' + fmt.format(tdsPct) + '%)';
      lastT = {
        ref: $(P + 'ref').value.trim(), airline: $(P + 'airline').value.trim(), ids: ms.ids().join(', '),
        period: period, base: base, calcText: calcText, amt: amt, gstPct: gstPct, gstType: gstType, gst: gst, inv: invTotal, tdsPct: tdsPct, tds: tds, net: net
      };
    }
    ['airline','mode','pct','fixed','tds','gstpct','gsttype','ourstate','airstate','from','to','base','ref'].forEach(function(f){
      $(P + f).addEventListener('input', calcT);
      $(P + f).addEventListener('change', calcT);
    });
    $(P + 'add').addEventListener('click', function(){
      calcT();
      if ($(P + 'from').value && $(P + 'to').value && $(P + 'from').value > $(P + 'to').value) { $(P + 'status').textContent = 'Date From must not be after Date To.'; return; }
      var row = Object.assign({}, lastT, { recDate: $(P + 'recdate').value, recIn: $(P + 'recin').value.trim() });
      if ($(P + 'add').disabled) return;
      if (!row.airline) { $(P + 'status').textContent = 'Enter Airline before saving.'; return; }
      if (!window.Microsoft || !Microsoft.Dynamics || !Microsoft.Dynamics.NAV) { $(P + 'status').textContent = 'BC connection unavailable.'; return; }
      $(P + 'add').disabled = true;
      $(P + 'status').textContent = 'Saving statement in Business Central...';
      var active = true;
      function failed(){
        active = false;
        $(P + 'add').disabled = false;
        $(P + 'status').textContent = 'Save not confirmed. Check the BC Statement list before retrying.';
      }
      window.StatementSaved = function(serialNo){
        if (!active) return;
        active = false;
        row.serialNo = serialNo;
        rememberBank(row.recIn);
        if ($(P + 'recdate').value === row.recDate) $(P + 'recdate').value = '';
        if ($(P + 'recin').value.trim() === row.recIn) $(P + 'recin').value = '';
        st.add(row);
        $(P + 'add').disabled = false;
        $(P + 'status').textContent = 'Saved in BC: ' + serialNo + '. Edit receipts in the BC Statement list.';
      };
      try { Microsoft.Dynamics.NAV.InvokeExtensibilityMethod('StatementSaveRequested', [JSON.stringify(row)], false, function(){}, failed); }
      catch(e){ failed(); }
    });
    $(P + 'reset').addEventListener('click', function(){
      ['ref','base','fixed','recdate','recin'].forEach(function(f){ $(P + f).value = ''; });
      calcT();
    });

    var armed = false, timer = null, del = $(P + 'del');
    if(del) del.addEventListener('click', function(){
      if(!armed){
        armed = true; del.textContent = 'Click again to delete this tab and its statement';
        timer = setTimeout(function(){ armed = false; del.textContent = 'Delete this tab'; }, 4000);
        return;
      }
      clearTimeout(timer);
      ms.destroy(); stmtDel(st);
      dropKey('airiq_rows_' + k);
      types = types.filter(function(x){ return x.k !== k; });
      saveJSON('airiq_types', types);
      var i = orders.sub.indexOf(k); if(i > -1) orders.sub.splice(i, 1);
      tab.remove(); panel.remove(); delete regs.sub[k];
      show('sub', orders.sub[0]);
    });

    ms.render(); calcT(); st.render();
  }


  setupType(DEP,true);
  refreshMs();
  var pendingVendor = '';
  $('dep-fetch').addEventListener('click',function(){
    var no=$('dep-vendor').value.trim();
    if(!no){ $('dep-fetch-msg').textContent='Enter Vendor No.'; return; }
    if(!window.Microsoft || !Microsoft.Dynamics || !Microsoft.Dynamics.NAV){ $('dep-fetch-msg').textContent='BC connection unavailable.'; return; }
    pendingVendor=no; $('dep-fetch-msg').textContent='Fetching vendor details…';
    Microsoft.Dynamics.NAV.InvokeExtensibilityMethod('VendorRequested',[no]);
  });
  window.SetVendorData=function(raw){
    var d; try{d=JSON.parse(raw);}catch(e){$('dep-fetch-msg').textContent='Invalid vendor response.';return;}
    if(d.requestNo!==pendingVendor || $('dep-vendor').value.trim()!==pendingVendor) return;
    if(!d.ok){$('dep-fetch-msg').textContent=d.message;return;}
    $('dep-airline').value=d.airline || '';
    var state=$('dep-airstate');
    var match=Array.from(state.options).find(function(o){return o.value && o.value.toLowerCase()===(d.airlineState||'').trim().toLowerCase();});
    state.value=match?match.value:'';
    $('dep-airline').dispatchEvent(new Event('input'));
    state.dispatchEvent(new Event('change'));
    $('dep-fetch-msg').textContent=match?'Vendor details fetched. Enter deposit amount manually.':'Vendor fetched; select Airline State manually if needed.';
  };
};
