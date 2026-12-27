import 'package:flutter_test/flutter_test.dart';
import 'package:mymovo/domain/share/expense_share.dart';

const labels = (
  total: 'Total Cost',
  date: 'Date',
  vehicle: 'Vehicle',
  odometer: 'Odometer',
  location: 'Location',
  driver: 'Driver',
  payment: 'Payment',
  description: 'Description',
  notes: 'Notes',
  discount: 'Discount',
);

final ShareSentences sentences = (
  paidAt: (a, p, d, c) => 'Paid $a at $p on $d, category: $c',
  paid: (a, d, c) => 'Paid $a on $d, category: $c',
  received: (a, d, c) => 'Received $a on $d, category: $c',
);

String money(num v) => '\$${v.toStringAsFixed(2)}';

void main() {
  test('plainAmount: ASCII, dot, no grouping, no trailing .00', () {
    expect(plainAmount(40), '40');
    expect(plainAmount(1234.5), '1234.50');
    expect(plainAmount(0.1 + 0.2), '0.30');
    expect(plainAmount(-2.5), '-2.50');
    expect(shareAmount(170, 'ils'), 'ILS 170');
    expect(shareAmount(170, ' '), '170');
  });

  test('expense with a place: paid, amount, where, date, category', () {
    final text = recordShareText(
      income: false,
      labels: labels,
      sentences: sentences,
      category: 'Parking + Tolls',
      amount: 18,
      currencyCode: 'usd',
      money: money,
      date: '2026-12-02',
      time: '08:30',
      title: 'Trip to airport',
      items: const [
        (category: 'Parking', amount: 15),
        (category: 'Tolls', amount: 5),
      ],
      discount: 2,
      vehicle: 'Toyota Corolla',
      odometer: '1,200 km',
      location: 'Airport lot',
      driver: 'Sam',
      payment: 'Card',
      description: '',
      notes: '  ',
    );
    expect(text.split('\n'), [
      'Paid USD 18 at Airport lot on 2026-12-02, category: Parking + Tolls',
      '',
      'Trip to airport',
      r'Total Cost: $18.00',
      'Date: 2026-12-02 08:30',
      r'• Parking: $15.00',
      r'• Tolls: $5.00',
      r'Discount: $2.00',
      'Vehicle: Toyota Corolla',
      'Odometer: 1,200 km',
      'Location: Airport lot',
      'Driver: Sam',
      'Payment: Card',
    ]);
  });

  test('expense without a place leaves out "at"', () {
    final text = recordShareText(
      income: false,
      labels: labels,
      sentences: sentences,
      category: 'Car wash',
      amount: 12.5,
      currencyCode: 'ILS',
      money: money,
      date: '2026-12-02',
      items: const [(category: 'Car wash', amount: 12.5)],
    );
    expect(text.split('\n'), [
      'Paid ILS 12.50 on 2026-12-02, category: Car wash',
      '',
      r'Total Cost: $12.50',
      'Date: 2026-12-02',
    ]);
  });

  test('income: received, with the source as category', () {
    final text = recordShareText(
      income: true,
      labels: labels,
      sentences: sentences,
      category: 'Delivery',
      amount: 170,
      currencyCode: 'ILS',
      money: money,
      date: '2026-12-27',
      payment: 'Cash',
    );
    expect(
      text.split('\n').first,
      'Received ILS 170 on 2026-12-27, category: Delivery',
    );
    expect(text.split('\n'), contains('Payment: Cash'));
  });
}
