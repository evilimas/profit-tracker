import 'package:flip_tracker/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseCents', () {
    test('reads whole amounts, dots and commas', () {
      expect(parseCents('25'), 2500);
      expect(parseCents('25.5'), 2550);
      expect(parseCents('25,99'), 2599);
      expect(parseCents(' 0 '), 0);
    });
    test('reads thousands separators', () {
      expect(parseCents('1,250.50'), 125050);
      expect(parseCents('1.250,50'), 125050);
      expect(parseCents('1 250,50'), 125050);
      expect(parseCents('1 250'), 125000);
    });
    test('rejects blanks, words, negatives and extra decimals', () {
      for (final bad in ['', 'abc', '-5', '1.2.3', '.', '5.1234']) {
        expect(parseCents(bad), isNull, reason: bad);
      }
    });
  });

  test('parseCents refuses amounts that could be read two ways', () {
    // 25.500 may be a typo for 25.50, and 25 50 for 25.50.
    for (final bad in ['25.500', '0.500', '1,250', '25 50', '0 500,10']) {
      expect(parseCents(bad), isNull, reason: bad);
    }
  });

  test('splitCents gives parts that add back up to the total', () {
    expect(splitCents(5000, 2), [2500, 2500]);
    expect(splitCents(1000, 3), [334, 333, 333]);
  });

  group('formatMoney', () {
    test('hides empty cents and groups thousands', () {
      expect(formatMoney(2500, '€'), '€25');
      expect(formatMoney(2550, '€'), '€25.50');
      expect(formatMoney(125000, r'$'), r'$1,250');
    });
    test('puts the minus sign before the currency', () {
      expect(formatMoney(-700, '€'), '−€7');
    });
    test('can show a plus sign on gains only', () {
      expect(formatMoney(700, '€', signed: true), '+€7');
      expect(formatMoney(0, '€', signed: true), '€0');
    });
    test('writes letter currencies the local way, after the amount', () {
      const nb = '\u00A0';
      expect(formatMoney(700, 'kr'), '7${nb}kr');
      expect(formatMoney(123050, 'kr', signed: true), '+1${nb}230,50${nb}kr');
      expect(formatMoney(123050, 'CHF'), 'CHF${nb}1,230.50');
      expect(formatMoney(-700, 'zł'), '−7${nb}zł');
    });
  });

  test('centsToInput can be read back by parseCents', () {
    for (final c in [0, 5, 2500, 2550, 125050]) {
      expect(parseCents(centsToInput(c)), c);
    }
  });
}
