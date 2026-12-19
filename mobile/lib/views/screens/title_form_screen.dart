import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/validators.dart';
import '../../data/models/sync_state.dart';
import '../../data/models/tv_show.dart';
import '../../data/models/vault_title.dart';
import '../../viewmodels/vault_view_model.dart';
import '../widgets/common.dart';
import '../widgets/poster_image.dart';
import '../widgets/rating_bar.dart';
import '../widgets/status_style.dart';

/// Create / edit a title (the C and U of CRUD) with full input validation.
/// Can be pre-filled from a TVmaze show picked in Discover.
class TitleFormScreen extends StatefulWidget {
  const TitleFormScreen({super.key, this.existing, this.prefill});
  final VaultTitle? existing;
  final TvShow? prefill;

  @override
  State<TitleFormScreen> createState() => _TitleFormScreenState();
}

class _TitleFormScreenState extends State<TitleFormScreen> {
  static const _platforms = ['Netflix', 'Prime Video', 'Disney+', 'Max', 'Apple TV+', 'YouTube', 'Crunchyroll'];

  final _form = GlobalKey<FormState>();
  late final TextEditingController _name, _total, _watched, _runtime, _platform, _genres, _notes;
  late TitleKind _kind;
  late WatchStatus _status;
  int? _rating;
  String? _posterUrl;
  int? _tvmazeId;
  bool _dirty = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final p = widget.prefill;
    _name = TextEditingController(text: e?.name ?? p?.name ?? '');
    _total = TextEditingController(text: '${e?.totalEpisodes ?? p?.episodeCount ?? ''}');
    _watched = TextEditingController(text: '${e?.watchedEpisodes ?? 0}');
    _runtime = TextEditingController(text: '${e?.episodeRuntime ?? p?.runtime ?? ''}');
    _platform = TextEditingController(text: e?.platform ?? p?.network ?? '');
    _genres = TextEditingController(text: e?.genres ?? p?.genres.join(', ') ?? '');
    _notes = TextEditingController(text: e?.notes ?? '');
    _kind = e?.kind ?? TitleKind.series;
    _status = e?.status ?? WatchStatus.planned;
    _rating = e?.rating;
    _posterUrl = e?.posterUrl ?? p?.imageUrl;
    _tvmazeId = e?.tvmazeId ?? p?.id;
    for (final c in [_name, _total, _watched, _runtime, _platform, _genres, _notes]) {
      c.addListener(() => _dirty = true);
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _total, _watched, _runtime, _platform, _genres, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) {
      showSnack(context, 'Please fix the highlighted fields', error: true);
      return;
    }
    final vm = context.read<VaultViewModel>();
    final total = _kind == TitleKind.movie ? 1 : int.parse(_total.text.trim());
    var watched = int.parse(_watched.text.trim()).clamp(0, total);
    var status = _status;
    if (status == WatchStatus.completed) watched = total; // completed means everything watched
    if (watched == total && status != WatchStatus.dropped) status = WatchStatus.completed;

    final e = widget.existing;
    final title = VaultTitle(
      id: e?.id ?? const Uuid().v4(),
      tvmazeId: _tvmazeId,
      name: _name.text.trim(),
      kind: _kind,
      status: status,
      totalEpisodes: total,
      watchedEpisodes: watched,
      episodeRuntime: int.parse(_runtime.text.trim()),
      rating: _rating,
      platform: _opt(_platform),
      genres: _opt(_genres),
      posterUrl: _posterUrl,
      notes: _opt(_notes),
      version: e?.version ?? 0,
      createdAt: e?.createdAt,
      syncState: e?.syncState ?? SyncState.pendingCreate,
    );
    await vm.save(title);
    if (!mounted) return;
    showSnack(context, _isEdit ? 'Changes saved' : '"${title.name}" added to your vault');
    Navigator.of(context).pop(title);
  }

  Future<bool> _confirmDiscard() async {
    if (!_dirty) return true;
    return confirmDialog(context,
        title: 'Discard changes?', message: 'Your edits have not been saved.', confirm: 'Discard');
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.read<VaultViewModel>();
    final scheme = Theme.of(context).colorScheme;
    final digits = [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _confirmDiscard()) navigator.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEdit ? 'Edit title' : 'Add to vault'),
          actions: [TextButton(onPressed: _save, child: const Text('Save'))],
        ),
        body: Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
            if (_posterUrl != null || widget.prefill != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(children: [
                  PosterImage(url: _posterUrl, title: _name.text, width: 56),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _tvmazeId != null ? 'Details imported from TVmaze – adjust anything you like.' : 'Poster',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ]),
              ),
            SegmentedButton<TitleKind>(
              segments: [
                for (final k in TitleKind.values) ButtonSegment(value: k, label: Text(k.label), icon: Icon(k.icon)),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() {
                _kind = s.first;
                _dirty = true;
                if (_kind == TitleKind.movie) _total.text = '1';
              }),
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('title-name'),
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Title *', prefixIcon: Icon(Icons.title_rounded)),
              validator: (v) {
                final basic = Validators.requiredText(v, field: 'Title');
                if (basic != null) return basic;
                if (vm.nameExists(v!, exceptId: widget.existing?.id)) return 'This title is already in your vault';
                return null;
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<WatchStatus>(
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Status', prefixIcon: Icon(Icons.flag_rounded)),
              items: [
                for (final s in WatchStatus.values)
                  DropdownMenuItem(
                      value: s, child: Row(children: [Icon(s.icon, color: s.color, size: 18), const SizedBox(width: 8), Text(s.label)])),
              ],
              onChanged: (s) => setState(() {
                _status = s!;
                _dirty = true;
                if (s == WatchStatus.completed) _watched.text = _kind == TitleKind.movie ? '1' : _total.text;
              }),
            ),
            const SizedBox(height: 14),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (_kind == TitleKind.series) ...[
                Expanded(
                  child: TextFormField(
                    key: const Key('title-total'),
                    controller: _total,
                    keyboardType: TextInputType.number,
                    inputFormatters: digits,
                    decoration: const InputDecoration(labelText: 'Episodes *'),
                    validator: (v) => Validators.intInRange(v, min: 1, max: 5000, field: 'Episodes'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    key: const Key('title-watched'),
                    controller: _watched,
                    keyboardType: TextInputType.number,
                    inputFormatters: digits,
                    decoration: const InputDecoration(labelText: 'Watched'),
                    validator: (v) => Validators.watchedEpisodes(v, _total.text),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: TextFormField(
                  key: const Key('title-runtime'),
                  controller: _runtime,
                  keyboardType: TextInputType.number,
                  inputFormatters: digits,
                  decoration: InputDecoration(labelText: _kind == TitleKind.movie ? 'Length (min) *' : 'Min/ep *'),
                  validator: (v) => Validators.intInRange(v, min: 1, max: 600, field: 'Runtime'),
                ),
              ),
            ]),
            const SizedBox(height: 14),
            TextFormField(
              controller: _platform,
              decoration: const InputDecoration(labelText: 'Where to watch', prefixIcon: Icon(Icons.tv_rounded)),
              validator: (v) => Validators.optionalText(v, max: 40),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 4, children: [
              for (final p in _platforms)
                ChoiceChip(
                  label: Text(p),
                  selected: _platform.text == p,
                  onSelected: (_) => setState(() => _platform.text = p),
                ),
            ]),
            const SizedBox(height: 14),
            TextFormField(
              controller: _genres,
              decoration: const InputDecoration(
                  labelText: 'Genres', hintText: 'Drama, Mystery', prefixIcon: Icon(Icons.category_rounded)),
              validator: (v) => Validators.optionalText(v, max: 200),
            ),
            const SizedBox(height: 18),
            Text('Your rating', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 6),
            RatingBar(value: _rating, size: 36, onChanged: (r) => setState(() {
                  _rating = r;
                  _dirty = true;
                })),
            const SizedBox(height: 18),
            TextFormField(
              controller: _notes,
              maxLines: 3,
              maxLength: 1000,
              decoration: const InputDecoration(labelText: 'Notes', hintText: 'Who recommended it, where you stopped…'),
              validator: (v) => Validators.optionalText(v, max: 1000),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              key: const Key('title-save'),
              onPressed: _save,
              icon: const Icon(Icons.check_rounded),
              label: Text(_isEdit ? 'Save changes' : 'Add to vault'),
            ),
          ]),
        ),
      ),
    );
  }
}
