import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'kelime_ezberleme.db');
    return await openDatabase(
      path,
      version: 4,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE Users (
        UserID INTEGER PRIMARY KEY AUTOINCREMENT,
        UserName TEXT NOT NULL UNIQUE,
        Email TEXT,
        Password TEXT NOT NULL,
        DailyWordGoal INTEGER DEFAULT 10,
        SoundEnabled INTEGER DEFAULT 1,
        VibrationEnabled INTEGER DEFAULT 1,
        ReminderHour INTEGER DEFAULT 20,
        ReminderMinute INTEGER DEFAULT 0,
        ProfilePicture TEXT DEFAULT '',
        DisplayName TEXT DEFAULT '',
        Interval1 INTEGER DEFAULT 1,
        Interval2 INTEGER DEFAULT 7,
        Interval3 INTEGER DEFAULT 30,
        Interval4 INTEGER DEFAULT 90,
        Interval5 INTEGER DEFAULT 180,
        Interval6 INTEGER DEFAULT 365,
        CreatedAt TEXT DEFAULT (datetime('now'))
      )
    ''');

    await db.execute('''
      CREATE TABLE Words (
        WordID INTEGER PRIMARY KEY AUTOINCREMENT,
        UserID INTEGER DEFAULT 1,
        EngWordName TEXT NOT NULL,
        TurWordName TEXT NOT NULL,
        Picture TEXT DEFAULT '',
        CorrectCount INTEGER DEFAULT 0,
        ConsecutiveCorrect INTEGER DEFAULT 0,
        LastReviewDate TEXT,
        NextReviewDate TEXT,
        IsLearned INTEGER DEFAULT 0,
        Level TEXT DEFAULT 'A1',
        IsOxford INTEGER DEFAULT 0,
        FOREIGN KEY (UserID) REFERENCES Users(UserID)
      )
    ''');

    await db.execute('''
      CREATE TABLE WordSamples (
        WordSamplesID INTEGER PRIMARY KEY AUTOINCREMENT,
        WordID INTEGER,
        Samples TEXT,
        FOREIGN KEY (WordID) REFERENCES Words (WordID) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE QuizHistory (
        QuizID INTEGER PRIMARY KEY AUTOINCREMENT,
        UserID INTEGER DEFAULT 1,
        WordID INTEGER,
        IsCorrect INTEGER DEFAULT 0,
        QuizDate TEXT DEFAULT (datetime('now')),
        FOREIGN KEY (WordID) REFERENCES Words(WordID)
      )
    ''');
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 4) {
      try {
        await db.execute(
            'ALTER TABLE Users ADD COLUMN Interval1 INTEGER DEFAULT 1');
      } catch (_) {}
      try {
        await db.execute(
            'ALTER TABLE Users ADD COLUMN Interval2 INTEGER DEFAULT 7');
      } catch (_) {}
      try {
        await db.execute(
            'ALTER TABLE Users ADD COLUMN Interval3 INTEGER DEFAULT 30');
      } catch (_) {}
      try {
        await db.execute(
            'ALTER TABLE Users ADD COLUMN Interval4 INTEGER DEFAULT 90');
      } catch (_) {}
      try {
        await db.execute(
            'ALTER TABLE Users ADD COLUMN Interval5 INTEGER DEFAULT 180');
      } catch (_) {}
      try {
        await db.execute(
            'ALTER TABLE Users ADD COLUMN Interval6 INTEGER DEFAULT 365');
      } catch (_) {}
    }
    if (oldVersion < 3) {
      try {
        await db.execute(
            'ALTER TABLE Users ADD COLUMN ProfilePicture TEXT DEFAULT ""');
      } catch (_) {}
      try {
        await db.execute(
            'ALTER TABLE Users ADD COLUMN DisplayName TEXT DEFAULT ""');
      } catch (_) {}
    }
    if (oldVersion < 2) {
      try {
        await db.execute('ALTER TABLE Users ADD COLUMN Email TEXT');
      } catch (_) {}
      try {
        await db.execute(
            'ALTER TABLE Users ADD COLUMN DailyWordGoal INTEGER DEFAULT 10');
      } catch (_) {}
      try {
        await db.execute(
            'ALTER TABLE Users ADD COLUMN SoundEnabled INTEGER DEFAULT 1');
      } catch (_) {}
      try {
        await db.execute(
            'ALTER TABLE Users ADD COLUMN VibrationEnabled INTEGER DEFAULT 1');
      } catch (_) {}
      try {
        await db.execute(
            'ALTER TABLE Users ADD COLUMN ReminderHour INTEGER DEFAULT 20');
      } catch (_) {}
      try {
        await db.execute(
            'ALTER TABLE Users ADD COLUMN ReminderMinute INTEGER DEFAULT 0');
      } catch (_) {}
      try {
        await db
            .execute('ALTER TABLE Words ADD COLUMN UserID INTEGER DEFAULT 1');
      } catch (_) {}
      try {
        await db.execute(
            'ALTER TABLE Words ADD COLUMN ConsecutiveCorrect INTEGER DEFAULT 0');
      } catch (_) {}
      try {
        await db
            .execute('ALTER TABLE Words ADD COLUMN Level TEXT DEFAULT "A1"');
      } catch (_) {}
      try {
        await db
            .execute('ALTER TABLE Words ADD COLUMN IsOxford INTEGER DEFAULT 0');
      } catch (_) {}
      try {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS QuizHistory (
            QuizID INTEGER PRIMARY KEY AUTOINCREMENT,
            UserID INTEGER DEFAULT 1,
            WordID INTEGER,
            IsCorrect INTEGER DEFAULT 0,
            QuizDate TEXT DEFAULT (datetime('now')),
            FOREIGN KEY (WordID) REFERENCES Words(WordID)
          )
        ''');
      } catch (_) {}
    }
  }

  // KULLANICI
  Future<int> registerUser(
      String username, String email, String password) async {
    final db = await database;
    return await db.insert('Users', {
      'UserName': username,
      'Email': email,
      'Password': password,
      'DailyWordGoal': 10,
    });
  }

  Future<Map<String, dynamic>?> loginUser(
      String username, String password) async {
    final db = await database;
    final res = await db.query('Users',
        where: 'UserName = ? AND Password = ?',
        whereArgs: [username, password]);
    return res.isNotEmpty ? res.first : null;
  }

  Future<bool> usernameExists(String username) async {
    final db = await database;
    final res =
        await db.query('Users', where: 'UserName = ?', whereArgs: [username]);
    return res.isNotEmpty;
  }

  Future<Map<String, dynamic>?> getUserById(int userId) async {
    final db = await database;
    final res =
        await db.query('Users', where: 'UserID = ?', whereArgs: [userId]);
    return res.isNotEmpty ? res.first : null;
  }

  Future<void> updateUserSettings(
      int userId, Map<String, dynamic> settings) async {
    final db = await database;
    await db
        .update('Users', settings, where: 'UserID = ?', whereArgs: [userId]);
  }

  Future<void> updatePassword(int userId, String newPassword) async {
    final db = await database;
    await db.update('Users', {'Password': newPassword},
        where: 'UserID = ?', whereArgs: [userId]);
  }

  // KELİMELER
  Future<int> insertWord({
    required int userId,
    required String engWord,
    required String turWord,
    String picture = '',
    String level = 'A1',
    bool isOxford = false,
  }) async {
    final db = await database;
    final existing = await db.query('Words',
        where: 'UserID = ? AND EngWordName = ?', whereArgs: [userId, engWord]);
    if (existing.isNotEmpty) return -1;
    final now = DateTime.now().toIso8601String();
    return await db.insert('Words', {
      'UserID': userId,
      'EngWordName': engWord,
      'TurWordName': turWord,
      'Picture': picture,
      'CorrectCount': 0,
      'ConsecutiveCorrect': 0,
      'LastReviewDate': now,
      'NextReviewDate': now,
      'IsLearned': 0,
      'Level': level,
      'IsOxford': isOxford ? 1 : 0,
    });
  }

  Future<void> insertWordSample(int wordId, String sample) async {
    final db = await database;
    await db.insert('WordSamples', {'WordID': wordId, 'Samples': sample});
  }

  Future<List<Map<String, dynamic>>> getAllWords(int userId) async {
    final db = await database;
    return await db.query('Words',
        where: 'UserID = ?', whereArgs: [userId], orderBy: 'WordID DESC');
  }

  Future<List<Map<String, dynamic>>> getTodayQuizWords(
      int userId, int dailyGoal) async {
    final db = await database;
    final todayStr = DateTime.now().toIso8601String();
    final dueWords = await db.rawQuery('''
      SELECT * FROM Words
      WHERE UserID = ? AND IsLearned = 0 AND NextReviewDate <= ?
      ORDER BY ConsecutiveCorrect ASC, NextReviewDate ASC
    ''', [userId, todayStr]);

    if (dueWords.length >= dailyGoal) {
      return dueWords.take(dailyGoal).toList();
    }

    final dueIds = dueWords.map((w) => w['WordID']).toList();
    final excludeClause =
        dueIds.isEmpty ? '' : 'AND WordID NOT IN (${dueIds.join(',')})';
    final needed = dailyGoal - dueWords.length;
    final newWords = await db.rawQuery('''
      SELECT * FROM Words
      WHERE UserID = ? AND IsLearned = 0 AND CorrectCount = 0
      $excludeClause
      ORDER BY RANDOM()
      LIMIT ?
    ''', [userId, needed]);

    return [...dueWords, ...newWords].take(dailyGoal).toList();
  }

  /// 6 Sefer Spaced Repetition Algoritması
  Future<void> updateWordAfterAnswer(
      int wordId, bool isCorrect, int userId) async {
    final db = await database;
    final word =
        (await db.query('Words', where: 'WordID = ?', whereArgs: [wordId]))
            .first;
    // Kullanıcının tekrar aralıklarını al
    final user = await getUserById(userId);
    final intervals = [
      user?['Interval1'] as int? ?? 1,
      user?['Interval2'] as int? ?? 7,
      user?['Interval3'] as int? ?? 30,
      user?['Interval4'] as int? ?? 90,
      user?['Interval5'] as int? ?? 180,
      user?['Interval6'] as int? ?? 365,
    ];
    final consecutive = (word['ConsecutiveCorrect'] as int? ?? 0);
    final now = DateTime.now();

    if (isCorrect) {
      final newConsecutive = consecutive + 1;
      DateTime nextReview;
      bool isLearned = false;

      switch (newConsecutive) {
        case 1:
          nextReview = now.add(Duration(days: intervals[0]));
          break;
        case 2:
          nextReview = now.add(Duration(days: intervals[1]));
          break;
        case 3:
          nextReview = now.add(Duration(days: intervals[2]));
          break;
        case 4:
          nextReview = now.add(Duration(days: intervals[3]));
          break;
        case 5:
          nextReview = now.add(Duration(days: intervals[4]));
          break;
        case 6:
        default:
          nextReview = now.add(Duration(days: intervals[5]));
          isLearned = true;
          break;
      }

      await db.update(
          'Words',
          {
            'ConsecutiveCorrect': newConsecutive,
            'CorrectCount': (word['CorrectCount'] as int? ?? 0) + 1,
            'LastReviewDate': now.toIso8601String(),
            'NextReviewDate': nextReview.toIso8601String(),
            'IsLearned': isLearned ? 1 : 0,
          },
          where: 'WordID = ?',
          whereArgs: [wordId]);
    } else {
      await db.update(
          'Words',
          {
            'ConsecutiveCorrect': 0,
            'LastReviewDate': now.toIso8601String(),
            'NextReviewDate': now.toIso8601String(),
          },
          where: 'WordID = ?',
          whereArgs: [wordId]);
    }

    await db.insert('QuizHistory', {
      'UserID': userId,
      'WordID': wordId,
      'IsCorrect': isCorrect ? 1 : 0,
      'QuizDate': now.toIso8601String(),
    });
  }

  Future<void> deleteWord(int wordId) async {
    final db = await database;
    await db.delete('Words', where: 'WordID = ?', whereArgs: [wordId]);
  }

  // ANALİZ
  Future<Map<String, int>> getWordStats(int userId) async {
    final db = await database;
    final total = Sqflite.firstIntValue(await db.rawQuery(
            'SELECT COUNT(*) FROM Words WHERE UserID = ?', [userId])) ??
        0;
    final learned = Sqflite.firstIntValue(await db.rawQuery(
            'SELECT COUNT(*) FROM Words WHERE UserID = ? AND IsLearned = 1',
            [userId])) ??
        0;
    final inProgress = Sqflite.firstIntValue(await db.rawQuery(
            'SELECT COUNT(*) FROM Words WHERE UserID = ? AND ConsecutiveCorrect > 0 AND IsLearned = 0',
            [userId])) ??
        0;
    final notStarted = Sqflite.firstIntValue(await db.rawQuery(
            'SELECT COUNT(*) FROM Words WHERE UserID = ? AND ConsecutiveCorrect = 0 AND IsLearned = 0',
            [userId])) ??
        0;
    final score = Sqflite.firstIntValue(await db.rawQuery(
            'SELECT SUM(CorrectCount) FROM Words WHERE UserID = ?',
            [userId])) ??
        0;
    return {
      'total': total,
      'learned': learned,
      'inProgress': inProgress,
      'notStarted': notStarted,
      'score': score
    };
  }

  Future<List<Map<String, dynamic>>> getLevelStats(int userId) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT Level, COUNT(*) as total, SUM(IsLearned) as learned
      FROM Words WHERE UserID = ?
      GROUP BY Level ORDER BY Level
    ''', [userId]);
  }

  Future<List<Map<String, dynamic>>> getWeeklyActivity(int userId) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT DATE(QuizDate) as day, COUNT(*) as total, SUM(IsCorrect) as correct
      FROM QuizHistory
      WHERE UserID = ? AND QuizDate >= datetime('now', '-7 days')
      GROUP BY DATE(QuizDate) ORDER BY day ASC
    ''', [userId]);
  }
}
