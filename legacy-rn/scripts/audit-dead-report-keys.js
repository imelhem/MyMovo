/**
 * One-off audit: which `reports.*` locale keys are no longer referenced by any
 * screen? Used after the Fleet Analytics consolidation to find dead strings.
 *
 * Usage: node scripts/audit-dead-report-keys.js [lang]
 */
const fs = require('fs');
const path = require('path');

const lang = process.argv[2] || 'en';
const locale = JSON.parse(
  fs.readFileSync(path.join('src', 'locales', lang, 'maintenance.json'), 'utf8'),
);

const defined = Object.keys(locale.reports ?? {});
if (defined.length === 0) {
  console.log(`No top-level "reports" object in maintenance.${lang}.json`);
  process.exit(0);
}

function walk(dir, out = []) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      if (entry.name !== 'node_modules') walk(p, out);
    } else if (/\.(ts|tsx)$/.test(entry.name)) {
      out.push(p);
    }
  }
  return out;
}

// Gather every literal key the screens ask for.
const referenced = new Set();
const pattern = /(?:maintenance\.)?reports\.([a-zA-Z][a-zA-Z0-9]*)/g;
for (const file of walk('src')) {
  const src = fs.readFileSync(file, 'utf8');
  let m;
  while ((m = pattern.exec(src))) {
    referenced.add(m[1]);
  }
}

const dead = defined.filter((key) => !referenced.has(key));
console.log(`maintenance.${lang}.json  reports.*`);
console.log(`  defined    : ${defined.length}`);
console.log(`  referenced : ${referenced.size}`);
console.log(`  dead       : ${dead.length}`);
if (dead.length) {
  console.log('');
  for (const key of dead) console.log(`  - reports.${key}`);
}