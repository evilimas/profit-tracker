/// Money is kept as whole cents everywhere so totals never drift.
library;

/// Reads what someone typed as an amount, or null when it isn't one.
///
/// Accepts both 1,250.50 and 1.250,50 styles, and 1 250 with a space. Refuses
/// amounts like 1,250 or 25.500, where the separator could mean either
/// thousands or decimals, because guessing wrong is off by a thousand.
int? parseCents(String input) {
  final match = RegExp(
    r'^(\d+|[1-9]\d{0,2}(?:([ .,])\d{3})+)(?:([.,])(\d{1,2}))?$',
  ).firstMatch(input.trim().replaceAll('\u00A0', ' '));
  if (match == null) return null;
  final grouped = match[1]!;
  final separator = match[2];
  if (separator != null) {
    final kinds = RegExp('[ .,]').allMatches(grouped).map((m) => m[0]).toSet();
    if (kinds.length > 1 || match[3] == separator) return null;
    if (separator != ' ' && match[3] == null) return null;
  }
  final whole = int.tryParse(grouped.replaceAll(RegExp('[ .,]'), ''));
  if (whole == null || whole > 99999999) return null;
  return whole * 100 + int.parse((match[4] ?? '').padRight(2, '0'));
}

/// Splits a total into [parts] amounts that add back up exactly.
List<int> splitCents(int total, int parts) {
  final base = total ~/ parts;
  final extra = total - base * parts;
  return [for (var i = 0; i < parts; i++) base + (i < extra ? 1 : 0)];
}

String formatMoney(int cents, String symbol, {bool signed = false}) {
  final sign = cents < 0 ? '−' : (signed && cents > 0 ? '+' : '');
  final abs = cents.abs();
  final whole = (abs ~/ 100).toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => ',',
  );
  final rest = abs % 100;
  final decimals = rest == 0 ? '' : '.${rest.toString().padLeft(2, '0')}';
  final gap = RegExp(r'[A-Za-zł]$').hasMatch(symbol) ? ' ' : '';
  return '$sign$symbol$gap$whole$decimals';
}

/// The plain form used to prefill an amount field.
String centsToInput(int cents) {
  final rest = cents % 100;
  return rest == 0
      ? '${cents ~/ 100}'
      : '${cents ~/ 100}.${rest.toString().padLeft(2, '0')}';
}
