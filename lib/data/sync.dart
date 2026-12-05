import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'repository/note.dart';

class ForceOfflineNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setOffline(bool value) => state = value;

  void toggle() => state = !state;
}

final forceOfflineProvider = NotifierProvider<ForceOfflineNotifier, bool>(
  ForceOfflineNotifier.new,
);

class SyncResult {
  final bool success;
  final int syncedCount;
  final String message;

  const SyncResult({
    required this.success,
    required this.syncedCount,
    required this.message,
  });
}

/// Simulasi sinkronisasi catatan lokal ke server tanpa mencampur logika jaringan ke repository.
Future<SyncResult> syncNotes({
  required NoteRepository repository,
  required bool forceOffline,
}) async {
  if (forceOffline) {
    return const SyncResult(
      success: false,
      syncedCount: 0,
      message: 'Tidak ada koneksi (Mode Offline aktif). Sinkronisasi ditunda.',
    );
  }

  final dirtyCount = await repository.countDirty();
  if (dirtyCount == 0) {
    return const SyncResult(
      success: true,
      syncedCount: 0,
      message: 'Semua catatan sudah tersinkron.',
    );
  }

  // Simulasi latensi pengiriman data ke server.
  await Future<void>.delayed(const Duration(milliseconds: 500));
  await repository.markAllSync();

  return SyncResult(
    success: true,
    syncedCount: dirtyCount,
    message: '$dirtyCount catatan berhasil disinkronkan.',
  );
}
