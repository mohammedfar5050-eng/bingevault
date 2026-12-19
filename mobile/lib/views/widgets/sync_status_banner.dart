import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/network/connectivity_service.dart';
import '../../core/utils/formatters.dart';
import '../../data/sync/sync_service.dart';
import '../../viewmodels/auth_view_model.dart';

/// Custom component: app-wide banner that tells the user, in one line,
/// whether they are offline, how many changes are waiting, or that a sync is
/// in progress. It is placed above every route (see `MaterialApp.builder`) and
/// collapses to nothing when everything is up to date.
class SyncBannerHost extends StatelessWidget {
  const SyncBannerHost({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  static (IconData, String, Color)? _content(BuildContext context) {
    final net = context.watch<ConnectivityService>();
    final sync = context.watch<SyncService>();
    final auth = context.watch<AuthViewModel>();
    final pending = sync.pendingCount;
    if (auth.status != AuthStatus.signedIn) return null; // guests are always local
    if (!net.isOnline) {
      return (
        Icons.cloud_off_rounded,
        pending > 0
            ? '${net.status.label} · $pending change${pending == 1 ? '' : 's'} saved on device'
            : '${net.status.label} · showing saved data',
        const Color(0xFF495057),
      );
    }
    if (sync.phase == SyncPhase.syncing) return (Icons.sync_rounded, 'Syncing…', const Color(0xFF5B3FD9));
    if (sync.phase == SyncPhase.error) {
      return (Icons.error_outline_rounded, sync.lastError ?? 'Sync failed', const Color(0xFFC92A2A));
    }
    if (pending > 0) {
      return (Icons.cloud_upload_rounded, '$pending change${pending == 1 ? '' : 's'} waiting to sync', const Color(0xFFE67700));
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final content = _content(context);
    final syncing = context.select<SyncService, bool>((s) => s.phase == SyncPhase.syncing);
    return Column(children: [
      AnimatedSize(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        child: content == null
            ? const SizedBox(width: double.infinity)
            : Material(
                color: content.$3,
                child: InkWell(
                  onTap: onTap,
                  child: SafeArea(
                    bottom: false,
                    child: Semantics(
                      liveRegion: true,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(children: [
                          _Spin(spinning: syncing, child: Icon(content.$1, color: Colors.white, size: 18)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(content.$2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: Colors.white70, size: 18),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
      ),
      // The banner already consumed the status-bar inset.
      Expanded(child: MediaQuery.removePadding(context: context, removeTop: content != null, child: child)),
    ]);
  }
}

/// Compact cloud icon for app bars showing the same state.
class SyncBadge extends StatelessWidget {
  const SyncBadge({super.key, this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final net = context.watch<ConnectivityService>();
    final sync = context.watch<SyncService>();
    final auth = context.watch<AuthViewModel>();
    final pending = sync.pendingCount;
    final IconData icon;
    final String tip;
    if (auth.isGuest) {
      icon = Icons.phone_android_rounded;
      tip = 'Guest mode – data stays on this device';
    } else if (!net.isOnline) {
      icon = Icons.cloud_off_rounded;
      tip = net.status.label;
    } else if (pending > 0) {
      icon = Icons.cloud_upload_rounded;
      tip = '$pending pending';
    } else {
      icon = Icons.cloud_done_rounded;
      tip = 'Synced ${Fmt.timeAgo(sync.lastSyncAt)}';
    }
    return IconButton(
      tooltip: tip,
      onPressed: onPressed,
      icon: Badge(
        isLabelVisible: pending > 0 && !auth.isGuest,
        label: Text('$pending'),
        child: _Spin(spinning: sync.phase == SyncPhase.syncing, child: Icon(icon)),
      ),
    );
  }
}

class _Spin extends StatefulWidget {
  const _Spin({required this.spinning, required this.child});
  final bool spinning;
  final Widget child;

  @override
  State<_Spin> createState() => _SpinState();
}

class _SpinState extends State<_Spin> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 1));

  @override
  void initState() {
    super.initState();
    if (widget.spinning) _c.repeat();
  }

  @override
  void didUpdateWidget(_Spin old) {
    super.didUpdateWidget(old);
    if (widget.spinning && !_c.isAnimating) _c.repeat();
    if (!widget.spinning && _c.isAnimating) _c.reset();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(turns: _c, child: widget.child);
}
