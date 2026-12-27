"""Writes assets/data/currencies.json from CLDR, through Babel.

Run from the repo root with Babel installed (pip install babel):
    python3 tool/currencies/generate.py
The list is every currency some country uses as legal tender today
(ISO 4217, from CLDR's territory data), with its symbol, its decimal
places and its name in each app language. The legacy app's eight
currencies keep their legacy symbols and lead the list in legacy order,
so a user's stored choice reads as before.
"""
import datetime
import json

import babel
from babel.core import get_global
from babel.numbers import (
    get_currency_name,
    get_currency_precision,
    get_currency_symbol,
    get_territory_currencies,
)

LANGS = ['en', 'ar', 'es', 'ru']
# Legacy CURRENCIES (code -> symbol), in legacy order.
LEGACY = {
    'USD': '$', 'EUR': '€', 'GBP': '£', 'JPY': '¥',
    'CAD': 'C$', 'AUD': 'A$', 'CHF': 'CHF', 'CNY': '¥',
}

today = datetime.date.today()
codes = set()
for territory in get_global('territory_currencies'):
    codes.update(get_territory_currencies(territory, start_date=today, end_date=today, tender=True))
# Funds and metals are not money people pay at a pump.
codes -= {c for c in codes if c.startswith('X') and c not in {'XAF', 'XOF', 'XCD', 'XPF'}}


def symbol(code):
    """The legacy symbol, else CLDR's English one (₹, ₺, ₩, or the code)."""
    return LEGACY.get(code) or get_currency_symbol(code, 'en')


rows = []
for code in list(LEGACY) + sorted(codes - set(LEGACY)):
    rows.append({
        'code': code,
        'symbol': symbol(code),
        'decimals': get_currency_precision(code),
        'name': {lang: get_currency_name(code, locale=lang) for lang in LANGS},
    })

out = {
    'source': f'CLDR via Babel {babel.__version__}; ISO 4217 legal tender on {today.isoformat()}',
    'currencies': rows,
}
with open('assets/data/currencies.json', 'w', encoding='utf-8') as f:
    json.dump(out, f, ensure_ascii=False, indent=2)
    f.write('\n')
print(len(rows), 'currencies')
