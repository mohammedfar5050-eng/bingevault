import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/tv_show.dart';
import '../../viewmodels/discover_view_model.dart';
import '../widgets/common.dart';
import '../widgets/poster_image.dart';
import 'shared_app_bar.dart';
import 'title_detail_screen.dart';
import 'title_form_screen.dart';

/// Discover tab: search TVmaze and add shows to the vault.
/// Results are cached, so earlier searches still work offline.
class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});
  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _runQuery(String q) {
    _search.text = q;
    context.read<DiscoverViewModel>().search(q);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DiscoverViewModel>();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: const TabAppBar(title: 'Discover'),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            key: const Key('discover-search'),
            controller: _search,
            textInputAction: TextInputAction.search,
            onChanged: vm.onQueryChanged,
            onSubmitted: vm.search,
            decoration: InputDecoration(
              hintText: 'Search any series…',
              prefixIcon: const Icon(Icons.travel_explore_rounded),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _search.clear();
                        vm.onQueryChanged('');
                      }),
            ),
          ),
        ),
        if (vm.fromCache && vm.state == DiscoverState.loaded)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: scheme.secondaryContainer, borderRadius: BorderRadius.circular(12)),
            child: Text('Saved results from ${Fmt.timeAgo(vm.cachedAt)} – available offline',
                style: TextStyle(color: scheme.onSecondaryContainer, fontSize: 13)),
          ),
        Expanded(child: _body(context, vm)),
      ]),
    );
  }

  Widget _body(BuildContext context, DiscoverViewModel vm) {
    switch (vm.state) {
      case DiscoverState.loading:
        return const Center(child: CircularProgressIndicator());
      case DiscoverState.error:
        return ErrorPanel(message: vm.error ?? 'Search failed', onRetry: () => vm.search(vm.query));
      case DiscoverState.loaded:
        if (vm.results.isEmpty) {
          return EmptyState(icon: Icons.search_off_rounded, title: 'No shows found', message: 'Nothing matched "${vm.query}".');
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: vm.results.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) => _ShowTile(show: vm.results[i]),
        );
      case DiscoverState.idle:
        return ListView(padding: const EdgeInsets.all(16), children: [
          Text('Find something to binge', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('Powered by the TVmaze database. Pick a show to import its episodes and runtime.',
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          const SizedBox(height: 16),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final s in DiscoverViewModel.suggestions) ActionChip(label: Text(s), onPressed: () => _runQuery(s)),
          ]),
          if (vm.recentQueries.isNotEmpty) ...[
            const SectionHeader('Recent searches (work offline)'),
            for (final q in vm.recentQueries)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.history_rounded),
                title: Text(q),
                onTap: () => _runQuery(q),
              ),
          ],
        ]);
    }
  }
}

class _ShowTile extends StatelessWidget {
  const _ShowTile({required this.show});
  final TvShow show;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DiscoverViewModel>();
    final existing = vm.inVault(show);
    final scheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openSheet(context, show),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            PosterImage(url: show.imageUrl, title: show.name, width: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(show.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 2),
                Text([if (show.year != null) show.year!, if (show.network != null) show.network!].join(' · '),
                    style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
                const SizedBox(height: 4),
                Text(show.genres.take(3).join(', '), style: TextStyle(color: scheme.primary, fontSize: 12)),
              ]),
            ),
            if (show.rating != null)
              Column(children: [
                const Icon(Icons.star_rounded, color: Color(0xFFFFB547)),
                Text(show.rating!.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
            const SizedBox(width: 4),
            Icon(existing != null ? Icons.check_circle_rounded : Icons.add_circle_outline_rounded,
                color: existing != null ? const Color(0xFF2F9E44) : scheme.primary),
          ]),
        ),
      ),
    );
  }

  static void _openSheet(BuildContext context, TvShow show) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => ChangeNotifierProvider.value(
          value: context.read<DiscoverViewModel>(),
          child: _ShowSheet(show: show),
        ),
      );
}

/// Bottom sheet that loads full details (episode count) before importing.
class _ShowSheet extends StatelessWidget {
  const _ShowSheet({required this.show});
  final TvShow show;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<DiscoverViewModel>();
    final existing = vm.inVault(show);
    final scheme = Theme.of(context).colorScheme;
    return FutureBuilder<TvShow>(
      future: vm.details(show),
      initialData: show,
      builder: (context, snap) {
        final s = snap.data ?? show;
        final loading = snap.connectionState != ConnectionState.done;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.92,
          builder: (context, controller) => ListView(controller: controller, padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              PosterImage(url: s.imageUrl, title: s.name, width: 96),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.name, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text([if (s.year != null) s.year!, if (s.network != null) s.network!, if (s.status != null) s.status!].join(' · '),
                      style: TextStyle(color: scheme.onSurfaceVariant)),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 6, children: [
                    _Fact(icon: Icons.format_list_numbered_rounded, text: loading ? '…' : '${s.episodeCount ?? '?'} episodes'),
                    _Fact(icon: Icons.timer_outlined, text: s.runtime == null ? '? min' : '${s.runtime} min'),
                    if (s.episodeCount != null && s.runtime != null)
                      _Fact(icon: Icons.hourglass_bottom_rounded, text: Fmt.minutes(s.episodeCount! * s.runtime!)),
                  ]),
                ]),
              ),
            ]),
            const SizedBox(height: 16),
            if (s.summary != null && s.summary!.isNotEmpty) Text(s.summary!, style: const TextStyle(height: 1.4)),
            const SizedBox(height: 20),
            if (existing != null)
              FilledButton.tonalIcon(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => TitleDetailScreen(titleId: existing.id)));
                },
                icon: const Icon(Icons.check_circle_rounded),
                label: const Text('Already in your vault – open'),
              )
            else
              FilledButton.icon(
                onPressed: loading
                    ? null
                    : () {
                        Navigator.pop(context);
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => TitleFormScreen(prefill: s)));
                      },
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add to vault'),
              ),
          ]),
        );
      },
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Chip(
        avatar: Icon(icon, size: 16),
        label: Text(text),
        visualDensity: VisualDensity.compact,
      );
}
