import 'package:sqflite/sqflite.dart';

import '../../model/note.dart';
import '../local/db.dart';

class NoteRepository {
  final DatabaseHelper _databaseHelper;

  NoteRepository({DatabaseHelper? databaseHelper})
      : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  Future<List<Note>> fetchNotes() async {
    final db = await _databaseHelper.database;
    final rows = await db.query(
      DatabaseHelper.notesTable,
      orderBy: 'updated_at DESC, id DESC',
    );
    return rows.map(Note.fromMap).toList();
  }

  Future<int> addNote(Note note) async {
    final db = await _databaseHelper.database;
    final data = note.copyWith(dirty: true).toMap()..remove('id');
    return db.insert(
      DatabaseHelper.notesTable,
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> updateNote(Note note) async {
    final id = note.id;
    if (id == null) {
      throw ArgumentError('ID catatan wajib ada saat memperbarui data.');
    }
    final db = await _databaseHelper.database;
    final data = note.copyWith(dirty: true).toMap()..remove('id');
    return db.update(
      DatabaseHelper.notesTable,
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteNote(int id) async {
    final db = await _databaseHelper.database;
    return db.delete(
      DatabaseHelper.notesTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> countDirty() async {
    final db = await _databaseHelper.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM ${DatabaseHelper.notesTable} WHERE dirty = 1',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> markAllSync() async {
    final db = await _databaseHelper.database;
    return db.update(
      DatabaseHelper.notesTable,
      {'dirty': 0},
      where: 'dirty = ?',
      whereArgs: [1],
    );
  }
}
