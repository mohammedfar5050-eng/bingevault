import 'package:material_ui/material_ui.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/sync_state.dart';
import '../../data/models/vault_title.dart';
import 'common.dart';
import 'poster_image.dart';
import 'progress_ring.dart';
import 'status_style.dart';

/// List row for a vault title: poster, name, platform, status, progress ring.
class TitleCard extends StatelessWidget {
  const TitleCard({super.key, required this.title, this.onTap, this.trailing});
  final VaultTitle title;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = title;
    final scheme = Theme.of(context).colorScheme;
    final subtitle = [
      t.kind.label,
      if (t.platform != null && t.platform!.isNotEmpty) t.platform!,
      if (t.kind == TitleKind.series) '${t.watchedEpisodes}/${t.totalEpisodes} eps',
      if (!t.isFinished) '${Fmt.minutes(t.remainingMinutes)} left',
    ].join(' · ');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Hero(tag: 'poster-${t.id}', child: PosterImage(url: t.posterUrl, title: t.name, width: 52)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(
                    child: Text(t.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  if (t.syncState != SyncState.synced) ...[const SizedBox(width: 6), const PendingDot()],
                ]),
                const SizedBox(height: 3),
                Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
                const SizedBox(height: 8),
                Row(children: [
                  StatusChip(t.status, dense: true),
                  if (t.rating != null) ...[
                    const SizedBox(width: 8),
                    const Icon(Icons.star_rounded, size: 16, color: Color(0xFFFFB547)),
                    Text(' ${t.rating}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  ],
                ]),
              ]),
            ),
            const SizedBox(width: 8),
            trailing ?? ProgressRing(progress: t.progress, size: 50, strokeWidth: 5, semanticsLabel: '${t.name} progress'),
          ]),
        ),
      ),
    );
  }
}
