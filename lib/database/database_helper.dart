import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/note.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'notes.db');
    print('📂 Database path: $path');

    return await openDatabase(
      path,
      version: 2, // 🔥 ubah versi agar onUpgrade jalan jika ada perubahan struktur
      onCreate: _createDatabase,
      onUpgrade: (db, oldVersion, newVersion) async {
        print('⚙️ Upgrading database from $oldVersion to $newVersion');
        await db.execute('DROP TABLE IF EXISTS notes');
        await _createDatabase(db, newVersion);
      },
      onOpen: (db) async {
        print('📂 Database opened successfully');
        await _checkTableExists(db);
      },
    );
  }

  Future<void> _createDatabase(Database db, int version) async {
    print('🏗️ Creating new database table...');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS notes(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        image_path TEXT,
        label TEXT NOT NULL DEFAULT 'Umum',
        color TEXT NOT NULL DEFAULT '#FFFFFF'
      )
    ''');
    print('✅ Database table created successfully');
  }

  Future<void> _checkTableExists(Database db) async {
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='notes'",
    );
    if (tables.isEmpty) {
      print('⚠️ Table "notes" not found, creating...');
      await _createDatabase(db, 1);
    } else {
      print('✅ Table "notes" exists');
    }
  }

  // ✅ Cek isi database
  Future<void> printDatabaseInfo() async {
    try {
      final db = await database;
      final count = await db.rawQuery('SELECT COUNT(*) as count FROM notes');
      final all = await db.query('notes');
      print('📊 Database Info:');
      print('   Total notes: ${count.first['count']}');
      print('   All notes: $all');
    } catch (e) {
      print('❌ Error getting database info: $e');
    }
  }

  // ✅ Reset database
  Future<void> resetDatabase() async {
    try {
      String path = join(await getDatabasesPath(), 'notes.db');
      await deleteDatabase(path);
      _database = null;
      print('🗑️ Database reset successfully');
    } catch (e) {
      print('❌ Error resetting database: $e');
    }
  }

  // ✅ Insert note
  Future<int> insertNote(Note note) async {
    try {
      final db = await database;
      final noteMap = {
        'title': note.title,
        'description': note.description,
        'created_at': note.createdAt.millisecondsSinceEpoch,
        'updated_at': note.updatedAt.millisecondsSinceEpoch,
        'is_completed': note.isCompleted ? 1 : 0,
        'image_path': note.imagePath,
        'label': note.label,
        'color': note.color,
      };

      print('💾 Inserting note with data: $noteMap');

      final id = await db.insert(
        'notes',
        noteMap,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      print('✅ Note inserted successfully with ID: $id');
      await printDatabaseInfo();
      return id;
    } catch (e) {
      print('❌ Error inserting note: $e');
      rethrow;
    }
  }

  // ✅ Ambil semua note
  Future<List<Note>> getNotes() async {
    try {
      final db = await database;
      final maps = await db.query(
        'notes',
        orderBy: 'updated_at DESC',
      );
      print('📝 Retrieved ${maps.length} notes from database');

      return List.generate(maps.length, (i) => Note.fromMap(maps[i]));
    } catch (e) {
      print('❌ Error getting notes: $e');
      return [];
    }
  }

  // ✅ Update note
  Future<int> updateNote(Note note) async {
    try {
      final db = await database;
      final result = await db.update(
        'notes',
        {
          'title': note.title,
          'description': note.description,
          'updated_at': note.updatedAt.millisecondsSinceEpoch,
          'is_completed': note.isCompleted ? 1 : 0,
          'image_path': note.imagePath,
          'label': note.label,
          'color': note.color,
        },
        where: 'id = ?',
        whereArgs: [note.id],
      );
      print('✅ Note updated: $result rows affected');
      return result;
    } catch (e) {
      print('❌ Error updating note: $e');
      rethrow;
    }
  }

  // ✅ Hapus note
  Future<int> deleteNote(int id) async {
    try {
      final db = await database;
      final result = await db.delete(
        'notes',
        where: 'id = ?',
        whereArgs: [id],
      );
      print('✅ Note deleted: $result rows affected');
      return result;
    } catch (e) {
      print('❌ Error deleting note: $e');
      rethrow;
    }
  }
}
    