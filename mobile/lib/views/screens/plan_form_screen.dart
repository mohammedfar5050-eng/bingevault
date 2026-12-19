import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/binge_plan.dart';
import '../../viewmodels/planner_view_model.dart';
import '../widgets/binge_calendar_strip.dart';
import '../widgets/common.dart';
import '../widgets/weekday_selector.dart';

/// Create / edit / delete a binge plan with a live finish-date preview.
class PlanFormScreen extends StatefulWidget {
  const PlanFormScreen({super.key, this.existing, this.initialTitleId});
  final BingePlan? existing;
  final String? initialTitleId;

  @override
  State<PlanFormScreen> createState() => _PlanFormScreenState();
}

class _PlanFormScreenState extends State<PlanFormScreen> {
  final _form = GlobalKey<FormState>();
  String? _titleId;
  late double _minutes;
  late int _mask;
  late DateTime _start;
  late bool _active;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleId = e?.titleId ?? widget.initialTitleId;
    _minutes = (e?.minutesPerDay ?? 90).toDouble();
    _mask = e?.daysMask ?? 0x60;
    final now = DateTime.now();
    _start = e?.startDate ?? DateTime(now.year, now.month, now.day);
    _active = e?.active ?? true;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) setState(() => _start = picked);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_mask == 0) {
      showSnack(context, 'Pick at least one day of the week', error: true);
      return;
    }
    final vm = context.read<PlannerViewModel>();
    await vm.save(BingePlan(
      id: widget.existing?.id ?? const Uuid().v4(),
      titleId: _titleId!,
      startDate: _start,
      minutesPerDay: _minutes.round(),
      daysMask: _mask,
      active: _active,
      version: widget.existing?.version ?? 0,
    ));
    if (!mounted) return;
    showSnack(context, widget.existing == null ? 'Binge plan created' : 'Binge plan updated');
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(context, title: 'Delete this plan?', message: 'Your title and watch log are not affected.');
    if (!ok || !mounted) return;
    await context.read<PlannerViewModel>().delete(widget.existing!.id);
    if (!mounted) return;
    showSnack(context, 'Binge plan deleted');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PlannerViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final titles = vm.plannableTitles(including: widget.existing?.titleId);
    final title = _titleId == null ? null : vm.titleFor(_titleId!);
    final preview = title == null ? null : vm.preview(title, minutesPerDay: _minutes.round(), daysMask: _mask, start: _start);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'New binge plan' : 'Edit binge plan'),
        actions: [
          if (widget.existing != null)
            IconButton(tooltip: 'Delete plan', icon: const Icon(Icons.delete_outline_rounded), onPressed: _delete),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
          DropdownButtonFormField<String>(
            initialValue: titles.any((t) => t.id == _titleId) ? _titleId : null,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Title to binge *', prefixIcon: Icon(Icons.live_tv_rounded)),
            items: [for (final t in titles) DropdownMenuItem(value: t.id, child: Text(t.name, overflow: TextOverflow.ellipsis))],
            onChanged: widget.existing != null ? null : (v) => setState(() => _titleId = v),
            validator: (v) => v == null ? 'Choose a title' : null,
          ),
          const SizedBox(height: 20),
          Text('Viewing time per day', style: Theme.of(context).textTheme.labelLarge),
          Row(children: [
            Expanded(
              child: Slider(
                value: _minutes,
                min: 10,
                max: 360,
                divisions: 70,
                label: Fmt.minutes(_minutes.round()),
                onChanged: (v) => setState(() => _minutes = v),
              ),
            ),
            SizedBox(
              width: 70,
              child: Text(Fmt.minutes(_minutes.round()),
                  textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ]),
          const SizedBox(height: 12),
          Text('Binge days', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          WeekdaySelector(mask: _mask, onChanged: (m) => setState(() => _mask = m)),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.today_rounded),
            title: const Text('Start date'),
            subtitle: Text(Fmt.longDate(_start)),
            trailing: const Icon(Icons.edit_calendar_rounded),
            onTap: _pickDate,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Plan active'),
            subtitle: const Text('Paused plans are hidden from Home'),
            value: _active,
            onChanged: (v) => setState(() => _active = v),
          ),
          const SizedBox(height: 8),
          if (preview != null && title != null)
            Card(
              color: scheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    preview.finishDate == null
                        ? '${title.name} is already finished'
                        : 'You will finish ${title.name} on ${Fmt.longDate(preview.finishDate!)}',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: scheme.onPrimaryContainer),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${preview.sessionsNeeded} sessions · '
                    '${preview.episodesPerSession >= 1 ? '${preview.episodesPerSession} episode(s) each' : 'splits episodes across days'} · '
                    '${Fmt.minutes(preview.remainingMinutes)} remaining',
                    style: TextStyle(color: scheme.onPrimaryContainer),
                  ),
                  if (_mask != 0 && preview.finishDate != null) ...[
                    const SizedBox(height: 12),
                    BingeCalendarStrip(projection: preview),
                  ],
                ]),
              ),
            ),
          const SizedBox(height: 20),
          FilledButton.icon(onPressed: _save, icon: const Icon(Icons.check_rounded), label: const Text('Save plan')),
        ]),
      ),
    );
  }
}
