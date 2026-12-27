"""Updates one board's entry in docs/ui/UI_BOARD_STATUS.md.

Usage: python3 tool/ui_shots/set_status.py <Board> <full|partial|pending> \
    "<done text>" "<pending text>"
It rewrites the entry's Status, Done and Pending lines, its row in the
summary table, and the totals line.
"""
import re
import sys

DOC = 'docs/ui/UI_BOARD_STATUS.md'
LABELS = {
    'full': '✅ FULLY REFLECTED',
    'partial': '🟡 PARTIAL',
    'pending': '❌ PENDING',
}

board, status, done, pending = sys.argv[1:5]
label = LABELS[status]
s = open(DOC).read()
head = f'### {board}\n'
start = s.index(head)
end = s.find('\n### ', start + len(head))
end = len(s) if end < 0 else end
entry = s[start:end]
entry = re.sub(r'\*\*Status:\*\* .*', f'**Status:** {label}', entry, count=1)
entry = re.sub(r'- \*\*Done:\*\* .*', lambda _: f'- **Done:** {done}', entry, count=1)
entry = re.sub(
    r'- \*\*Pending, and why:\*\* .*',
    lambda _: f'- **Pending, and why:** {pending}',
    entry,
    count=1,
)
s = s[:start] + entry + s[end:]
s = re.sub(
    rf'(\| \[{board}\]\(#{board.lower()}\) \| [^|]* \| )[^|]*( \|)',
    lambda m: m.group(1) + label + m.group(2),
    s,
    count=1,
)
counts = {k: len(re.findall(rf'\*\*Status:\*\* {re.escape(v)}', s)) for k, v in LABELS.items()}
total = sum(counts.values())
s = re.sub(
    r'\*\*Totals \(([^)]*)\):\*\* .*',
    lambda m: f'**Totals ({m.group(1)}):** {counts["full"]} fully reflected, '
    f'{counts["partial"]} partial, {counts["pending"]} pending, {total} boards.',
    s,
    count=1,
)
open(DOC, 'w').write(s)
print(board, label, counts)
