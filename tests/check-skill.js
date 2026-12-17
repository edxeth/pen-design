// Node-assisted checks used by check-skill.sh. Node standard library only.
//   1. Every ```js fence that is real execute code parses as JavaScript.
//   2. Real snippets are also executed against stubs of the execute API, one
//      fresh context per snippet. That catches (a) property names that are not in
//      the pen schema (typos such as a mangled `context`, `alignSelf`, `role`),
//      and (b) ids used without being bound in the same snippet: bindings do not
//      survive between execute calls, so continuing snippets must rebind them.
//      Unbound ids are enforced for examples and SKILL.md; reference recipes may
//      use symbolic ids. It also catches (c) the API of before desktop 2.0.0:
//      a node other than a page inserted into `document`, and FindEmptySpace
//      without a page or node id as its first argument, and (d) justifyContent
//      or alignItems values outside the schema's enums.
//   3. evals/evals.json is valid, has unique ids, and obsolete tool names appear
//      only in the one eval that deliberately feeds a legacy snippet to the agent.
'use strict';
const fs = require('fs');
const path = require('path');
const vm = require('vm');

const root = process.argv[2];
let problems = 0;
const report = (msg) => { problems++; console.log('FAIL ' + msg); };

function walk(dir, out) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    if (e.name === '.git' || e.name === 'tests') continue;
    if (dir === root && e.name === '.pi') continue; // local skills, gitignored as /.pi/
    const p = path.join(dir, e.name);
    if (e.isDirectory()) walk(p, out); else if (e.name.endsWith('.md')) out.push(p);
  }
  return out;
}

// Tool-call lines and placeholder snippets are not execute code.
const COMMON = ['type', 'name', 'x', 'y', 'width', 'height', 'context', 'theme', 'enabled', 'opacity', 'flipX', 'flipY', 'layoutPosition', 'metadata', 'rotation', 'children'];
const GRAPHICS = ['fill', 'stroke', 'strokeWidth', 'strokeLinecap', 'strokeLinejoin', 'strokeAlignment', 'strokeDash', 'effect'];
const TEXTSTYLE = ['fontFamily', 'fontSize', 'fontWeight', 'letterSpacing', 'fontStyle', 'underline', 'lineHeight', 'textAlign', 'textAlignVertical', 'strikethrough', 'href'];
// The published schema 2.26 no longer lists layoutIncludeStroke in Layout (the 2.0.0 app accepts it without effect).
const LAYOUT = ['layout', 'gap', 'padding', 'justifyContent', 'alignItems'];
// Schema 2.25: `reusable` comes from the Reusable interface, which every type
// here extends except note; a variants node declares its axes in `reusable`.
const REUSABLE = ['reusable'];
const ALLOWED = {
  frame: [...COMMON, ...REUSABLE, ...GRAPHICS, ...LAYOUT, 'cornerRadius', 'clip', 'placeholder', 'slot'],
  variants: [...COMMON, ...REUSABLE, ...GRAPHICS, ...LAYOUT, 'cornerRadius', 'clip', 'placeholder'],
  rectangle: [...COMMON, ...REUSABLE, ...GRAPHICS, 'cornerRadius'],
  ellipse: [...COMMON, ...REUSABLE, ...GRAPHICS, 'innerRadius', 'startAngle', 'sweepAngle'],
  polygon: [...COMMON, ...REUSABLE, ...GRAPHICS, 'polygonCount', 'cornerRadius'],
  path: [...COMMON, ...REUSABLE, ...GRAPHICS, 'fillRule', 'geometry', 'viewBox'],
  text: [...COMMON, ...REUSABLE, ...GRAPHICS, ...TEXTSTYLE, 'content', 'textGrowth'],
  icon: [...COMMON, ...REUSABLE, 'effect', 'fill', 'library', 'icon', 'weight'],
  group: [...COMMON, ...REUSABLE, 'effect'],
  note: [...COMMON, 'content', 'color'],
  // Schema 2.26: a page is a separate canvas with only a name and children.
  page: ['type', 'name', 'children'],
};
const UNION = new Set(Object.values(ALLOWED).flat().concat(['placeholder', 'model', 'url', 'deviceId', 'zoom', 'scriptUri', 'inputs', 'ref', 'descendants', 'variant']));

const isNodeObject = (node) => Boolean(node) && typeof node === 'object' && !Array.isArray(node);

// Which property set governs this node: per-type when the call site is a
// direct Insert/Replace into a known type, the union otherwise.
function allowedSetFor(strictType, type) {
  return strictType && ALLOWED[type] ? new Set(ALLOWED[type]) : UNION;
}

// Schema 2.26 Layout enums (these properties take no variables).
const ENUMS = {
  justifyContent: ['start', 'center', 'end', 'space_between', 'space_around'],
  alignItems: ['start', 'center', 'end'],
};

// Schema 2.28 (desktop 2.0.3 rejects it): the size of a node is a number or a sizing
// behaviour, never a variable. Children written inline are nodes too. Overrides on a
// ref and its descendants are left alone: the schema allows any key there and the
// app's answer for them was not observed.
function checkSizes(rel, line, fn, node) {
  if (!isNodeObject(node) || node.type === 'ref') return;
  for (const k of ['width', 'height']) {
    if (typeof node[k] === 'string' && node[k].startsWith('$')) report(`${rel}:${line} ${fn} binds ${k} to the variable "${node[k]}", which schema 2.28 does not allow; use a number or a sizing behaviour`);
  }
  if (Array.isArray(node.children)) for (const child of node.children) checkSizes(rel, line, fn, child);
}

function checkNode(rel, line, fn, node, strictType) {
  if (!isNodeObject(node)) return;
  const type = node.type;
  if (type === 'ref') return; // refs accept arbitrary overrides by schema
  for (const [k, values] of Object.entries(ENUMS)) {
    if (node[k] !== undefined && !values.includes(node[k])) report(`${rel}:${line} ${fn} sets ${k} "${node[k]}" which the pen schema does not allow (${values.join(', ')})`);
  }
  checkSizes(rel, line, fn, node);
  const allowed = allowedSetFor(strictType, type);
  for (const k of Object.keys(node)) {
    if (!allowed.has(k)) report(`${rel}:${line} ${fn} uses property "${k}" which the pen schema does not define${type ? ' for type ' + type : ''}`);
  }
}

// A vm-thrown error names an unbound identifier when it is a ReferenceError
// ("x is not defined") or carries a ReferenceError under another wrapper.
function isUnboundNameError(e) { return /is not defined/.test(String(e && e.message)) || (e && e.constructor && e.constructor.name === 'ReferenceError') || (e instanceof Error && e.name === 'ReferenceError'); }

const PAGE_ID = 'PAGE_ID';

function runSnippet(rel, line, code, enforceBindings) {
  const nodes = [];
  const api = {
    Insert: (parent, node) => {
      // Schema 2.26: `document` holds only pages; every other node sits on a page.
      if (parent === 'document' && isNodeObject(node) && node.type !== 'page') report(`${rel}:${line} Insert inserts a ${node.type || 'node'} into document, which holds only pages (schema 2.26); insert it into a page`);
      nodes.push(['Insert', node, true]);
      return isNodeObject(node) && node.type === 'page' ? PAGE_ID : 'ID';
    },
    Replace: (path, node) => { nodes.push(['Replace', node, true]); return 'ID'; },
    // A page made in this snippet is a known page: its copies and updates take page properties only.
    Copy: (path, parent, node) => {
      const page = path === PAGE_ID;
      nodes.push(['Copy', page && isNodeObject(node) ? { type: 'page', ...node } : node, page]);
      return page ? PAGE_ID : 'ID';
    },
    Update: (path, node) => {
      const page = path === PAGE_ID;
      nodes.push(['Update', page && isNodeObject(node) ? { type: 'page', ...node } : node, page]);
    },
    Move() {}, Delete() {}, Generate() {}, SetVariables() {}, Print() {}, TakeScreenshot() {}, Export() {},
    Get: () => [], GetVariables: () => ({ variables: {}, themes: {} }),
    Pages: () => [{ id: 'page', name: 'Page 1', isActive: true }],
    // execute.md of CLI 0.3.23: the selection, and the text files next to the document.
    Selection: () => [], ReadAsset: () => '', WriteAsset() {}, EditAsset() {},
    // Desktop 2.0.0: FindEmptySpace(nodeId, input) returns the page to insert into as parentId.
    FindEmptySpace: (nodeId) => {
      if (typeof nodeId !== 'string') report(`${rel}:${line} calls FindEmptySpace without a page or node id as its first argument (the form of before desktop 2.0.0)`);
      return { x: 0, y: 0, parentId: 'ID' };
    },
    document: 'document',
  };
  const sandbox = vm.createContext(Object.assign(Object.create(null), api));
  try { vm.runInContext('(function(){\n' + code + '\n})()', sandbox, { timeout: 1000 }); }
  catch (e) {
    if (isUnboundNameError(e) && enforceBindings) report(`${rel}:${line} snippet uses an unbound name (${e.message}). Bindings do not survive between execute calls; rebind ids at the top of the snippet.`);
  } // other runtime errors come from the thin stubs, not from the document
  for (const [fn, node, strict] of nodes) checkNode(rel, line, fn, node, strict);
}

const NOT_CODE = /^(get_app_state|read_skill|get_style|execute)\(|<[A-Za-z][A-Za-z0-9 -]*>|\.\.\.\s*$/m;

// Bindings do not survive between execute calls: a snippet that rebinds a name
// must have printed the coordinates it overwrites, in the snippet that produced
// them, before any later call rebinds them.
function checkCoordinateBindings(rel, line, code, unreportedPositions) {
  for (const binding of code.matchAll(/^\s*(\w+)\s*=\s*\{\s*x\s*:/gm)) {
    if (unreportedPositions.has(binding[1])) report(`${rel}:${line} rebinds ${binding[1]} without Print(${binding[1]}) in its coordinate-producing snippet at line ${unreportedPositions.get(binding[1])}`);
  }
  for (const producer of code.matchAll(/^\s*(?:(?:const|let|var)\s+)?(\w+)\s*=\s*FindEmptySpace\(/gm)) {
    const name = producer[1];
    if (new RegExp('\\bPrint\\s*\\(\\s*' + name + '\\s*\\)').test(code)) unreportedPositions.delete(name);
    else unreportedPositions.set(name, line);
  }
}

function checkFile(rel, text) {
  const unreportedPositions = new Map();
  const re = /^```js\n([\s\S]*?)^```/gm;
  let m;
  while ((m = re.exec(text))) {
    const code = m[1];
    if (NOT_CODE.test(code)) continue;
    const line = text.slice(0, m.index).split('\n').length + 1;
    checkCoordinateBindings(rel, line, code, unreportedPositions);
    try {
      new vm.Script('(function(){\n' + code + '\n})', { filename: rel });
    } catch (e) {
      report(`${rel}:${line} js snippet does not parse: ${e.message}`);
      continue;
    }
    runSnippet(rel, line, code, rel.startsWith('assets/examples/') || rel === 'SKILL.md');
  }
}

// open_document is not listed: desktop 2.0.4 offers it as a default tool.
const LEGACY_EVAL = /batch_design|batch_get|get_editor_state|get_screenshot|get_guidelines|snapshot_layout|export_nodes|export_html|find_empty_space_on_canvas|search_all_unique_properties|replace_all_matching_properties|get_variables|set_variables|icon_font|solid_color/;

function checkEvalShape(list) {
  const ids = new Set(list.map((e) => e.id));
  if (ids.size !== list.length) report('evals/evals.json has duplicate ids');
  if (list.length < 20) report(`evals/evals.json has ${list.length} evals; at least 20 are expected`);
  for (const e of list) {
    for (const k of ['id', 'name', 'prompt', 'expected_output', 'files']) if (!(k in e)) report(`eval ${e.id} lacks ${k}`);
  }
}

// Obsolete tool names may appear only in the one eval that deliberately feeds
// a legacy snippet to the agent.
function checkLegacyToolNames(list) {
  for (const e of list) {
    if (e.name === 'legacy-prompt-translation') continue;
    if (LEGACY_EVAL.test(e.prompt) || LEGACY_EVAL.test(e.expected_output)) report(`eval ${e.id} (${e.name}) names an obsolete tool or property`);
  }
}

function checkEvals(evals) {
  const list = evals.evals || [];
  checkEvalShape(list);
  checkLegacyToolNames(list);
}

for (const file of walk(root, [])) {
  const rel = path.relative(root, file);
  if (rel === 'references/legacy-tool-migration.md' || rel === 'CHANGELOG.md') continue;
  checkFile(rel, fs.readFileSync(file, 'utf8'));
}

let evals;
try { evals = JSON.parse(fs.readFileSync(path.join(root, 'evals', 'evals.json'), 'utf8')); } catch (e) { report('evals/evals.json is not valid JSON: ' + e.message); }
if (evals) checkEvals(evals);

process.exit(problems ? 1 : 0);
