
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static final DatabaseHelper instancia =
      DatabaseHelper._interno();

  static Database? _database;

  DatabaseHelper._interno();

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _inicializarDatabase();

    return _database!;
  }

  Future<Database> _inicializarDatabase() async {
    final ruta = join(
      await getDatabasesPath(),
      'comunica_plus.db',
    );

    return openDatabase(
      ruta,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE Frases (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            texto TEXT NOT NULL,
            categoria TEXT NOT NULL,
            icono INTEGER NOT NULL,
            esPredeterminada INTEGER NOT NULL DEFAULT 0
          )
        ''');
      },
    );
  }

  // Guarda una frase en SQLite.
  Future<int> insertarFrase({
    required String texto,
    required String categoria,
    required int icono,
    bool esPredeterminada = false,
  }) async {
    final db = await database;

    return db.insert('Frases', {
      'texto': texto,
      'categoria': categoria,
      'icono': icono,
      'esPredeterminada': esPredeterminada ? 1 : 0,
    });
  }

  // Recupera todas las frases almacenadas.
  Future<List<Map<String, dynamic>>> obtenerFrases() async {
    final db = await database;

    return db.query(
      'Frases',
      orderBy: 'categoria ASC, id ASC',
    );
  }

  // Elimina únicamente las frases personalizadas.
  Future<int> eliminarFrase(int id) async {
    final db = await database;

    return db.delete(
      'Frases',
      where: 'id = ? AND esPredeterminada = 0',
      whereArgs: [id],
    );
  }
}
