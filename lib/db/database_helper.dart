import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/expense.dart';
import '../models/label.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('pengeluaran.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE labels (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        color INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        amount REAL NOT NULL,
        note TEXT,
        date TEXT NOT NULL,
        labelId INTEGER,
        FOREIGN KEY (labelId) REFERENCES labels (id) ON DELETE SET NULL
      )
    ''');
  }

  // ---------- EXPENSE ----------
  Future<int> insertExpense(Expense e) async {
    final db = await database;
    return await db.insert('expenses', e.toMap());
  }

  Future<List<Expense>> getAllExpenses() async {
    final db = await database;
    final maps = await db.query('expenses', orderBy: 'date DESC, id DESC');
    return maps.map((m) => Expense.fromMap(m)).toList();
  }

  Future<List<Expense>> getExpensesByDate(String date) async {
    final db = await database;
    final maps = await db.query('expenses',
        where: 'date = ?', whereArgs: [date], orderBy: 'id ASC');
    return maps.map((m) => Expense.fromMap(m)).toList();
  }

  Future<int> updateExpense(Expense e) async {
    final db = await database;
    return await db.update('expenses', e.toMap(),
        where: 'id = ?', whereArgs: [e.id]);
  }

  Future<int> deleteExpense(int id) async {
    final db = await database;
    return await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  Future<double> getMonthlyTotal(String yearMonth) async {
    final db = await database;
    final result = await db.rawQuery(
      "SELECT SUM(amount) as total FROM expenses WHERE date LIKE ?",
      ['$yearMonth%'],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<double> getYearlyTotal(String year) async {
    final db = await database;
    final result = await db.rawQuery(
      "SELECT SUM(amount) as total FROM expenses WHERE date LIKE ?",
      ['$year%'],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  // ---------- LABEL ----------
  Future<int> insertLabel(Label l) async {
    final db = await database;
    return await db.insert('labels', l.toMap());
  }

  Future<List<Label>> getAllLabels() async {
    final db = await database;
    final maps = await db.query('labels', orderBy: 'name ASC');
    return maps.map((m) => Label.fromMap(m)).toList();
  }

  Future<int> deleteLabel(int id) async {
    final db = await database;
    await db.update('expenses', {'labelId': null},
        where: 'labelId = ?', whereArgs: [id]);
    return await db.delete('labels', where: 'id = ?', whereArgs: [id]);
  }
}