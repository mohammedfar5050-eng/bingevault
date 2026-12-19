import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../data/models/watch_session.dart';
import '../../viewmodels/log_view_model.dart';
import '../widgets/common.dart';
import '../widgets/mood_picker.dart';

/// Create / edit / delete a watch session. Logging episodes automatically
/// advances the title's progress (and completes it on the last episode).
class SessionFormScreen extends StatefulWidget {
  const SessionFormScreen({super.key, this.existing, this.initialTitleId});
  final WatchSession? existing;
  final String? initialTitleId;

  @override
  State<SessionFormScreen> createState() => _SessionFormScreenState();
}

class _SessionFormScreenState extends State<SessionFormScreen> {
  final _form = GlobalKey<FormState>();
  String? _titleId;
  late final TextEditingController _episodes, _minutes, _note;
  late DateTime _date;
  Mood? _mood;
  bool _minutesEdited = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleId = e?.titleId ?? widget.initialTitleId;
    _episodes = TextEditingController(text: '${e?.episodes ?? 1}');
    _minutes = TextEditingController(text: e == null ? '' : '${e.minutes}');
    _note = TextEditingController(text: e?.note ?? '');
    final now = DateTime.now();
    _date = e?.watchedOn ?? DateTime(now.year, now.month, now.day);
    _mood = e?.mood;
    _minutesEdited = e != null;
    WidgetsBinding.instance.addPostFrameCallback((_) => _suggestMinutes());
  }

  @override
  void dispose() {
    _episodes.dispose();
    _minutes.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Pre-fills minutes = episodes × runtime until the user types their own value.
  void _suggestMinutes() {
    if (_minutesEdited || _titleId == null || !mounted) return;
    final t = context.read<LogViewModel>().titleFor(_titleId!);
    final eps = int.tryParse(_episodes.text) ?? 0;
    if (t != null && eps > 0) _minutes.text = '${(eps * t.episodeRuntime).clamp(1, 1440)}';
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final session = WatchSession(
      id: widget.existing?.id ?? const Uuid().v4(),
      titleId: _titleId!,
      watchedOn: _date,
      episodes: int.parse(_episodes.text),
      minutes: int.parse(_minutes.text),
      mood: _mood,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      version: widget.existing?.version ?? 0,
    );
    await context.read<LogViewModel>().save(session, replacing: widget.existing);
    if (!mounted) return;
    showSnack(context, widget.existing == null ? 'Session logged · progress updated' : 'Session updated');
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(context,
        title: 'Delete this session?', message: 'Its episodes will be taken off the title\'s progress.');
    if (!ok || !mounted) return;
    await context.read<LogViewModel>().delete(widget.existing!.id);
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LogViewModel>();
    final titles = vm.loggableTitles;
    final title = _titleId == null ? null : vm.titleFor(_titleId!);
    final digits = [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)];
    // Episodes still available to log for this title (plus what this entry already counted).
    final maxEpisodes = title == null ? 100 : (title.remainingEpisodes + (widget.existing?.episodes ?? 0)).clamp(0, 100);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Log a session' : 'Edit session'),
        actions: [
          if (widget.existing != null)
            IconButton(tooltip: 'Delete session', icon: const Icon(Icons.delete_outline_rounded), onPressed: _delete),
        ],
      ),
      body: Form(
        key: _form,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
          DropdownButtonFormField<String>(
            initialValue: titles.any((t) => t.id == _titleId) ? _titleId : null,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'What did you watch? *', prefixIcon: Icon(Icons.live_tv_rounded)),
            items: [for (final t in titles) DropdownMenuItem(value: t.id, child: Text(t.name, overflow: TextOverflow.ellipsis))],
            onChanged: widget.existing != null
                ? null
                : (v) => setState(() {
                      _titleId = v;
                      _suggestMinutes();
                    }),
            validator: (v) => v == null ? 'Choose a title' : null,
          ),
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text('Progress ${title.watchedEpisodes}/${title.totalEpisodes} · ${Fmt.minutes(title.episodeRuntime)} per episode',
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
            ),
          const SizedBox(height: 14),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: TextFormField(
                controller: _episodes,
                keyboardType: TextInputType.number,
                inputFormatters: digits,
                decoration: const InputDecoration(labelText: 'Episodes'),
                onChanged: (_) => _suggestMinutes(),
                validator: (v) => Validators.intInRange(v, min: 0, max: maxEpisodes, field: 'Episodes'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _minutes,
                keyboardType: TextInputType.number,
                inputFormatters: digits,
                decoration: const InputDecoration(labelText: 'Minutes *'),
                onChanged: (_) => _minutesEdited = true,
                validator: (v) => Validators.intInRange(v, min: 1, max: 1440, field: 'Minutes'),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_rounded),
            title: const Text('Date'),
            subtitle: Text(Fmt.longDate(_date)),
            trailing: const Icon(Icons.edit_calendar_rounded),
            onTap: _pickDate,
          ),
          const SizedBox(height: 8),
          Text('How did it feel?', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          MoodPicker(value: _mood, onChanged: (m) => setState(() => _mood = m)),
          const SizedBox(height: 16),
          TextFormField(
            controller: _note,
            maxLines: 2,
            maxLength: 500,
            decoration: const InputDecoration(labelText: 'Note', hintText: 'That cliffhanger…'),
            validator: (v) => Validators.optionalText(v, max: 500),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(onPressed: _save, icon: const Icon(Icons.check_rounded), label: const Text('Save session')),
        ]),
      ),
    );
  }
}
