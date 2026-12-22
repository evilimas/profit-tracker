import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'money.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

Future<void> showPartSheet(
  BuildContext context,
  TradeStore store,
  Trade trade, {
  Expense? part,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _PartSheet(store: store, trade: trade, part: part),
);

Future<void> showSaleSheet(
  BuildContext context,
  TradeStore store,
  Trade trade,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _SaleSheet(store: store, trade: trade),
);

Future<bool> _saved(Future<void> Function() change) async {
  try {
    await change();
    return true;
  } catch (_) {
    return false;
  }
}

/// Shown inside the sheet, because a snackbar would be hidden behind it.
class _FailedNote extends StatelessWidget {
  const _FailedNote();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      saveFailedText,
      style: TextStyle(
        fontSize: 16,
        color: Theme.of(context).colorScheme.error,
      ),
    ),
  );
}

class _PartSheet extends StatefulWidget {
  const _PartSheet({required this.store, required this.trade, this.part});
  final TradeStore store;
  final Trade trade;
  final Expense? part;

  @override
  State<_PartSheet> createState() => _PartSheetState();
}

class _PartSheetState extends State<_PartSheet> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.part?.name);
  late final _cost = TextEditingController(
    text: widget.part == null ? '' : centsToInput(widget.part!.cents),
  );
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _name.dispose();
    _cost.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() change) async {
    if (_saving) return;
    _saving = true;
    final ok = await _saved(change);
    _saving = false;
    if (!mounted) return;
    setState(() => _failed = !ok);
    if (ok) popIfCurrent(context);
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final name = _name.text.trim();
    _run(
      () => widget.store.saveExpense(
        widget.trade.id,
        expenseId: widget.part?.id,
        name: name.isEmpty ? 'Part' : name,
        cents: parseCents(_cost.text)!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: SheetBody(
      title: widget.part == null ? 'Add a part or cost' : 'Edit part',
      children: [
        TextFormField(
          controller: _name,
          autofocus: true,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'What was it?',
            hintText: 'Stick module',
          ),
        ),
        const SizedBox(height: 16),
        AmountField(
          controller: _cost,
          label: 'Cost',
          currency: widget.store.currency,
        ),
        const SizedBox(height: 20),
        if (_failed) const _FailedNote(),
        FilledButton(onPressed: _save, child: const Text('Save part')),
        if (widget.part != null) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _run(
              () =>
                  widget.store.removeExpense(widget.trade.id, widget.part!.id),
            ),
            child: const Text('Remove part'),
          ),
        ],
      ],
    ),
  );
}

class _SaleSheet extends StatefulWidget {
  const _SaleSheet({required this.store, required this.trade});
  final TradeStore store;
  final Trade trade;

  @override
  State<_SaleSheet> createState() => _SaleSheetState();
}

class _SaleSheetState extends State<_SaleSheet> {
  final _form = GlobalKey<FormState>();
  late final _price = TextEditingController(
    text: widget.trade.sale == null
        ? ''
        : centsToInput(widget.trade.sale!.cents),
  );
  late DateTime _soldOn = widget.trade.sale?.soldOn ?? dateOnly(DateTime.now());
  bool _saving = false;
  bool _failed = false;

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    _saving = true;
    final ok = await _saved(
      () => widget.store.sell(
        widget.trade.id,
        Sale(cents: parseCents(_price.text)!, soldOn: _soldOn),
      ),
    );
    _saving = false;
    if (!mounted) return;
    setState(() => _failed = !ok);
    if (ok) popIfCurrent(context);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final price = parseCents(_price.text);
    final currency = widget.store.currency;
    final cost = formatMoney(widget.trade.costCents, currency);
    final profit = price == null ? null : price - widget.trade.costCents;
    return Form(
      key: _form,
      child: SheetBody(
        title: widget.trade.isSold ? 'Edit sale' : 'Mark as sold',
        children: [
          AmountField(
            controller: _price,
            label: 'Sold for',
            currency: currency,
            autofocus: true,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Text(
            switch (profit) {
              null => 'You have spent $cost on this one',
              0 => 'You break even on this one',
              < 0 => 'You lose ${formatMoney(-profit, currency)} on this one',
              _ => 'You make ${formatMoney(profit, currency)} on this one',
            },
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w500,
              color: Tones.of(context).text(profit ?? 0, scheme.onSurface),
            ),
          ),
          const SizedBox(height: 16),
          DateField(
            label: 'Sold on',
            value: _soldOn,
            first: widget.trade.boughtOn,
            onChanged: (d) => setState(() => _soldOn = d),
          ),
          const SizedBox(height: 20),
          if (_failed) const _FailedNote(),
          FilledButton(onPressed: _save, child: const Text('Save sale')),
        ],
      ),
    );
  }
}
