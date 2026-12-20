// Tiny front-end renderer for the drawn 2.5D screens (home, factory, lab).
// A screen is an HTML <template> with {{holes}}, <sc-for> loops and <sc-if> blocks,
// plus a Component class whose renderVals() returns the values. setState() redraws.
// Front-end only: no server, no database, no AI.
(function () {
  var SVGNS = 'http://www.w3.org/2000/svg';
  var HOLE = /\{\{([^}]+)\}\}/g;
  var EXACT = /^\{\{([^}]+)\}\}$/;

  function get(scope, path) {
    path = path.trim();
    if (path === 'true') return true;
    if (path === 'false') return false;
    return path.split('.').reduce(function (o, k) { return o == null ? undefined : o[k]; }, scope);
  }
  function interp(str, scope) {
    var m = str.match(EXACT);
    if (m) return get(scope, m[1]);
    return str.replace(HOLE, function (_, p) { var v = get(scope, p); return v == null ? '' : String(v); });
  }
  function proc(node, scope, out) {
    if (node.nodeType === 3) {
      var t = interp(node.nodeValue, scope);
      out.appendChild(document.createTextNode(t == null ? '' : String(t)));
      return;
    }
    if (node.nodeType !== 1) return;
    var tag = node.localName;
    if (tag === 'sc-for') {
      var list = interp(node.getAttribute('list') || '', scope) || [];
      var as = node.getAttribute('as') || 'item';
      list.forEach(function (it) {
        var sc = Object.create(scope); sc[as] = it;
        node.childNodes.forEach(function (c) { proc(c, sc, out); });
      });
      return;
    }
    if (tag === 'sc-if') {
      if (interp(node.getAttribute('value') || '', scope)) node.childNodes.forEach(function (c) { proc(c, scope, out); });
      return;
    }
    var el = node.namespaceURI === SVGNS ? document.createElementNS(SVGNS, tag) : document.createElement(tag);
    for (var i = 0; i < node.attributes.length; i++) {
      var a = node.attributes[i];
      if (a.name.indexOf('hint-') === 0) continue;
      var v = interp(a.value, scope);
      if (/^on[a-z]+$/i.test(a.name)) {
        if (typeof v === 'function') el.addEventListener(a.name.slice(2).toLowerCase(), v);
        continue;
      }
      if (v === false || v == null) continue;
      el.setAttribute(a.name, v === true ? '' : String(v));
    }
    node.childNodes.forEach(function (c) { proc(c, scope, el); });
    out.appendChild(el);
  }

  var comp = null;
  function render() {
    var tpl = document.getElementById('screen');
    var stage = document.getElementById('stage');
    var vals = comp.renderVals();
    var frag = document.createDocumentFragment();
    tpl.content.childNodes.forEach(function (c) { proc(c, vals, frag); });
    stage.replaceChildren(frag);
  }

  window.DCLogic = function DCLogic(props) { this.props = props || {}; this.state = {}; };
  window.DCLogic.prototype.setState = function (p) {
    Object.assign(this.state, typeof p === 'function' ? p(this.state) : p);
    render();
  };
  window.Screen = { mount: function (Cls) { comp = new Cls({}); render(); } };
})();
