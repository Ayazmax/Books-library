import 'package:path/path.dart';
import 'package:sqflite_common/sqflite.dart';
import 'package:sqflite_common/sqlite_api.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Database? _db; 

  Future<Database> get db async {
    if (_db != null && _db!.isOpen) {
      return _db!;
    }
    _db = await _initDB();
    return _db!;
  }

  // Initialize the database
  Future<Database> _initDB() async {
    final path = await getDatabasesPath();
    final dbPath = join(path, 'books.db');
    return await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await _createDB(db, version);
        await _createChapterTable(db, version);
        await _createSectionTable(db, version);
      },
    );
  }

  // Create tables
  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE books(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT,
        categoryId INTEGER,
        imagePath TEXT
      )
    ''');
  }

  Future<void> _createChapterTable(Database db, int version) async {
    await db.execute('''
      CREATE TABLE chapters (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        book_id INTEGER,
        title TEXT
      )
    ''');
  }

  Future<void> _createSectionTable(Database db, int version) async {
    await db.execute('''
      CREATE TABLE sections (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        chapter_id TEXT,
        title TEXT,
        content TEXT
      )
    ''');
  }

  // Insert methods
  Future<void> insertBook(Map<String, dynamic> book) async {
    final dbClient = await db;
    await dbClient.insert('books', book);
  }

  Future<void> insertChapter(Map<String, dynamic> chapter) async {
    final dbClient = await db;
    await dbClient.insert('chapters', chapter, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> insertSection(Map<String, dynamic> section) async {
    final dbClient = await db;
    await dbClient.insert('sections', section, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
