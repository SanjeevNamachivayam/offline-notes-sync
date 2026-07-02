// import 'package:notes/Notes.dart';
import 'package:notes/Domain/Notes.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
// import 'Notes.dart';



class DatabaseHelper {
  static Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;

    _db = await initDB();

    return _db!;
  }

  initDB() async {
    final path = join(await getDatabasesPath(), "NotesDB.db");

    return await openDatabase(
      path,
      version: 1,
      onCreate: (Database db, int version) async {
        await db.execute('''
        CREATE TABLE Notes(
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    server_id TEXT,
    title TEXT NOT NULL,
    description TEXT NOT NULL,
    sync_status TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    last_synced_at TEXT,
    conflict_status TEXT DEFAULT 'None'
)
        ''');
      },
    );
  }

  //----------------------------------------------------------
  // INSERT NOTE
  //----------------------------------------------------------

  Future<int> insertNote(Notes note) async {
    final dbClient = await db;

    return await dbClient.insert(
      "Notes",
      note.toMap(),
    );
  }

  //----------------------------------------------------------
  // GET ALL NOTES
  //----------------------------------------------------------

  Future<List<Map<String, dynamic>>> getAllNotes() async {

    final dbClient = await db;

    return await dbClient.query(
      "Notes",
      orderBy: "id DESC",
    );

  }

  //----------------------------------------------------------
  // GET NOTE BY ID
  //----------------------------------------------------------

  Future<List<Map<String, dynamic>>> getNoteById(int id) async {
    final dbClient = await db;

    return await dbClient.query(
      "Notes",
      where: "id=?",
      whereArgs: [id],
    );
  }

  //----------------------------------------------------------
  // UPDATE NOTE
  //----------------------------------------------------------

  Future<int> updateNote(int id, Notes note) async {
    final dbClient = await db;

    return await dbClient.update(
      "Notes",
      {
        "server_id": note.serverId,
        "title": note.title,
        "description": note.description,
        "sync_status": note.syncStatus,
        "updated_at": note.updatedAt,
      },
      where: "id=?",
      whereArgs: [id],
    );
  }
  //----------------------------------------------------------
// UPDATE SERVER DETAILS
//----------------------------------------------------------

  Future<int> updateServerDetails(
      int id,
      String serverId,
      String syncStatus,
      String updatedAt,
      ) async {
    final dbClient = await db;

    return await dbClient.update(
      "Notes",
      {
        "server_id": serverId,
        "sync_status": syncStatus,
        "updated_at": updatedAt,
      },
      where: "id=?",
      whereArgs: [id],
    );
  }
  //----------------------------------------------------------
  // DELETE NOTE
  //----------------------------------------------------------

  Future<int> deleteNote(int id) async {
    final dbClient = await db;

    return await dbClient.delete(
      "Notes",
      where: "id=?",
      whereArgs: [id],
    );
  }

  //----------------------------------------------------------
  // CHECK NOTE ALREADY EXISTS
  //----------------------------------------------------------

  Future<Map<String, dynamic>?> checkIfNoteAlreadyExists(
      String title, String description) async
  {
    final dbClient = await db;

    final result = await dbClient.rawQuery(
      '''
      SELECT * FROM Notes
      WHERE title=? AND description=?
      ''',
      [title, description],
    );

    if (result.isNotEmpty) {
      return result.first;
    } else {
      return null;
    }
  }

  //----------------------------------------------------------
  // GET NOT SYNCED NOTES
  //----------------------------------------------------------

  Future<List<Map<String, dynamic>>> getPendingSyncNotes() async {
    final dbClient = await db;

    return await dbClient.query(
      "Notes",
      where: "sync_status=?",
      whereArgs: ["Pending Sync"],
    );
  }
  Future<Map<String, dynamic>?> getNoteByServerId(
      String serverId,
      ) async {

    final dbClient = await db;

    final result = await dbClient.query(
      "Notes",
      where: "server_id=?",
      whereArgs: [serverId],
    );

    if (result.isEmpty) {
      return null;
    }

    return result.first;
  }
  Future<int> deleteByServerId(
      String serverId,
      ) async
  {

    final dbClient = await db;

    return await dbClient.delete(
      "Notes",
      where: "server_id=?",
      whereArgs: [serverId],
    );
  }
  //----------------------------------------------------------
// MARK AS PENDING DELETE
//----------------------------------------------------------

  Future<int> markPendingDelete(int id) async {

    final dbClient = await db;

    return await dbClient.update(
      "Notes",
      {
        "sync_status": "Pending Delete",
        "updated_at": DateTime.now().toIso8601String(),
      },
      where: "id=?",
      whereArgs: [id],
    );
  }

  //----------------------------------------------------------
// MARK AS PENDING UPDATE
//----------------------------------------------------------

  Future<int> markPendingUpdate(int id) async {

    final dbClient = await db;

    return await dbClient.update(
      "Notes",
      {
        "sync_status": "Pending Update",
        "updated_at": DateTime.now().toIso8601String(),
      },
      where: "id=?",
      whereArgs: [id],
    );
  }
  //----------------------------------------------------------
  // UPDATE SYNC STATUS
  //----------------------------------------------------------

//----------------------------------------------------------
// UPDATE SYNC STATUS
//----------------------------------------------------------

  Future<int> updateSyncStatus(
      int id,
      String syncStatus,
      ) async
  {
    final dbClient = await db;

    return await dbClient.update(
      "Notes",
      {
        "sync_status": syncStatus,
        "updated_at": DateTime.now().toIso8601String(),
      },
      where: "id=?",
      whereArgs: [id],
    );
  }

  Future<Map<String, dynamic>?> getSingleNote(int id) async {

    final dbClient = await db;

    final result = await dbClient.query(
      "Notes",
      where: "id=?",
      whereArgs: [id],
    );

    if (result.isEmpty) return null;

    return result.first;

  }

  //----------------------------------------------------------
// INSERT DOWNLOADED NOTE
//----------------------------------------------------------

  Future<int> insertDownloadedNote(Notes note) async {

    final dbClient = await db;

    return await dbClient.insert(
      "Notes",
      note.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );

  }
  Future<List<Map<String, dynamic>>> getPendingDeleteNotes() async {

    final dbClient = await db;

    return await dbClient.query(
      "Notes",
      where: "sync_status=?",
      whereArgs: ["Pending Delete"],
    );
  }
  Future<List<Map<String, dynamic>>> getPendingUpdateNotes() async {

    final dbClient = await db;

    return await dbClient.query(
      "Notes",
      where: "sync_status=?",
      whereArgs: ["Pending Update"],
    );

  }

  //----------------------------------------------------------
// UPDATE CONFLICT STATUS
//----------------------------------------------------------

  Future<int> updateConflictStatus(
      int id,
      String status,
      ) async {

    final dbClient = await db;

    return await dbClient.update(
      "Notes",
      {
        "conflict_status": status,
      },
      where: "id=?",
      whereArgs: [id],
    );
  }
  //----------------------------------------------------------
// UPDATE LAST SYNCED TIME
//----------------------------------------------------------

  Future<int> updateLastSyncedTime(
      int id,
      String syncedTime,
      ) async {

    final dbClient = await db;

    return await dbClient.update(
      "Notes",
      {
        "last_synced_at": syncedTime,
      },
      where: "id=?",
      whereArgs: [id],
    );
  }

  //----------------------------------------------------------
// GET CONFLICT NOTES
//----------------------------------------------------------

  Future<List<Map<String, dynamic>>> getConflictNotes() async {

    final dbClient = await db;

    return await dbClient.query(
      "Notes",
      where: "conflict_status=?",
      whereArgs: ["Conflict"],
    );
  }
  //----------------------------------------------------------
// CLEAR CONFLICT
//----------------------------------------------------------

  Future<int> clearConflict(
      int id,
      ) async {

    final dbClient = await db;

    return await dbClient.update(
      "Notes",
      {
        "conflict_status": "None",
      },
      where: "id=?",
      whereArgs: [id],
    );
  }
  Future<int> markConflict(int id) async {

    final dbClient = await db;

    return await dbClient.update(
      "Notes",
      {
        "sync_status": "Conflict",
      },
      where: "id=?",
      whereArgs: [id],
    );
  }
  Future<bool> hasPendingConflicts() async {

    final dbClient = await db;

    final result = await dbClient.query(
      "Notes",
      where: "sync_status=?",
      whereArgs: ["Conflict"],
    );

    return result.isNotEmpty;

  }
}