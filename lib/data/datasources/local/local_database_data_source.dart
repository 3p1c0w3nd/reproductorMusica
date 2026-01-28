import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class LocalDatabaseDataSource {
  //Patron Singleton
  //Esto asegura que solo exista una instancia de la base de datos en toda tu aplicación
  static final LocalDatabaseDataSource _instance =
      LocalDatabaseDataSource._internal();
  factory LocalDatabaseDataSource() => _instance;
  LocalDatabaseDataSource._internal();

  //Esto es para que la base de datos se inicialice una sola vez
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'favorite_songs.db');
    return await openDatabase(path, version: 1, onCreate: _onCreate);
  }

  Future<void> _onCreate(Database db, int version) async {
    // Creamos la tabla de favoritos. Solo necesitamos el ID por ahora.
    await db.execute('''
      CREATE TABLE favorites(
        id TEXT PRIMARY KEY
      )
    ''');
  }

  // Funciones Helpers

  Future<void> insertFavorite(String id) async {
    final db = await database;
    await db.insert('favorites', {
      'id': id,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> removeFavorite(String id) async {
    final db = await database;
    await db.delete('favorites', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<String>> getFavorites() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('favorites');
    return List.generate(maps.length, (i) => maps[i]['id'] as String);
  }
}
