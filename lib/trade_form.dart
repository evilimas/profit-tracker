import 'package:material_ui/material_ui.dart';

import 'art.dart';
import 'bench.dart';
import 'lots.dart';
import 'models.dart';
import 'money.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

/// Adds one or more items, or edits [trade] when it is given. New items join
/// [lot] when that is given, and otherwise become a trade together.
class TradeForm extends StatefulWidget {
  const TradeForm({super.key, required this.store, this.trade, this.lot});
  final TradeStore store;
  final Trade? trade;
  final Lot? lot;

  @override
  State<TradeForm> createState() => _TradeFormState();
}

class _TradeFormState extends State<TradeForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.trade?.name);
  late final _price = TextEditingController(
    text: widget.trade == null ? '' : centsToInput(widget.trade!.buyCents),
  );
  late final _ask = TextEditingController(
    text: widget.trade?.askCents == null
        ? ''
        : centsToInput(widget.trade!.askCents!),
  );
  late final _note = TextEditingController(text: widget.trade?.note);
  late Category _category = widget.trade?.category ?? Category.ps5Controller;
  late DateTime _boughtOn =
      widget.trade?.boughtOn ??
      widget.lot?.boughtOn ??
      dateOnly(DateTime.now());
  int _count = 1;
  bool _priceIsTotal = false;
  bool _saving = false;

  bool get _editing => widget.trade != null;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _ask.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final typed = _name.text.trim();
    final name = typed.isEmpty ? _category.label : typed;
    final cents = parseCents(_price.text)!;
    final note = _note.text.trim();
    final ask = parseCents(_ask.text);
    setState(() => _saving = true);
    final ok = await trySave(context, () async {
      if (_editing) {
        await widget.store.editTrade(
          widget.trade!.id,
          name: name,
          category: _category,
          buyCents: cents,
          boughtOn: _boughtOn,
          askCents: ask,
          note: note,
        );
      } else {
        await widget.store.addBuys(
          name: name,
          category: _category,
          lotId: widget.lot?.id,
          prices: _priceIsTotal && _count > 1
              ? splitCents(cents, _count)
              : List.filled(_count, cents),
          boughtOn: _boughtOn,
          askCents: ask,
          note: note,
        );
      }
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) popIfCurrent(context, true);
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 20);
    final label = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _editing
              ? 'Edit item'
              : widget.lot == null
              ? 'Add a buy'
              : 'Add to trade',
        ),
      ),
      bottomNavigationBar: BottomActions(
        children: [
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(
              _editing
                  ? 'Save changes'
                  : _count == 1
                  ? 'Add item'
                  : 'Add $_count items',
            ),
          ),
        ],
      ),
      body: Mat(
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
            child: Panel(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('What is it?', style: label),
                  const SizedBox(height: 10),
                  _CategoryPicker(
                    value: _category,
                    onChanged: (c) => setState(() => _category = c),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Name (optional)',
                      hintText: 'White DualSense, left stick drift',
                    ),
                  ),
                  if (!_editing) ...[
                    gap,
                    Row(
                      children: [
                        Expanded(child: Text('How many?', style: label)),
                        IconButton.outlined(
                          tooltip: 'One less',
                          onPressed: _count > 1
                              ? () => setState(() => _count--)
                              : null,
                          icon: const Icon(Icons.remove),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 48),
                          child: Text(
                            '$_count',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        IconButton.outlined(
                          tooltip: 'One more',
                          onPressed: _count < 50
                              ? () => setState(() => _count++)
                              : null,
                          icon: const Icon(Icons.add),
                        ),
                      ],
                    ),
                    if (_count > 1)
                      Text(
                        'They stay together as one trade. You still see the profit on '
                        'each one.',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                  gap,
                  AmountField(
                    controller: _price,
                    label: 'Price',
                    currency: widget.store.currency,
                  ),
                  if (_count > 1) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('For each one'),
                          selected: !_priceIsTotal,
                          onSelected: (_) =>
                              setState(() => _priceIsTotal = false),
                        ),
                        ChoiceChip(
                          label: Text('For all $_count'),
                          selected: _priceIsTotal,
                          onSelected: (_) =>
                              setState(() => _priceIsTotal = true),
                        ),
                      ],
                    ),
                  ],
                  gap,
                  AmountField(
                    controller: _ask,
                    label: _count > 1
                        ? 'Want to sell each for (optional)'
                        : 'Want to sell for (optional)',
                    currency: widget.store.currency,
                    optional: true,
                  ),
                  gap,
                  DateField(
                    label: 'Bought on',
                    value: _boughtOn,
                    last: widget.trade?.sale?.soldOn,
                    onChanged: (d) => setState(() => _boughtOn = d),
                  ),
                  gap,
                  TextFormField(
                    controller: _note,
                    minLines: 2,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Note (optional)',
                      alignLabelWithHint: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pick what it is by its picture.
class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker({required this.value, required this.onChanged});
  final Category value;
  final ValueChanged<Category> onChanged;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = (box.maxWidth - 16) / 3;
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final c in Category.values)
            SizedBox(width: width, child: _tile(context, c)),
        ],
      );
    },
  );

  Widget _tile(BuildContext context, Category c) {
    final scheme = Theme.of(context).colorScheme;
    final selected = c == value;
    final yellow = Tones.of(context).holster;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? yellow.withValues(alpha: 0.22) : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: selected ? yellow : scheme.outlineVariant,
            width: selected ? 3 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onChanged(c),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
            child: Column(
              children: [
                ItemArt(c, width: 56),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    c.label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
