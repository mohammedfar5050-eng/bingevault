import 'package:flutter/foundation.dart';

import '../data/models/vault_title.dart';
import '../data/repositories/vault_repository.dart';

enum VaultSort {
  recent('Recently updated'),
  name('Name A–Z'),
  progress('Progress'),
  rating('Rating');

  const VaultSort(this.label);
  final String label;
}

/// State for the Vault list (search, filter, sort) and title CRUD actions.
class VaultViewModel extends ChangeNotifier {
  VaultViewModel(this._repo) {
    _repo.addListener(notifyListeners);
  }

  final VaultRepository _repo;

  String query = '';
  WatchStatus? statusFilter;
  VaultSort sort = VaultSort.recent;

  List<VaultTitle> get all => _repo.titles();

  List<VaultTitle> get titles {
    final q = query.trim().toLowerCase();
    final list = all.where((t) {
      if (statusFilter != null && t.status != statusFilter) return false;
      if (q.isEmpty) return true;
      return t.name.toLowerCase().contains(q) ||
          (t.platform ?? '').toLowerCase().contains(q) ||
          (t.genres ?? '').toLowerCase().contains(q);
    }).toList();
    switch (sort) {
      case VaultSort.recent:
        break; // repository already returns newest first
      case VaultSort.name:
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      case VaultSort.progress:
        list.sort((a, b) => b.progress.compareTo(a.progress));
      case VaultSort.rating:
        list.sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    }
    return list;
  }

  int countFor(WatchStatus? s) => s == null ? all.length : all.where((t) => t.status == s).length;

  VaultTitle? byId(String id) => _repo.title(id);

  void setQuery(String value) {
    query = value;
    notifyListeners();
  }

  void setStatusFilter(WatchStatus? value) {
    statusFilter = value;
    notifyListeners();
  }

  void setSort(VaultSort value) {
    sort = value;
    notifyListeners();
  }

  bool nameExists(String name, {String? exceptId}) =>
      all.any((t) => t.id != exceptId && t.name.trim().toLowerCase() == name.trim().toLowerCase());

  Future<void> save(VaultTitle title) => _repo.saveTitle(title);
  Future<void> delete(String id) => _repo.deleteTitle(id);

  Future<void> stepEpisodes(VaultTitle t, int delta) => _repo.saveTitle(t.withProgress(t.watchedEpisodes + delta));
  Future<void> rate(VaultTitle t, int rating) => _repo.saveTitle(t.copyWith(rating: () => rating));
  Future<void> setStatus(VaultTitle t, WatchStatus status) {
    final next = switch (status) {
      WatchStatus.completed => t.copyWith(status: status, watchedEpisodes: t.totalEpisodes),
      _ => t.copyWith(status: status),
    };
    return _repo.saveTitle(next);
  }

  @override
  void dispose() {
    _repo.removeListener(notifyListeners);
    super.dispose();
  }
}
