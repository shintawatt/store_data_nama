import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repository/note.dart';
import '../model/note.dart';

final noteRepositoryProvider = Provider<NoteRepository>((ref) {
  return NoteRepository();
});

class NoteAsyncNotifier extends AsyncNotifier<List<Note>> {
  @override
  Future<List<Note>> build() async {
    final repository = ref.read(noteRepositoryProvider);
    return repository.fetchNotes();
  }

  // Jalankan operasi tulis lalu muat ulang daftar catatan agar state tetap sinkron dengan DB.
  Future<void> _persist(
    Future<void> Function(NoteRepository repository) action,
  ) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(noteRepositoryProvider);
      await action(repository);
      return repository.fetchNotes();
    });
  }

  Future<void> create({
    required String title,
    required String body,
  }) async {
    final note = Note(
      title: title.trim(),
      body: body.trim(),
      updatedAt: DateTime.now(),
      dirty: true,
    );
    await _persist((repo) => repo.addNote(note));
  }

  Future<void> updateNote(Note note) async {
    final updated = note.copyWith(
      title: note.title.trim(),
      body: note.body.trim(),
      updatedAt: DateTime.now(),
      dirty: true,
    );
    await _persist((repo) => repo.updateNote(updated));
  }

  Future<void> delete(int id) async {
    await _persist((repo) => repo.deleteNote(id));
  }

  Future<void> markAllSync() async {
    await _persist((repo) => repo.markAllSync());
  }
}

final noteAsyncProvider = AsyncNotifierProvider<NoteAsyncNotifier, List<Note>>(
  NoteAsyncNotifier.new,
  retry: (_, __) => null,
);
