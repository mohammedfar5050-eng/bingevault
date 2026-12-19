import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/vault_title.dart';

/// Presentation mapping for model enums (keeps colours/icons out of the model layer).
extension WatchStatusStyle on WatchStatus {
  Color get color => switch (this) {
        WatchStatus.planned => AppColors.planned,
        WatchStatus.watching => AppColors.violet,
        WatchStatus.completed => AppColors.success,
        WatchStatus.dropped => AppColors.danger,
      };

  IconData get icon => switch (this) {
        WatchStatus.planned => Icons.bookmark_add_rounded,
        WatchStatus.watching => Icons.play_circle_fill_rounded,
        WatchStatus.completed => Icons.check_circle_rounded,
        WatchStatus.dropped => Icons.cancel_rounded,
      };
}

extension TitleKindStyle on TitleKind {
  IconData get icon => this == TitleKind.series ? Icons.live_tv_rounded : Icons.movie_rounded;
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key, this.dense = false});
  final WatchStatus status;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final c = status.color;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10, vertical: dense ? 3 : 5),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(status.icon, size: dense ? 12 : 14, color: c),
        const SizedBox(width: 4),
        Text(status.label,
            style: TextStyle(color: c, fontWeight: FontWeight.w600, fontSize: dense ? 11 : 12)),
      ]),
    );
  }
}
