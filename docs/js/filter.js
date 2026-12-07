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
(function () {
  document.querySelectorAll('.filters').forEach(function (bar) {
    var items = Array.from(document.querySelectorAll(bar.dataset.items));
    var keys = (bar.dataset.keys || '').split(/\s+/).filter(Boolean);
    var labels = {};
    (bar.dataset.labels || '').split(',').forEach(function (pair) {
      var kv = pair.split(':');
      if (kv.length === 2) labels[kv[0].trim()] = kv[1].trim();
    });
    var active = {};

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
      group.setAttribute('aria-label', 'Filter by ' + (labels[key] || key));
      if (labels[key]) {                       // optional visible group name
        var name = document.createElement('span');
        name.className = 'filter-name';
        name.textContent = labels[key];
        group.appendChild(name);
      }
      ['all'].concat(values).forEach(function (v) {
        var b = document.createElement('button');
        b.type = 'button';
        b.textContent = v === 'all' ? 'All' : (labels[v] || v);
        b.setAttribute('aria-pressed', v === 'all' ? 'true' : 'false');
        b.addEventListener('click', function () {
          active[key] = v;
          group.querySelectorAll('button').forEach(function (x) {
            x.setAttribute('aria-pressed', x === b ? 'true' : 'false');
          });
          apply();
        });
        group.appendChild(b);
      });
      bar.appendChild(group);
    });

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
    }
  });
})();
