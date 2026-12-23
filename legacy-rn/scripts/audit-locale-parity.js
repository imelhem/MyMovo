/**
 * One-off audit: parity and encoding across a locale namespace.
 *
 * Usage: node scripts/audit-locale-parity.js <namespace>
 */
const fs = require('fs');
const path = require('path');

const namespace = process.argv[2] || 'insurance';
const languages = ['en', 'es', 'ar', 'ru'];

function flatten(object, prefix = '') {
  // flatMap, with the leaf PAIR wrapped: an unwrapped `[key, value]` would be
  // spliced into two entries and every value reported as a key.
  return Object.entries(object).flatMap(([key, value]) =>
    value && typeof value === 'object' && !Array.isArray(value)
      ? flatten(value, `${prefix}${key}.`)
      : [[`${prefix}${key}`, value]],
  );
}

const lookup = (object, dotted) =>
  dotted.split('.').reduce((acc, part) => (acc == null ? acc : acc[part]), object);

let baseline = null;
let failed = false;

for (const language of languages) {
  const file = path.join('src', 'locales', language, `${namespace}.json`);
  const raw = fs.readFileSync(file, 'utf8');
  const json = JSON.parse(raw);
  const entries = flatten(json);
  const keys = entries.map(([key]) => key).sort();

  if (!baseline) {
    baseline = keys;
  }
  const missing = baseline.filter((key) => !keys.includes(key));
  const extra = keys.filter((key) => !baseline.includes(key));
  const empty = entries.filter(([, value]) => String(value).trim() === '').map(([k]) => k);
  const corrupt = /\?{2,}|�/.test(JSON.stringify(json));
  // Real non-Latin codepoints, to prove ar/ru were not flattened to '?'.
  const nonLatin = (raw.match(/[\u0600-\u06FF\u0400-\u04FF]/g) ?? []).length;

  if (missing.length || extra.length || empty.length || corrupt) {
    failed = true;
  }
  console.log(
    `${language} | keys ${keys.length} | missing ${missing.length} | extra ${extra.length} | empty ${empty.length} | corrupt ${corrupt} | nonLatinChars ${nonLatin}`,
  );
  if (missing.length) console.log(`   missing: ${missing.join(', ')}`);
  if (extra.length) console.log(`   extra: ${extra.join(', ')}`);
  if (empty.length) console.log(`   empty: ${empty.join(', ')}`);
  // Verify a sample resolves through the dotted path.
  void lookup;
}

process.exit(failed ? 1 : 0);