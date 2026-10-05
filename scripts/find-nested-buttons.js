/**
 * Scans .tsx sources for interactive elements nested inside other interactive
 * elements. `<button>` inside `<button>` is invalid DOM (react-native-web
 * renders Pressable with accessibilityRole="button" as a real <button>) and is
 * ambiguous for assistive tech on native.
 *
 * Usage: node scripts/find-nested-buttons.js [rootDir]
 */
const fs = require('fs');
const path = require('path');

const root = process.argv[2] || 'src';
const files = [];
(function walk(dir) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, entry.name);
    if (entry.isDirectory()) walk(p);
    else if (entry.name.endsWith('.tsx')) files.push(p);
  }
})(root);

const INTERACTIVE =
  'Pressable|TouchableOpacity|TouchableHighlight|TouchableWithoutFeedback|TouchableNativeFeedback|Button';
const BUTTON_ROLE = /accessibilityRole\s*=\s*["']button["']/;
const NESTED = new RegExp(
  `<(${INTERACTIVE})\\b[^>]*accessibilityRole\\s*=\\s*["']button["']`,
);

const hits = [];

for (const file of files) {
  const src = fs.readFileSync(file, 'utf8');
  const stack = [];
  const tagRe = /<(\/?)([A-Za-z][A-Za-z0-9_.]*)\b/g;
  let m;
  while ((m = tagRe.exec(src))) {
    const closing = m[1] === '/';
    const tag = m[2];
    if (closing) {
      // Pop back to the matching open tag.
      for (let i = stack.length - 1; i >= 0; i -= 1) {
        if (stack[i].tag === tag) {
          stack.length = i;
          break;
        }
      }
      continue;
    }
    // Consume the whole open tag so attribute values cannot be re-scanned.
    let depth = 0;
    let end = -1;
    for (let i = m.index; i < src.length; i += 1) {
      const c = src[i];
      if (c === '{') depth += 1;
      else if (c === '}') depth -= 1;
      else if (c === '>' && depth === 0) {
        end = i;
        break;
      }
    }
    if (end < 0) break;
    const tagText = src.slice(m.index, end + 1);
    const line = src.slice(0, m.index).split('\n').length;
    tagRe.lastIndex = end + 1;
    if (tagText.endsWith('/>')) continue;

    if (stack.length > 0) {
      for (const parent of stack) {
        if (parent.isButton && NESTED.test(tagText)) {
          hits.push(
            `${file}:${parent.line}  <${parent.tag}> contains <${tag}> with role=button`,
          );
          break;
        }
      }
    }
    stack.push({
      tag,
      line,
      isButton: BUTTON_ROLE.test(tagText),
    });
  }
}

console.log(
  hits.length
    ? [...new Set(hits)].join('\n')
    : 'No nested button-in-button found.',
);
