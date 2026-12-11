// Filter buttons for the Projects and Publications pages.
//
// A page asks for filters with an empty block such as
//   ::: {.filters items=".pub" keys="year"}
//   :::
// Pandoc turns items and keys into data-items and data-keys. Each item to
// filter carries one data attribute per key, e.g. ::: {.pub year="2024"}
// becomes data-year="2024". The buttons are built from the values found on
// the page, so adding a project or a paper never means editing this file.
// Optional labels="pi:Principal investigator,team:Team member" renames values;
// a label for a key itself (status:Status) is shown before its buttons.
// Without JavaScript nothing is hidden and no buttons appear.
// Hiding relies on el.hidden: Bootstrap's reboot ships a [hidden] rule with
// display:none !important, which is what overrides the display these items
// carry from the stylesheet.
(function () {
  // The few words the script writes itself follow the page's language.
  var es = (document.documentElement.lang || '').slice(0, 2) === 'es';
  document.querySelectorAll('.filters').forEach(function (bar) {
    var items = Array.from(document.querySelectorAll(bar.dataset.items));
    var keys = (bar.dataset.keys || '').split(/\s+/).filter(Boolean);
    var labels = {};
    (bar.dataset.labels || '').split(',').forEach(function (pair) {
      var kv = pair.split(':');
      if (kv.length === 2) labels[kv[0].trim()] = kv[1].trim();
    });
    var active = {};
    var buttons = {};   // key -> value -> button, so a filter can be set from the URL

    keys.forEach(function (key) {
      var values = [];
      items.forEach(function (el) {
        var v = el.dataset[key];
        if (v && values.indexOf(v) < 0) values.push(v);
      });
      if (values.every(function (v) { return /^\d+$/.test(v); })) {
        values.sort(function (a, b) { return b - a; });   // years: newest first
      }
      var group = document.createElement('div');
      group.className = 'filter-group';
      group.setAttribute('role', 'group');
      group.setAttribute('aria-label', (es ? 'Filtrar por ' : 'Filter by ') + (labels[key] || key));
      if (labels[key]) {                       // optional visible group name
        var name = document.createElement('span');
        name.className = 'filter-name';
        name.textContent = labels[key];
        group.appendChild(name);
      }
      buttons[key] = {};
      ['all'].concat(values).forEach(function (v) {
        var b = document.createElement('button');
        b.type = 'button';
        buttons[key][v] = b;
        b.textContent = v === 'all' ? (es ? 'Todos' : 'All') : (labels[v] || v);
        b.setAttribute('aria-pressed', v === 'all' ? 'true' : 'false');
        b.addEventListener('click', function () {
          press(key, v);
          apply();
          remember();
        });
        group.appendChild(b);
      });
      bar.appendChild(group);
    });

    // Filtering changes the page silently, so say what happened. role=status
    // is announced politely: the reader is told the count without losing their
    // place, and sighted readers see that a filter did something.
    var status = document.createElement('p');
    status.className = 'filter-status';
    status.setAttribute('role', 'status');
    status.setAttribute('aria-live', 'polite');
    bar.appendChild(status);

    function apply() {
      items.forEach(function (el) {
        el.hidden = !keys.every(function (k) {
          return !active[k] || active[k] === 'all' || el.dataset[k] === active[k];
        });
      });
      // Hide a section whose items are all hidden, so no empty heading is left.
      document.querySelectorAll('section.level2').forEach(function (sec) {
        var own = items.filter(function (el) { return sec.contains(el); });
        if (own.length) sec.hidden = own.every(function (el) { return el.hidden; });
      });
      var shown = items.filter(function (el) { return !el.hidden; }).length;
      status.textContent = shown === items.length
        ? ''
        : shown + (es ? ' de ' : ' of ') + items.length + (es ? ' visibles' : ' shown');
    }

    // Keep the filter in the address bar, so a filtered view can be linked to
    // or bookmarked. replaceState rather than pushState: filtering is not a
    // navigation, and the back button should leave the page, not step back
    // through every button the reader tried.
    function remember() {
      if (!window.history || !window.history.replaceState) return;
      var params = new URLSearchParams(window.location.search);
      keys.forEach(function (k) {
        if (active[k] && active[k] !== 'all') params.set(k, active[k]);
        else params.delete(k);
      });
      var q = params.toString();
      window.history.replaceState(null, '',
        window.location.pathname + (q ? '?' + q : '') + window.location.hash);
    }

    // A filter named in the address bar is applied on load. An unknown value
    // is ignored rather than hiding everything.
    function restore() {
      var params = new URLSearchParams(window.location.search);
      var any = false;
      keys.forEach(function (k) {
        var v = params.get(k);
        if (v && buttons[k] && buttons[k][v]) { press(k, v); any = true; }
      });
      if (any) apply();
    }

    function press(key, v) {
      active[key] = v;
      Object.keys(buttons[key]).forEach(function (other) {
        buttons[key][other].setAttribute('aria-pressed', String(other === v));
      });
    }

    restore();
  });
})();
