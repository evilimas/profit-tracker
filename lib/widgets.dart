import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'money.dart';
import 'theme.dart';

String shortDate(DateTime d) => DateFormat('d MMM yyyy').format(d);

String plural(int n, String one, [String? many]) =>
    '$n ${n == 1 ? one : many ?? '${one}s'}';

extension StageIcon on Stage {
  IconData get icon => switch (this) {
    Stage.toFix => Icons.build_outlined,
    Stage.ready => Icons.storefront_outlined,
  };
}

String percentText(int percent) =>
    '${percent > 0 ? '+' : (percent < 0 ? '−' : '')}${percent.abs()}%';

/// What selling at the asking price would bring.
String outcomeText(int cents, String currency) => switch (cents) {
  0 => 'You would break even',
  < 0 => 'You would lose ${formatMoney(-cents, currency)}',
  _ => 'You would make ${formatMoney(cents, currency)}',
};

const saveFailedText =
    'That could not be saved. Check that your phone has free space, '
    'then try again.';

/// Runs a change and tells the person if it could not be stored.
/// Returns whether it worked.
Future<bool> trySave(BuildContext context, Future<void> Function() save) =>
    trySaveWith(ScaffoldMessenger.of(context), save);

Future<bool> trySaveWith(
  ScaffoldMessengerState messenger,
  Future<void> Function() save,
) async {
  try {
    await save();
    return true;
  } catch (_) {
    messenger.showSnackBar(const SnackBar(content: Text(saveFailedText)));
    return false;
  }
}

/// Closes this screen or sheet, unless the person already left it while a
/// save was running. Popping then would close the screen underneath.
void popIfCurrent(BuildContext context, [Object? result]) {
  if (ModalRoute.of(context)?.isCurrent ?? false) {
    Navigator.of(context).pop(result);
  }
}

/// Stands in for a screen whose item or trade was deleted or moved away, and
/// closes itself once it is on top.
class Gone extends StatefulWidget {
  const Gone({super.key});

  @override
  State<Gone> createState() => _GoneState();
}

class _GoneState extends State<Gone> {
  bool _closing = false;

  @override
  Widget build(BuildContext context) {
    // Rebuilds when the route on top of this one closes.
    if ((ModalRoute.isCurrentOf(context) ?? false) && !_closing) {
      _closing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) popIfCurrent(context);
      });
    }
    return Scaffold(appBar: AppBar());
  }
}

String? amountError(String? text) =>
    parseCents(text ?? '') == null ? 'Enter an amount, like 25 or 25.50' : null;

class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    required this.controller,
    required this.label,
    required this.currency,
    this.autofocus = false,
    this.optional = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String currency;
  final bool autofocus;

  /// Whether it may be left empty.
  final bool optional;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    autofocus: autofocus,
    onChanged: onChanged,
    validator: (text) =>
        optional && (text ?? '').trim().isEmpty ? null : amountError(text),
    autovalidateMode: AutovalidateMode.onUnfocus,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,\s]'))],
    decoration: InputDecoration(
      labelText: label,
      prefixText: symbolGoesLast(currency) ? null : '$currency ',
      suffixText: symbolGoesLast(currency) ? currency : null,
    ),
  );
}

class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.first,
    this.last,
  });

  final String label;
  final DateTime value;
  final DateTime? first;
  final DateTime? last;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final today = dateOnly(DateTime.now());
        final earliest = first ?? DateTime(2000);
        final latest = last ?? (value.isAfter(today) ? value : today);
        final picked = await showDatePicker(
          context: context,
          initialDate: value.isBefore(earliest)
              ? earliest
              : value.isAfter(latest)
              ? latest
              : value,
          firstDate: earliest,
          lastDate: latest.isBefore(earliest) ? earliest : latest,
        );
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 20),
        ),
        child: Text(shortDate(value)),
      ),
    ),
  );
}

/// Content for a bottom sheet that stays above the keyboard.
class SheetBody extends StatelessWidget {
  const SheetBody({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 20),
            ...children,
          ],
        ),
      ),
    ),
  );
}

/// A figure at the end of a row. It shrinks before it can push the row's
/// label off the screen, which matters when the phone uses large text.
class EndFigure extends StatelessWidget {
  const EndFigure(this.text, {super.key, this.style});
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width * 0.4,
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(text, style: style),
    ),
  );
}

/// A sheet of paper on the mat, for grouping related content.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) => Material(
    color: Tones.of(context).paper,
    borderRadius: BorderRadius.circular(3),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: padding ?? const EdgeInsets.all(16), child: child),
  );
}

/// A heading printed on the mat.
class MatHeading extends StatelessWidget {
  const MatHeading(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28, bottom: 10),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(color: Tones.of(context).onMat),
    ),
  );
}

/// Buttons kept within reach at the bottom of a screen.
class BottomActions extends StatelessWidget {
  const BottomActions({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: Tones.of(context).paper,
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              for (final (i, c) in children.indexed) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: c),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

/// A label with an amount at the end of the line.
class FigureRow extends StatelessWidget {
  const FigureRow(this.label, this.value, {super.key});
  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 17))),
        const SizedBox(width: 12),
        EndFigure(
          value,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            fontFeatures: columnFigures,
          ),
        ),
      ],
    ),
  );
}
