const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const code = fs.readFileSync(__dirname + "/spotlite-lite.js", "utf8");
const nodes = [];
const document = {
  getElementById: id => nodes.find(n => n.id === id),
  createElement: tag => { assert.equal(tag, "style"); return {}; },
  head: { appendChild: node => nodes.push(node) }
};
vm.runInNewContext(code, {document});
vm.runInNewContext(code, {document});
assert.equal(nodes.length, 1);
assert.match(nodes[0].textContent, /transition-duration: 0s/);
assert.match(nodes[0].textContent, /genre\/podcasts/);
console.log("Visual extension injection and idempotency passed.");
