import test from "node:test";
import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {request} from "../src/api.ts";

const json = (payload, status=200) => new Response(JSON.stringify(payload), {
  status, headers: {"content-type": "application/json"}
});
test("shared request client: success and JSON request", async t => {
  t.mock.method(globalThis, "fetch", async (path, opts) => {
    assert.equal(path, "/v1/nutrition/review");
    assert.equal(opts.method, "POST");
    assert.deepEqual(JSON.parse(opts.body), {batch_id: "test"});
    return json({status:"research_review_only"});
  });
  assert.equal((await request("/v1/nutrition/review", {batch_id:"test"})).status, "research_review_only");
});
test("shared request client: server validation, service error and malformed response", async t => {
  const responses = [
    json({detail:[{loc:["body","volume_l"],msg:"invalid volume"}]},422),
    json({detail:"Requested backend unavailable"},503),
    new Response("<html>unavailable</html>", {status:502})
  ];
  t.mock.method(globalThis, "fetch", async () => responses.shift());
  await assert.rejects(request("/bad"), /invalid volume/);
  await assert.rejects(request("/bad"), /Requested backend unavailable/);
  await assert.rejects(request("/bad"), /خواندنی نیست/);
});
const awaitAbort = (_,opts) => new Promise((resolve,reject) => {
  if(opts.signal.aborted) reject(opts.signal.reason);
  else opts.signal.addEventListener("abort", () => reject(opts.signal.reason), {once:true});
});
test("shared request client: finite deadline even for catalog", async t => {
  t.mock.method(globalThis, "fetch", awaitAbort);
  await assert.rejects(request("/api/v1/crops",undefined,undefined,10), /مهلت پاسخ/);
});
test("shared request client: caller cancellation is propagated", async t => {
  t.mock.method(globalThis, "fetch", awaitAbort);
  const controller = new AbortController();
  const pending = request("/api/v1/crops",undefined,controller.signal,1000);
  controller.abort();
  await assert.rejects(pending, /لغو شد/);
});
test("shared request client: network failure is explicit", async t => {
  t.mock.method(globalThis, "fetch", async () => {throw new TypeError("network failure");});
  await assert.rejects(request("/api/v1/crops"), /ارتباط با سرویس/);
});


test("N10 UI shows the four delivery choices and eight independent A-H inputs", () => {
  // Source-contract guard; browser selection still requires E2E verification.
  const source = readFileSync(new URL("../src/main.tsx", import.meta.url), "utf8");
  assert.match(source, /const tankNames = \["A", "B", "C", "D", "E", "F", "G", "H"\]/);
  assert.match(source, /<option value=\{0\}>\{t\("محلول مستقیم"\)\}<\/option>/);
  assert.match(source, /<option value=\{1\}>\{t\("یک مخزن مادر A"\)\}<\/option>/);
  assert.match(source, /\[2, 8\]\.map\(n => <option/);
  assert.match(source, /"دو مخزن A و B"/);
  assert.match(source, /"یک تا هشت مخزن مستقل A تا H"/);
  assert.match(source, /advancedChannels\.includes\(id\)/);
  assert.match(source, /tankIds\.map\(id => <fieldset/);
  assert.match(source, /dilution_factor_by_tank: tankMap\("factor", true\)/);
  for (const field of ["factor", "capacity", "stock-temp", "stock-water"]) {
    assert.ok(source.includes('name={"' + field + '" + id}'), field);
  }
});

test("formula selection displays source and context before loading", () => {
  const source=readFileSync(new URL("../src/main.tsx", import.meta.url),"utf8");
  assert.ok(source.includes("{item.title} — {item.source} — {formulaContext(item, catalog, t)}"));
  assert.ok(source.includes("فرمول پایه؛ مرحله اختصاصی تأیید نشده"));
  assert.ok(source.includes("item.source_record_id"));
});

test("bilingual source contract covers scientific labels and preserves live language changes", () => {
  const source = readFileSync(new URL("../src/main.tsx", import.meta.url), "utf8");
  const locale = readFileSync(new URL("../src/language.tsx", import.meta.url), "utf8");
  const keys = [...locale.matchAll(/^\s*"([^"]+)":/gm)].map(match => match[1]);
  assert.equal(keys.length, new Set(keys).size, "No duplicate translation keys");
  for (const [, key] of source.matchAll(/\bt\("([^"]+)"\)/g)) {
    assert.ok(keys.includes(key), "Missing translation: " + key);
  }
  assert.match(locale, /document\.documentElement\.dir = locale\.direction/);
  assert.match(locale, /addEventListener\("agrinesro:language", change\)/);
  assert.match(source, /t\(sulfurSpeciesLabels\[s\] \?\? s\)/);
  assert.match(source, /item\.systems\.map\(id=>t\(systems\[id\] \|\| id\)\)/);
});
