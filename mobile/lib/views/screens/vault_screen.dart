import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models/vault_title.dart';
import '../../data/sync/sync_service.dart';
import '../../viewmodels/vault_view_model.dart';
import '../widgets/common.dart';
import '../widgets/status_style.dart';
import '../widgets/title_card.dart';
import 'shared_app_bar.dart';
import 'title_detail_screen.dart';
import 'title_form_screen.dart';

/// Vault tab: searchable, filterable list of every title (Read in CRUD).
class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key});
  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<VaultViewModel>();
    final titles = vm.titles;
    return Scaffold(
      appBar: TabAppBar(title: 'My Vault', actions: [
        PopupMenuButton<VaultSort>(
          tooltip: 'Sort',
          icon: const Icon(Icons.sort_rounded),
          initialValue: vm.sort,
          onSelected: vm.setSort,
          itemBuilder: (_) => [for (final s in VaultSort.values) PopupMenuItem(value: s, child: Text(s.label))],
        ),
      ]),
      floatingActionButton: FloatingActionButton(
        heroTag: 'vault-fab',
        tooltip: 'Add title',
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TitleFormScreen())),
        child: const Icon(Icons.add_rounded),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            controller: _search,
            onChanged: vm.setQuery,
            decoration: InputDecoration(
              hintText: 'Search by title, platform or genre',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: vm.query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _search.clear();
                        vm.setQuery('');
                      },
                    ),
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _FilterChip(label: 'All', count: vm.countFor(null), selected: vm.statusFilter == null, onTap: () => vm.setStatusFilter(null)),
              for (final s in WatchStatus.values)
                _FilterChip(
                  label: s.label,
                  count: vm.countFor(s),
                  color: s.color,
                  selected: vm.statusFilter == s,
                  onTap: () => vm.setStatusFilter(vm.statusFilter == s ? null : s),
                ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => context.read<SyncService>().sync(),
            child: titles.isEmpty
                ? ListView(children: [
                    const SizedBox(height: 40),
                    vm.all.isEmpty
                        ? EmptyState(
                            icon: Icons.video_library_rounded,
                            title: 'Your vault is empty',
                            message: 'Add a series or film you want to watch, or find one in Discover.',
                            action: 'Add a title',
                            onAction: () =>
                                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TitleFormScreen())),
                          )
                        : const EmptyState(
                            icon: Icons.search_off_rounded,
                            title: 'No matches',
                            message: 'Try another search or filter.'),
                  ])
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: titles.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final t = titles[i];
                      return Dismissible(
                        key: ValueKey(t.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.error, borderRadius: BorderRadius.circular(20)),
                          child: const Icon(Icons.delete_rounded, color: Colors.white),
                        ),
                        confirmDismiss: (_) => confirmDialog(context,
                            title: 'Delete "${t.name}"?',
                            message: 'Its watch log and binge plan will be deleted too.'),
                        onDismissed: (_) {
                          vm.delete(t.id);
                          showSnack(context, '"${t.name}" deleted');
                        },
                        child: TitleCard(
                          title: t,
                          onTap: () => Navigator.of(context)
                              .push(MaterialPageRoute(builder: (_) => TitleDetailScreen(titleId: t.id))),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ]),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.count, required this.selected, required this.onTap, this.color});
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: FilterChip(
          label: Text('$label  $count'),
          selected: selected,
          onSelected: (_) => onTap(),
          avatar: color == null ? null : CircleAvatar(backgroundColor: color, radius: 5),
          showCheckmark: false,
        ),
      );
}
