import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/movie.dart';
import '../models/user.dart';


class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbFolder = await getDatabasesPath();
    final dbPath = join(dbFolder, 'movie_rating.db');

    return openDatabase(
      dbPath,
      version: 2,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE users(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT NOT NULL UNIQUE,
            password_hash TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE movies(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            title TEXT NOT NULL,
            type TEXT NOT NULL,
            year INTEGER,
            seasons INTEGER,
            description TEXT,
            poster_path TEXT,
            rating REAL NOT NULL,
            created_at TEXT NOT NULL,
            FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE movies ADD COLUMN seasons INTEGER');
          await db.execute('UPDATE movies SET rating = rating / 2.0');
        }
      },
    );
  }


  Future<int> insertUser(User user) async {
    final db = await database;
    final map = user.toMap()..remove('id');
    return db.insert('users', map);
  }

  Future<User?> getUserByUsername(String username) async {
    final db = await database;
    final rows = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: [username],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return User.fromMap(rows.first);
  }

  Future<User?> getUserById(int id) async {
    final db = await database;
    final rows = await db.query('users', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return User.fromMap(rows.first);
  }

  Future<void> deleteUser(int id) async {
    final db = await database;
    await db.delete('movies', where: 'user_id = ?', whereArgs: [id]);
    await db.delete('users', where: 'id = ?', whereArgs: [id]);
  }



  Future<int> insertMovie(Movie movie) async {
    final db = await database;
    final map = movie.toMap()..remove('id');
    return db.insert('movies', map);
  }

  Future<int> updateMovie(Movie movie) async {
    final db = await database;
    return db.update(
      'movies',
      movie.toMap(),
      where: 'id = ?',
      whereArgs: [movie.id],
    );
  }

  Future<int> updateRating(int movieId, double rating) async {
    final db = await database;
    return db.update(
      'movies',
      {'rating': rating},
      where: 'id = ?',
      whereArgs: [movieId],
    );
  }

  Future<int> deleteMovie(int id) async {
    final db = await database;
    return db.delete('movies', where: 'id = ?', whereArgs: [id]);
  }

  Future<Movie?> getMovie(int id) async {
    final db = await database;
    final rows = await db.query('movies', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return Movie.fromMap(rows.first);
  }


  Future<List<Movie>> getMovies({
    required int userId,
    String? type,
    SortOption sort = SortOption.newest,
  }) async {
    final db = await database;
    String where = 'user_id = ?';
    final args = <Object>[userId];
    if (type != null) {
      where += ' AND type = ?';
      args.add(type);
    }
    final rows = await db.query(
      'movies',
      where: where,
      whereArgs: args,
      orderBy: sort.orderBy,
    );
    return rows.map((r) => Movie.fromMap(r)).toList();
  }

  Future<int> countMovies(int userId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM movies WHERE user_id = ?',
      [userId],
    );
    return (result.first['c'] as int?) ?? 0;
  }
}
