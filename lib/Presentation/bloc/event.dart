import 'package:notes/Domain/Notes.dart';
// import '../Model/Notes.dart';

import 'package:flutter/foundation.dart';


/// ======================================================
/// EVENTS
/// ======================================================

@immutable
abstract class NotesEvent {
  const NotesEvent();
}

/// Load all notes from SQLite
class LoadNotes extends NotesEvent {
  const LoadNotes();
}

/// Add a new note
class AddNote extends NotesEvent {
  final Notes note;

  const AddNote(this.note);
}

/// Update an existing note
class UpdateNote extends NotesEvent {
  final int id;
  final Notes note;

  const UpdateNote(
      this.id,
      this.note,
      );
}

/// Delete a note
class DeleteNote extends NotesEvent {
  final int localId;
  final String? serverId;

  const DeleteNote(
      this.localId,
      this.serverId,
      );
}

/// Synchronize notes
class SyncNotes extends NotesEvent {
  const SyncNotes();
}

/// Resolve conflict by keeping local version
class KeepLocal extends NotesEvent {
  final Map<String, dynamic> note;

  const KeepLocal(this.note);
}

/// Resolve conflict by keeping server version
class KeepServer extends NotesEvent {
  final Map<String, dynamic> local;
  final Notes server;

  const KeepServer(
      this.local,
      this.server,
      );
}

/// ======================================================
/// STATES
/// ======================================================

@immutable
abstract class NotesState {
  const NotesState();
}

/// Loading state
class NotesLoading extends NotesState {
  const NotesLoading();
}

/// Loaded successfully
class NotesLoaded extends NotesState {
  final List<Map<String, dynamic>> notes;

  const NotesLoaded(this.notes);
}

/// Error state
class NotesError extends NotesState {
  final String message;

  const NotesError(this.message);
}
//Auto Sync Notes
class AutoSyncNotes extends NotesEvent {
  const AutoSyncNotes();
}