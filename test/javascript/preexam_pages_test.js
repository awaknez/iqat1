// Dependency-free DOM mock tests for P-5-06-R01.
// This exercises the real pack's event logic, not browser layout or Rails rendering.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const rootDir = path.resolve(__dirname, "../..");
const script = fs.readFileSync(path.join(rootDir, "app/javascript/packs/preexam.js"), "utf8");
const data = JSON.parse(fs.readFileSync(path.join(rootDir, "db/materials/preexam/PP03.json"), "utf8").replace(/^\uFEFF/, ""));

class Element {
  constructor() {
    this.hidden = false;
    this.disabled = false;
    this.open = false;
    this.textContent = "";
    this.attrs = {};
    this.childrenByQuery = {};
    this.listeners = {};
  }
  querySelectorAll(query) { return this.childrenByQuery[query] || []; }
  querySelector(query) { return this.querySelectorAll(query)[0] || null; }
  setAttribute(key, value) { this.attrs[key] = value; }
  removeAttribute(key) { delete this.attrs[key]; }
  addEventListener(event, fn) { (this.listeners[event] ||= []).push(fn); }
  focus() { this.focused = true; }
  scrollIntoView() { this.scrolled = true; }
  fire(event) {
    const e = { defaultPrevented: false, preventDefault() { this.defaultPrevented = true; } };
    (this.listeners[event] || []).forEach(fn => fn(e));
    return e;
  }
}

function setup({ practice = true, restore = false } = {}) {
  const document = new Element();
  const window = new Element();
  const form = new Element();
  const root = new Element();
  const submit = new Element();
  const progress = new Element();
  const next = new Element();
  const previous = new Element();
  const intro = new Element();
  intro.open = true;
  const navigation = new Element();
  navigation.hidden = true;
  const position = new Element();
  const localProgress = new Element();
  const pages = [];
  const jumps = [];
  const rows = [];
  const sizes = practice ? [3, 4, 5, 3] : [3];
  let counter = 0;

  sizes.forEach((size, idx) => {
    const page = new Element();
    const jump = new Element();
    const blanks = [];
    page.childrenByQuery["[data-preexam-page-heading]"] = [new Element()];
    for (let i = 0; i < size; i++) {
      const spec = data.response_spec.blanks[counter++];
      const row = new Element();
      const values = data.choices.filter(c => c.answer_group_key === spec.answer_group_key).map(c => c.option_key);
      row.name = `responses[${spec.id}]`;
      row.values = values;
      row.selected = restore && idx === 0 ? values[0] : null;
      row.querySelector = (q) => q === 'input[type="radio"]:checked' && row.selected !== null
        ? { value: row.selected, name: row.name }
        : null;
      blanks.push(row);
      rows.push(row);
    }
    page.childrenByQuery["[data-preexam-blank]"] = blanks;
    pages.push(page);
    jumps.push(jump);
  });
  previous.hidden = next.hidden = true;
  root.childrenByQuery = {
    "[data-preexam-page]": pages,
    "[data-preexam-navigation]": [navigation],
    "[data-preexam-page-jump]": jumps,
    "[data-preexam-page-position]": [position],
    "[data-preexam-current-progress]": [localProgress],
    "[data-preexam-intro]": [intro],
    "[data-preexam-previous]": [previous],
    "[data-preexam-next]": [next],
    "#preexam-submit": [submit],
    "#preexam-progress": [progress],
    "[data-preexam-restore]": restore ? [new Element()] : []
  };
  form.childrenByQuery = {
    "[data-preexam-pages]": practice ? [root] : [],
    "[data-preexam-blank]": rows
  };
  document.getElementById = id => ({
    "preexam-answer-form": form, "preexam-submit": submit, "preexam-progress": progress
  })[id] || null;

  vm.runInNewContext(script, { document, window, require: () => {} });
  document.fire("DOMContentLoaded");
  const answer = index => {
    pages[index].querySelectorAll("[data-preexam-blank]").forEach(row => row.selected = row.values[0]);
    form.fire("change");
  };
  const visible = () => pages.flatMap((p, i) => p.hidden ? [] : [i]);
  return { form, root, window, submit, progress, navigation, position,
    localProgress, intro, next, previous, pages, jumps, rows, answer, visible };
}

{
  const s = setup();
  assert.deepEqual(s.visible(), [0]);
  assert.equal(s.position.textContent, "問1 / 全4問");
  assert.equal(s.navigation.hidden, false);
  assert.equal(s.previous.disabled, true);
  assert.equal(s.next.disabled, false);
  assert.equal(s.submit.hidden, true);
  assert.equal(s.submit.disabled, true);
  assert.equal(s.jumps.every(button => !button.disabled), true);
  assert.equal(s.intro.open, true);
  // 未回答の問1を飛ばして問3へ直接移動する。
  s.jumps[2].fire("click");
  assert.deepEqual(s.visible(), [2]);
  assert.equal(s.intro.open, false);
  assert.equal(s.localProgress.textContent, "この小問の回答済み：0 / 5");
  // 「次の問題へ」も未回答で進める。
  s.next.fire("click");
  assert.deepEqual(s.visible(), [3]);
  assert.equal(s.next.hidden, true);
  assert.equal(s.next.disabled, true);
  assert.equal(s.submit.hidden, false);
  assert.equal(s.submit.disabled, true);
  // 範囲外への移動は無視する。
  s.next.fire("click");
  assert.deepEqual(s.visible(), [3]);
  // 問4から先に回答できる。
  s.answer(3);
  assert.equal(s.jumps[3].attrs["data-complete"], "true");
  assert.equal(s.submit.disabled, true);
  // 未完了のまま送信はできない。最初の未回答小問に戻す。
  assert.equal(s.form.fire("submit").defaultPrevented, true);
  assert.deepEqual(s.visible(), [0]);
  s.previous.fire("click");
  assert.deepEqual(s.visible(), [0]);
  s.answer(0);
  const original = s.rows[0].selected;
  s.jumps[2].fire("click");
  s.answer(2);
  s.previous.fire("click");
  assert.deepEqual(s.visible(), [1]);
  s.jumps[0].fire("click");
  assert.equal(s.rows[0].selected, original);
  s.rows[0].selected = s.rows[0].values.at(-1);
  s.form.fire("change");
  assert.equal(s.jumps[3].attrs["data-complete"], "true");
  assert.equal(s.rows.slice(12).every(row => row.selected !== null), true);
  // 履歴復帰時は未回答の小問が残っていても現在ページを維持する。
  s.jumps[3].fire("click");
  s.window.fire("pageshow");
  assert.deepEqual(s.visible(), [3]);
  assert.equal(s.submit.disabled, true);
  // 最後に問2を埋めても、その場から提出できる。
  s.jumps[1].fire("click");
  s.answer(1);
  assert.equal(s.submit.hidden, false);
  assert.equal(s.submit.disabled, false);
  assert.equal(s.progress.textContent, "全体の回答済み：15 / 15");
  assert.equal(s.form.fire("submit").defaultPrevented, false);
  assert.equal(s.rows.filter(row => row.selected !== null).length, 15);
  assert.equal(s.rows.every(row => !row.disabled), true);
  assert.equal(s.rows[0].selected, s.rows[0].values.at(-1));
  // 回答が欠けると、どの小問でも提出不可に戻る。
  s.rows[0].selected = null;
  s.window.fire("pageshow");
  assert.deepEqual(s.visible(), [1]);
  assert.equal(s.submit.hidden, true);
  assert.equal(s.submit.disabled, true);
  assert.equal(s.jumps[0].attrs["data-complete"], "false");
  assert.equal(s.form.fire("submit").defaultPrevented, true);
  assert.deepEqual(s.visible(), [0]);
  s.answer(0);
  assert.equal(s.submit.disabled, false);
  assert.equal(s.form.fire("submit").defaultPrevented, false);
  console.log("PASS: free navigation, edit/retain, all 15 responses, submit guard, pageshow");
}
{
  const s = setup({restore: true});
  assert.deepEqual(s.visible(), [1]);
  assert.equal(s.rows.slice(0, 3).every(row => row.selected !== null), true);
  assert.equal(s.progress.textContent, "全体の回答済み：3 / 15");
  console.log("PASS: partial response restored at first unfinished question");
}
{
  const s = setup({practice: false});
  assert.equal(s.submit.disabled, true);
  s.answer(0);
  assert.equal(s.submit.disabled, false);
  assert.equal(s.progress.textContent, "回答済み：3 / 3");
  assert.equal(s.form.noValidate, undefined);
  console.log("PASS: existing basic screen behaviour");
}
