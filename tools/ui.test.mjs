// Offline UI smoke test. No wallet, HTTP, external pages or packages.
// Replay our own bundled view against a minimal DOM for every control.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { runInNewContext } from 'node:vm';
const html=fs.readFileSync(new URL('../ClaimCheck.html',import.meta.url),'utf8');
const dom=Object.fromEntries([...html.matchAll(/ id="([^"]+)"/g)].map(m=>[m[1],{}]));
dom.fixture.textContent=html.match(/id="fixture" type="application\/json">(.+)<\/script>/)[1];
const script=html.match(/<script>([\s\S]+?)<\/script>/)[1];
const document={documentElement:{},getElementById:id=>dom[id]};
runInNewContext(script,{document},{timeout:1500});
const click=(id,data={})=>dom[id].onclick({target:{closest:()=>({dataset:data})}});
assert.equal(dom.evidence.hidden,true);
assert.equal((dom.cards.innerHTML.match(/data-card=/g)||[]).length,3);
click('cards',{card:0});
assert.equal(dom.tag.textContent,'REFUND_DUE');
click('next');
assert.equal(dom.tag.textContent,'REFUNDED');
click('cards',{card:1});
assert.equal(dom.tag.textContent,'TAKEN');
click('roles',{role:2});
assert.equal(dom.tag.textContent,'YOURS');
click('cards',{card:2});
click('roles',{role:1});
assert.equal(dom.tag.textContent,'OWN_POST');
click('roles',{role:0});
assert.equal(dom.tag.textContent,'READY');
for (const code of ['YOURS','IN_REVIEW','YOURS','IN_REVIEW','PAID']) {
  click('next');
  assert.equal(dom.tag.textContent,code);
  assert.equal(JSON.parse(dom.json.textContent).receipt.code,code);
}
assert.equal(dom.next.hidden,true);
assert.match(dom.status.innerHTML,/0 GNOT/);
click('back');
click('roles',{role:1});
assert.match(dom.status.innerHTML,/ApproveAndPay/);
assert.doesNotMatch(dom.status.innerHTML,/RejectProof/);
click('lang');
assert.equal(document.documentElement.lang,'zh-CN');
assert.match(dom.why.textContent,/24 小时/);
click('reset');
assert.equal(dom.evidence.hidden,true);
assert.equal(dom.next.hidden,true);
console.log('✓ Offline viewer controls: 3 listings, 3 actors, timeline, raw receipts, language and reset');
