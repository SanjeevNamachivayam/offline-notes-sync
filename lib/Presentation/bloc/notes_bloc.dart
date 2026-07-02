import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:notes/Presentation/bloc/event.dart';
import 'package:notes/sync_service.dart';





class NotesBloc extends Bloc<NotesEvent, NotesState> {

  final SyncService syncService;

  NotesBloc(this.syncService) : super(const NotesLoading()) {

    on<LoadNotes>(_load);

    on<AddNote>(_add);

    on<UpdateNote>(_update);

    on<DeleteNote>(_delete);

    on<SyncNotes>(_sync);

    on<KeepLocal>(_keepLocal);

    on<KeepServer>(_keepServer);
  }

  //--------------------------------------------------------
  // LOAD NOTES
  //--------------------------------------------------------

  Future<void> _load(
      LoadNotes event,
      Emitter<NotesState> emit,
      ) async {

    emit(const NotesLoading());

    try {

      final notes = await syncService.getAllNotes();

      emit(
        NotesLoaded(notes),
      );

    } catch (e) {

      emit(
        NotesError(
          e.toString(),
        ),
      );

    }

  }

  //--------------------------------------------------------
  // ADD NOTE
  //--------------------------------------------------------

  Future<void> _add(
      AddNote event,
      Emitter<NotesState> emit,
      ) async {

    emit(const NotesLoading());

    try {

      await syncService.saveNote(
        event.note,
      );

      add(
        const LoadNotes(),
      );

    } catch (e) {

      emit(
        NotesError(
          e.toString(),
        ),
      );

    }

  }

  //--------------------------------------------------------
  // UPDATE NOTE
  //--------------------------------------------------------

  Future<void> _update(
      UpdateNote event,
      Emitter<NotesState> emit,
      ) async {

    emit(const NotesLoading());

    try {

      await syncService.updateNote(
        event.id,
        event.note,
      );

      add(
        const LoadNotes(),
      );

    } catch (e) {

      emit(
        NotesError(
          e.toString(),
        ),
      );

    }

  }

  //--------------------------------------------------------
  // DELETE NOTE
  //--------------------------------------------------------

  Future<void> _delete(
      DeleteNote event,
      Emitter<NotesState> emit,
      ) async {

    emit(const NotesLoading());

    try {

      await syncService.deleteNote(
        event.localId,
        event.serverId,
      );

      add(
        const LoadNotes(),
      );

    } catch (e) {

      emit(
        NotesError(
          e.toString(),
        ),
      );

    }

  }

  //--------------------------------------------------------
  // SYNC NOTES
  //--------------------------------------------------------

  Future<void> _sync(
      SyncNotes event,
      Emitter<NotesState> emit,
      ) async {

    emit(const NotesLoading());

    try {

      await syncService.syncPendingNotes();

      await syncService.syncPendingUpdates();

      await syncService.syncPendingDeletes();

      await syncService.downloadLatestNotes();

      add(
        const LoadNotes(),
      );

    } catch (e) {

      emit(
        NotesError(
          e.toString(),
        ),
      );

    }

  }

  //--------------------------------------------------------
  // KEEP LOCAL
  //--------------------------------------------------------

  Future<void> _keepLocal(
      KeepLocal event,
      Emitter<NotesState> emit,
      ) async {

    emit(const NotesLoading());

    try {

      await syncService.keepLocal(
        event.note,
      );

      add(
        const LoadNotes(),
      );

    } catch (e) {

      emit(
        NotesError(
          e.toString(),
        ),
      );

    }

  }

  //--------------------------------------------------------
  // KEEP SERVER
  //--------------------------------------------------------

  Future<void> _keepServer(
      KeepServer event,
      Emitter<NotesState> emit,
      ) async
  {

    emit(const NotesLoading());

    try {

      await syncService.keepServer(
        event.local,
        event.server,
      );

      add(
        const LoadNotes(),
      );

    } catch (e) {

      emit(
        NotesError(
          e.toString(),
        ),
      );

    }

  }

  Future<void> _autoSync(
      AutoSyncNotes event,
      Emitter<NotesState> emit,
      ) async {

    await syncService.downloadLatestNotes();

    bool hasConflict =
    await syncService.hasPendingConflicts();

    if (!hasConflict) {

      await syncService.syncPendingNotes();

      await syncService.syncPendingUpdates();

      await syncService.syncPendingDeletes();

      await syncService.downloadLatestNotes();
    }

    add(const LoadNotes());
  }

}