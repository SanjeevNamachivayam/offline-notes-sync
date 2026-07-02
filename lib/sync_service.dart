
import 'package:notes/Data/MockApiService.dart';
import 'package:notes/Data/connectivity_service.dart';
import 'package:notes/Data/db_helper.dart';
import 'package:notes/Domain/Notes.dart';


class SyncService {
  final DatabaseHelper dbHelper = DatabaseHelper();

  final MockApiService apiService = MockApiService();

  final ConnectivityService connectivityService =
  ConnectivityService();
  Future<List<Map<String, dynamic>>> getAllNotes() async {
    return await dbHelper.getAllNotes();
  }
  //-------------------------------------------------------
  // SAVE NOTE
  //-------------------------------------------------------

  Future<bool> saveNote(Notes note) async {
    try {
      // Step 1 : Save locally
      int localId = await dbHelper.insertNote(note);

      // Step 2 : Check internet
      bool online = await connectivityService.isConnected();

      if (!online) {
        return true;
      }

      // Step 3 : Upload to server
      Notes? serverNote = await apiService.postNote(
        title: note.title,
        description: note.description,
        syncStatus: note.syncStatus,
      );

      if (serverNote == null) {
        return false;
      }

      // Step 4 : Update SQLite with server details
      await dbHelper.updateServerDetails(
        localId,
        serverNote.serverId!,
        "Synced",
        serverNote.updatedAt ?? "",
      );

      await dbHelper.updateLastSyncedTime(
        localId,
        serverNote.updatedAt ?? "",
      );

      await dbHelper.updateConflictStatus(
        localId,
        "None",
      );

      return true;
    } catch (e) {
      print("Save Note Error : $e");
      return false;
    }
  }


  //-------------------------------------------------------
  // UPDATE NOTE
  //-------------------------------------------------------
  Future<bool> updateNote(
      int localId,
      Notes note,
      ) async
  {

    try {

      bool online = await connectivityService.isConnected();

      //--------------------------------------------------
      // ONLINE UPDATE
      //--------------------------------------------------

      if (online) {

        // Update SQLite
        await dbHelper.updateNote(localId, note);

        if (note.serverId == null || note.serverId!.isEmpty) {
          return false;
        }

        bool success = await apiService.updateNote(
          note.serverId!,
          note,
        );

        if (!success) {
          return false;
        }

        await dbHelper.updateLastSyncedTime(
          localId,
          note.updatedAt!,
        );

        await dbHelper.updateConflictStatus(
          localId,
          "None",
        );

        return true;
      }

      //--------------------------------------------------
      // OFFLINE UPDATE
      //--------------------------------------------------

      // Save latest changes locally
      await dbHelper.updateNote(localId, note);

      // Mark for future synchronization
      await dbHelper.markPendingUpdate(localId);

      return true;

    } catch (e) {

      print("Update Error : $e");

      return false;
    }
  }

  //-------------------------------------------------------
  // DELETE NOTE
  //-------------------------------------------------------

  Future<bool> deleteNote(
      int localId,
      String? serverId,
      ) async
  {
    try {
      bool online = await connectivityService.isConnected();

      //--------------------------------------------------
      // ONLINE DELETE
      //--------------------------------------------------

      if (online) {

        if (serverId != null && serverId.isNotEmpty) {

          bool success = await apiService.deleteNote(serverId);

          if (!success) {
            return false;
          }

        }

        await dbHelper.deleteNote(localId);

        return true;
      }

      //--------------------------------------------------
      // OFFLINE DELETE
      //--------------------------------------------------

      await dbHelper.markPendingDelete(localId);

      return true;

    } catch (e) {

      print("Delete Error : $e");

      return false;
    }
  }


  //-------------------------------------------------------
// Sync Pending Notes
//-------------------------------------------------------

  Future<void> syncPendingNotes() async
  {

    print('Entered sync');
    try {

      bool online = await connectivityService.isConnected();

      if (!online) return;

      final pendingNotes =
      await dbHelper.getPendingSyncNotes();

      for (final map in pendingNotes) {

        final note = Notes.fromMap(map);

        final serverNote = await apiService.postNote(
          title: note.title,
          description: note.description,
          syncStatus: "Synced",
        );

        if (serverNote != null) {

          await dbHelper.updateServerDetails(
            note.id!,
            serverNote.serverId!,
            "Synced",
            serverNote.updatedAt ?? "",
          );

          await dbHelper.updateLastSyncedTime(
            note.id!,
            serverNote.updatedAt ?? "",
          );

          await dbHelper.updateConflictStatus(
            note.id!,
            "None",
          );

          print(
            "Synced Local Note ${note.id} -> Server ${serverNote.serverId}",
          );

        }

      }

    } catch (e) {

      print("Sync Pending Notes Error : $e");

    }

  }


//-------------------------------------------------------
// Download Latest Notes
//-------------------------------------------------------

  Future<void> downloadLatestNotes() async {

    try {

      bool online = await connectivityService.isConnected();

      if (!online) return;

      print("Downloading latest notes...");

      //---------------------------------------------------
      // Get all notes from server
      //---------------------------------------------------

      final serverNotes = await apiService.getNotes();

      // Store all server ids
      final Set<String> serverIds = serverNotes
          .map((e) => e.serverId!)
          .toSet();

      //---------------------------------------------------
      // Insert / Update / Conflict
      //---------------------------------------------------

      for (final serverNote in serverNotes) {

        final localNote = await dbHelper.getNoteByServerId(
          serverNote.serverId!,
        );

        //---------------------------------------------------
        // CASE 1 : Doesn't exist locally
        //---------------------------------------------------

        if (localNote == null) {

          await dbHelper.insertDownloadedNote(serverNote);

          print(
            "Inserted Server Note : ${serverNote.serverId}",
          );

          continue;
        }

        //---------------------------------------------------
        // CASE 2 : Local has pending changes
        //---------------------------------------------------

        final String status = localNote["sync_status"];

        if (status == "Pending Sync" ||
            status == "Pending Update" ||
            status == "Pending Delete") {

          print(
            "Skipped ${serverNote.serverId} because local changes are pending.",
          );

          continue;
        }

        //---------------------------------------------------
        // Compare timestamps
        //---------------------------------------------------

        final localUpdated = DateTime.tryParse(
          localNote["updated_at"] ?? "",
        );

        final serverUpdated = DateTime.tryParse(
          serverNote.updatedAt ?? "",
        );

        if (localUpdated == null ||
            serverUpdated == null) {
          continue;
        }

        //---------------------------------------------------
        // Server newer
        //---------------------------------------------------

        if (serverUpdated.isAfter(localUpdated)) {

          bool titleChanged =
              localNote["title"] != serverNote.title;

          bool descriptionChanged =
              localNote["description"] != serverNote.description;

          //-------------------------------------------------
          // Conflict
          //-------------------------------------------------

          if (titleChanged || descriptionChanged) {

            await dbHelper.markConflict(
              localNote["id"],
            );

            print(
              "Conflict detected : ${serverNote.serverId}",
            );

          }

          //-------------------------------------------------
          // Same content
          //-------------------------------------------------

          else {

            await dbHelper.updateServerDetails(
              localNote["id"],
              serverNote.serverId!,
              "Synced",
              serverNote.updatedAt ?? "",
            );

            print(
              "Timestamp updated : ${serverNote.serverId}",
            );

          }

        }

      }

      //---------------------------------------------------
      // REMOVE NOTES DELETED FROM SERVER
      //---------------------------------------------------

      final localNotes =
      await dbHelper.getAllNotes();

      for (final local in localNotes) {

        final String? serverId =
        local["server_id"];

        if (serverId == null ||
            serverId.isEmpty) {
          continue;
        }

        // Exists on server?
        if (serverIds.contains(serverId)) {
          continue;
        }

        final status =
        local["sync_status"];

        // Don't touch local pending items
        if (status == "Pending Sync" ||
            status == "Pending Update" ||
            status == "Pending Delete" ||
            status == "Conflict") {
          continue;
        }

        await dbHelper.deleteNote(
          local["id"],
        );

        print(
          "Deleted locally because server removed note : $serverId",
        );
      }

      print("Download completed.");

    }

    catch (e) {

      print(
        "Download Latest Notes Error : $e",
      );

    }

  }
  Future<void> syncPendingDeletes() async {

    bool online = await connectivityService.isConnected();

    if (!online) return;

    final pendingDeletes =
    await dbHelper.getPendingDeleteNotes();

    for (final map in pendingDeletes) {

      final note = Notes.fromMap(map);

      if (note.serverId == null) continue;

      bool success =
      await apiService.deleteNote(note.serverId!);

      if (success) {

        await dbHelper.deleteNote(note.id!);

        print("Deleted ${note.serverId}");

      }
    }
  }
  Future<void> syncPendingUpdates() async {

    bool online = await connectivityService.isConnected();

    if (!online) return;

    final pendingUpdates =
    await dbHelper.getPendingUpdateNotes();

    for (final map in pendingUpdates) {

      final note = Notes.fromMap(map);

      if (note.serverId == null || note.serverId!.isEmpty) {
        continue;
      }

      //----------------------------------------------------
      // Fetch latest server note
      //----------------------------------------------------

      final serverNote =
      await getServerNote(note.serverId!);

      if (serverNote == null) {
        continue;
      }

      //----------------------------------------------------
      // Has server changed since last sync?
      //----------------------------------------------------

      if (serverNote.updatedAt != map["last_synced_at"]) {

        await dbHelper.markConflict(note.id!);

        print("Conflict detected while syncing update");

        continue;
      }

      //----------------------------------------------------
      // Safe to upload
      //----------------------------------------------------

      bool success = await apiService.updateNote(
        note.serverId!,
        Notes(
          id: note.id,
          serverId: note.serverId,
          title: note.title,
          description: note.description,
          syncStatus: "Synced",
          updatedAt: DateTime.now().toIso8601String(),
        ),
      );

      if (success) {

        await dbHelper.updateSyncStatus(
          note.id!,
          "Synced",
        );

        await dbHelper.updateLastSyncedTime(
          note.id!,
          DateTime.now().toIso8601String(),
        );

        await dbHelper.updateConflictStatus(
          note.id!,
          "None",
        );

        print("Updated ${note.serverId}");
      }
    }
  }

  Future<bool> keepLocal(
      Map<String, dynamic> localNote,
      ) async {

    try {

      final updatedNote = Notes(
        id: localNote["id"],
        serverId: localNote["server_id"],
        title: localNote["title"],
        description: localNote["description"],
        syncStatus: "Synced",
        updatedAt: DateTime.now().toIso8601String(),
      );

      bool success = await apiService.updateNote(
        updatedNote.serverId!,
        updatedNote,
      );

      if (!success) {
        return false;
      }

      await dbHelper.updateNote(
        updatedNote.id!,
        updatedNote,
      );

      await dbHelper.updateLastSyncedTime(
        updatedNote.id!,
        updatedNote.updatedAt!,
      );

      await dbHelper.updateConflictStatus(
        updatedNote.id!,
        "None",
      );

      print("Conflict resolved : Keep Local");

      return true;

    } catch (e) {

      print(e);

      return false;

    }
  }
  Future<bool> keepServer(
      Map<String, dynamic> localNote,
      Notes serverNote,
      ) async {

    try {

      await dbHelper.updateNote(

        localNote["id"],

        Notes(
          id: localNote["id"],
          serverId: serverNote.serverId,
          title: serverNote.title,
          description: serverNote.description,
          syncStatus: "Synced",
          updatedAt: serverNote.updatedAt,
        ),

      );

      await dbHelper.updateLastSyncedTime(
        localNote["id"],
        serverNote.updatedAt!,
      );

      await dbHelper.updateConflictStatus(
        localNote["id"],
        "None",
      );

      print("Conflict resolved : Keep Server");

      return true;

    } catch (e) {

      print(e);

      return false;

    }
  }

  Future<Notes?> getServerNote(
      String serverId,
      ) async
  {

    try {

      final notes = await apiService.getNotes();

      for (final note in notes) {

        if (note.serverId == serverId) {
          return note;
        }

      }

      return null;

    } catch (e) {

      print(e);

      return null;

    }

  }
  Future<bool> hasPendingConflicts() async {

    return await dbHelper.hasPendingConflicts();

  }
}
