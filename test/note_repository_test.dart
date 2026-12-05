import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:store_data_nama/data/repository/note.dart';
import 'package:store_data_nama/model/note.dart';
import 'package:store_data_nama/state/note.dart';

class FakeNoteRepository extends NoteRepository {
  final List<Note> _notes = [];
  int _nextId = 1;
  bool shouldThrow = false;

  @override
  Future<List<Note>> fetchNotes() async {
    if (shouldThrow) {
      throw Exception('Simulasi gagal membaca database');
    }
    return List<Note>.from(_notes);
  }

  @override
  Future<int> addNote(Note note) async {
    if (shouldThrow) {
      throw Exception('Simulasi gagal menambah catatan');
    }
    final id = _nextId++;
    _notes.insert(0, note.copyWith(id: id, dirty: true));
    return id;
  }

  @override
  Future<int> updateNote(Note note) async {
    if (shouldThrow) {
      throw Exception('Simulasi gagal memperbarui catatan');
    }
    final index = _notes.indexWhere((item) => item.id == note.id);
    if (index == -1) return 0;
    _notes[index] = note.copyWith(dirty: true);
    return 1;
  }

  @override
  Future<int> deleteNote(int id) async {
    if (shouldThrow) {
      throw Exception('Simulasi gagal menghapus catatan');
    }
    final before = _notes.length;
    _notes.removeWhere((item) => item.id == id);
    return before - _notes.length;
  }

  @override
  Future<int> countDirty() async {
    if (shouldThrow) {
      throw Exception('Simulasi gagal menghitung catatan dirty');
    }
    return _notes.where((item) => item.dirty).length;
  }

  @override
  Future<int> markAllSync() async {
    if (shouldThrow) {
      throw Exception('Simulasi gagal menandai sinkronisasi');
    }
    var updated = 0;
    for (var i = 0; i < _notes.length; i++) {
      if (_notes[i].dirty) {
        _notes[i] = _notes[i].copyWith(dirty: false);
        updated++;
      }
    }
    return updated;
  }
}

void main() {
  group('Note model & FakeNoteRepository', () {
    test('parsing Note.fromMap aman terhadap nilai null', () {
      final note = Note.fromMap({
        'id': null,
        'title': null,
        'body': null,
        'updated_at': null,
        'dirty': null,
      });

      expect(note.id, isNull);
      expect(note.title, '');
      expect(note.body, '');
      expect(note.updatedAt, isA<DateTime>());
      expect(note.dirty, isFalse);
    });

    test('flag dirty bertahan (true) saat dibuat, diparsing, dan diubah lokal',
        () async {
      final parsed = Note.fromMap({
        'id': 7,
        'title': 'Catatan Offline',
        'body': 'Isi catatan',
        'updated_at': '2026-12-05T10:00:00.000',
        'dirty': 1,
      });
      expect(parsed.dirty, isTrue);

      final repo = FakeNoteRepository();
      final insertedId = await repo.addNote(
        Note(
          title: 'Baru',
          body: 'Konten awal',
          updatedAt: DateTime(2026, 12, 5),
        ),
      );

      final afterInsert = await repo.fetchNotes();
      expect(afterInsert, hasLength(1));
      expect(afterInsert.first.id, insertedId);
      expect(afterInsert.first.dirty, isTrue);

      await repo.markAllSync();
      expect(await repo.countDirty(), 0);

      await repo.updateNote(
        afterInsert.first.copyWith(body: 'Konten diubah', dirty: false),
      );
      final afterUpdate = await repo.fetchNotes();
      expect(afterUpdate.first.dirty, isTrue);
    });

    test('noteAsyncProvider mengembalikan AsyncData saat sukses', () async {
      final fakeRepo = FakeNoteRepository();
      await fakeRepo.addNote(
        Note(
          title: 'Tugas PML',
          body: 'Implementasi Offline Notes',
          updatedAt: DateTime(2026, 12, 5),
        ),
      );

      final container = ProviderContainer(
        overrides: [
          noteRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);

      final initialNotes = await container.read(noteAsyncProvider.future);
      expect(initialNotes, hasLength(1));
      expect(container.read(noteAsyncProvider), isA<AsyncData<List<Note>>>());

      await container.read(noteAsyncProvider.notifier).create(
            title: 'Catatan Kedua',
            body: 'Disimpan via notifier',
          );

      final updatedState = container.read(noteAsyncProvider);
      expect(updatedState, isA<AsyncData<List<Note>>>());
      expect(updatedState.value, hasLength(2));
      expect(updatedState.value!.first.dirty, isTrue);

      await container.read(noteAsyncProvider.notifier).markAllSync();
      final syncedState = container.read(noteAsyncProvider);
      expect(syncedState.value!.every((n) => !n.dirty), isTrue);
    });

    test('noteAsyncProvider mengembalikan AsyncError saat repository gagal',
        () async {
      final fakeRepo = FakeNoteRepository()..shouldThrow = true;
      final container = ProviderContainer(
        overrides: [
          noteRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);

      await expectLater(
        container.read(noteAsyncProvider.future),
        throwsException,
      );

      final state = container.read(noteAsyncProvider);
      expect(state, isA<AsyncError<List<Note>>>());
    });
  });
}
