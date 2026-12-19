/// Where a locally stored record stands relative to the server.
///
/// The `_sync` field on every local record acts as the outbox: anything not
/// [synced] is pushed by the sync engine with the matching HTTP method.
enum SyncState {
  synced, // identical to the server copy
  pendingCreate, // created offline   -> POST
  pendingUpdate, // edited offline    -> PUT (with base version)
  pendingDelete; // deleted offline   -> DELETE (hidden from the UI meanwhile)

  static SyncState parse(Object? value) =>
      SyncState.values.firstWhere((s) => s.name == value, orElse: () => SyncState.synced);
}

/// Keys used only on the device; never sent to the API.
class LocalKeys {
  LocalKeys._();
  static const sync = '_sync';
  static const localUpdatedAt = '_local_updated_at';
  static const syncError = '_sync_error';
}
