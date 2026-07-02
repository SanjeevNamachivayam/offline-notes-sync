import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:notes/Data/connectivity_service.dart';
import 'package:notes/Domain/Notes.dart';
import 'package:notes/Presentation/bloc/event.dart';
import 'package:notes/Presentation/bloc/notes_bloc.dart';
import 'package:notes/sync_service.dart';



class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String selectedFilter = "All";
  final SyncService syncService = SyncService();
  final ConnectivityService connectivityService = ConnectivityService();
  StreamSubscription<List<ConnectivityResult>>? connectivitySubscription;
  // List<Map<String, dynamic>> allNotes = [];
  // List<Map<String, dynamic>> notes = [];
  bool isSaving = false;
  bool isUpdating = false;
  bool isDeleting = false;
  bool isConnected = false;
  @override
  void initState() {
    super.initState();


    context.read<NotesBloc>().add(
      const LoadNotes(),
    );
    connectivitySubscription =
        connectivityService.listen((connected) async {

          if (!mounted) return;

          setState(() {
            isConnected = connected;
          });

          if (!connected) {
            return;
          }

          // STEP 1 : Download latest server changes first

          await syncService.downloadLatestNotes();
          await loadNotes();
          // STEP 2 : Stop if conflict exists

          bool hasConflict =
          await syncService.hasPendingConflicts();

          if (hasConflict) {

            print("Conflict found. Waiting for user resolution.");

            return;
          }
          // STEP 3 : Upload pending changes

          await syncService.syncPendingNotes();

          await syncService.syncPendingUpdates();

          await syncService.syncPendingDeletes();

          // STEP 4 : Refresh from server again

          await syncService.downloadLatestNotes();

          await loadNotes();
        });
  }
  @override
  void dispose() {

    connectivitySubscription?.cancel();

    super.dispose();

  }


  Future<void> loadNotes() async {
    context.read<NotesBloc>().add(
       LoadNotes(),
    );
  }
  // void applyFilter() {
  //   if (selectedFilter == "All") {
  //     notes = List.from(allNotes);
  //   } else {
  //     notes = allNotes
  //         .where((note) => note["sync_status"] == selectedFilter)
  //         .toList();
  //   }
  //
  //   setState(() {});
  // }
  void applyFilter() {
    setState(() {});
  }
  // ADD NOTE

  Future<void> showAddDialog() async {
    final TextEditingController titleController = TextEditingController();
    final TextEditingController descriptionController =
    TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, dialogSetState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),

              title: const Row(
                children: [
                  Icon(
                    Icons.note_add_rounded,
                    color: Color(0xFF2563EB),
                    size: 28,
                  ),
                  SizedBox(width: 10),
                  Text(
                    "Add Note",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),

              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [

                      TextField(
                        controller: titleController,
                        decoration: InputDecoration(
                          labelText: "Title",
                          hintText: "Enter note title",
                          prefixIcon: const Icon(Icons.title_rounded),
                          filled: true,
                          fillColor: Colors.grey.shade100,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      TextField(
                        controller: descriptionController,
                        maxLines: 5,
                        decoration: InputDecoration(
                          labelText: "Description",
                          hintText: "Write your note...",
                          alignLabelWithHint: true,
                          prefixIcon: const Padding(
                            padding: EdgeInsets.only(bottom: 90),
                            child: Icon(Icons.description_outlined),
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade100,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              actions: [

                TextButton(
                  onPressed: isSaving
                      ? null
                      : () {
                    Navigator.pop(context);
                  },
                  child: const Text(
                    "Cancel",
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2563EB),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),

                  onPressed: isSaving
                      ? null
                      : () async {

                    if (titleController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Please enter title"),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    if (descriptionController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Please enter description"),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    dialogSetState(() {
                      isSaving = true;
                    });

                    setState(() {
                      isSaving = true;
                    });

                    try {

                      bool online =
                      await connectivityService.isConnected();

                      Notes newNote = Notes(
                        title: titleController.text.trim(),
                        description:
                        descriptionController.text.trim(),
                        syncStatus:
                        online ? "Synced" : "Pending Sync",
                        updatedAt:
                        DateTime.now().toIso8601String(),
                      );

                      bool success =
                      await syncService.saveNote(newNote);

                      if (!mounted) return;

                      dialogSetState(() {
                        isSaving = false;
                      });

                      setState(() {
                        isSaving = false;
                      });

                      if (success) {

                        Navigator.pop(context);

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Note Saved Successfully"),
                            backgroundColor: Colors.green,
                          ),
                        );

                        await loadNotes();

                      } else {

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Failed to Save"),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }

                    } catch (e, stackTrace) {

                      debugPrint("POST Exception: $e");
                      debugPrintStack(
                        stackTrace: stackTrace,
                      );

                      if (!mounted) return;

                      dialogSetState(() {
                        isSaving = false;
                      });

                      setState(() {
                        isSaving = false;
                      });

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("Error: $e"),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },

                  icon: isSaving
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Icon(Icons.save_rounded),

                  label: Text(
                    isSaving ? "Saving..." : "Save",
                  ),
                ),

              ],
            );
          },
        );
      },
    );
  }
  // EDIT NOTE


  Future<void> showEditDialog(
      Map<String, dynamic> note,
      ) async
  {

    final titleController =
    TextEditingController(text: note["title"]);

    final descriptionController =
    TextEditingController(text: note["description"]);

    showDialog(
      context: context,
      barrierDismissible: !isUpdating,
      builder: (context) {

        return Dialog(

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),

          child: Padding(

            padding: const EdgeInsets.all(22),

            child: Column(

              mainAxisSize: MainAxisSize.min,

              children: [

                //-------------------------------------------------
                // Header
                //-------------------------------------------------

                Row(

                  children: [

                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.edit_note_rounded,
                        color: Colors.blue.shade700,
                      ),
                    ),

                    const SizedBox(width: 12),

                    const Expanded(
                      child: Text(
                        "Edit Note",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                  ],
                ),

                const SizedBox(height: 25),

                //-------------------------------------------------
                // Title
                //-------------------------------------------------

                TextField(
                  controller: titleController,
                  decoration: InputDecoration(
                    labelText: "Title",
                    prefixIcon: const Icon(Icons.title),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                //-------------------------------------------------
                // Description
                //-------------------------------------------------

                TextField(
                  controller: descriptionController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: "Description",
                    alignLabelWithHint: true,
                    prefixIcon: const Padding(
                      padding: EdgeInsets.only(bottom: 70),
                      child: Icon(Icons.notes_rounded),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                //-------------------------------------------------
                // Buttons
                //-------------------------------------------------

                Row(

                  children: [

                    Expanded(
                      child: OutlinedButton(

                        style: OutlinedButton.styleFrom(
                          minimumSize:
                          const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(14),
                          ),
                        ),

                        onPressed: isUpdating
                            ? null
                            : () {
                          Navigator.pop(context);
                        },

                        child: const Text("Cancel"),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: ElevatedButton(

                        style: ElevatedButton.styleFrom(
                          minimumSize:
                          const Size(double.infinity, 48),
                          backgroundColor: Colors.blue,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(14),
                          ),
                        ),

                        onPressed: isUpdating
                            ? null
                            : () async {

                          if (titleController.text.trim().isEmpty) {

                            ScaffoldMessenger.of(context)
                                .showSnackBar(
                              const SnackBar(
                                content: Text(
                                    "Please enter title"),
                                backgroundColor:
                                Colors.red,
                              ),
                            );
                            return;
                          }

                          if (descriptionController.text
                              .trim()
                              .isEmpty) {

                            ScaffoldMessenger.of(context)
                                .showSnackBar(
                              const SnackBar(
                                content: Text(
                                    "Please enter description"),
                                backgroundColor:
                                Colors.red,
                              ),
                            );
                            return;
                          }

                          setState(() {
                            isUpdating = true;
                          });

                          try {

                            bool online =
                            await connectivityService
                                .isConnected();

                            bool success =
                            await syncService.updateNote(

                              note["id"],

                              Notes(
                                id: note["id"],
                                serverId:
                                note["server_id"],
                                title: titleController.text
                                    .trim(),
                                description:
                                descriptionController
                                    .text
                                    .trim(),
                                syncStatus: online
                                    ? "Synced"
                                    : "Pending Update",
                                updatedAt: DateTime.now()
                                    .toIso8601String(),
                              ),
                            );

                            if (!mounted) return;

                            setState(() {
                              isUpdating = false;
                            });

                            if (success) {

                              Navigator.pop(context);

                              ScaffoldMessenger.of(context)
                                  .showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      "Note updated successfully"),
                                  backgroundColor:
                                  Colors.green,
                                ),
                              );

                              await loadNotes();

                            } else {

                              ScaffoldMessenger.of(context)
                                  .showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      "Update failed"),
                                  backgroundColor:
                                  Colors.red,
                                ),
                              );

                            }

                          } catch (e) {

                            if (!mounted) return;

                            setState(() {
                              isUpdating = false;
                            });

                            ScaffoldMessenger.of(context)
                                .showSnackBar(
                              SnackBar(
                                content: Text(
                                    "Error: $e"),
                                backgroundColor:
                                Colors.red,
                              ),
                            );

                          }
                        },

                        child: isUpdating
                            ? const SizedBox(
                          height: 22,
                          width: 22,
                          child:
                          CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                            : const Text(
                          "Update",
                          style: TextStyle(
                            fontWeight:
                            FontWeight.bold,
                          ),
                        ),
                      ),
                    ),

                  ],
                )

              ],
            ),
          ),
        );
      },
    );
  }
  // DELETE

  Future<void> deleteConfirmation(
      int localId,
      String? serverId,
      ) async
  {

    showDialog(
      context: context,
      barrierDismissible: !isDeleting,
      builder: (_) {

        return Dialog(

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),

          child: Padding(

            padding: const EdgeInsets.all(22),

            child: Column(

              mainAxisSize: MainAxisSize.min,

              children: [

                //--------------------------------------------------
                // Header
                //--------------------------------------------------

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.red.shade700,
                    size: 34,
                  ),
                ),

                const SizedBox(height: 18),

                const Text(
                  "Delete Note",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  "This action cannot be undone.\nAre you sure you want to permanently delete this note?",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: 28),

                //--------------------------------------------------
                // Buttons
                //--------------------------------------------------

                Row(

                  children: [

                    Expanded(

                      child: OutlinedButton(

                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(14),
                          ),
                        ),

                        onPressed: isDeleting
                            ? null
                            : () {
                          Navigator.pop(context);
                        },

                        child: const Text("Cancel"),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(

                      child: ElevatedButton.icon(

                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(14),
                          ),
                        ),

                        icon: isDeleting
                            ? const SizedBox(
                          width: 18,
                          height: 18,
                          child:
                          CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                            : const Icon(Icons.delete),

                        label: Text(
                          isDeleting
                              ? "Deleting..."
                              : "Delete",
                        ),

                        onPressed: isDeleting
                            ? null
                            : () async {

                          Navigator.pop(context);

                          setState(() {
                            isDeleting = true;
                          });

                          try {

                            await deleteNote(
                              localId,
                              serverId,
                            );

                          } finally {

                            if (mounted) {

                              setState(() {
                                isDeleting = false;
                              });

                            }

                          }

                        },
                      ),
                    ),

                  ],
                ),

              ],
            ),
          ),
        );
      },
    );
  }
  Future<void> deleteNote(
      int localId,
      String? serverId,
      ) async
  {

    try {

      bool success = await syncService.deleteNote(
        localId,
        serverId,
      );

      if (!mounted) return;

      if (success) {

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Deleted Successfully"),
            backgroundColor: Colors.green,
          ),
        );

        await loadNotes();

      }
      else {

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Delete Failed"),
            backgroundColor: Colors.red,
          ),
        );

      }

    } catch (e) {

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
        ),
      );

    }

  }


  Future<void> showConflictDialog(
      Map<String, dynamic> localNote,
      ) async {

    final serverNote =
    await syncService.getServerNote(localNote["server_id"]);

    if (!mounted || serverNote == null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {

        return Dialog(

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),

          child: Padding(

            padding: const EdgeInsets.all(20),

            child: SingleChildScrollView(

              child: Column(

                mainAxisSize: MainAxisSize.min,

                children: [

                  //--------------------------------------------------
                  // Header
                  //--------------------------------------------------

                  Container(

                    padding: const EdgeInsets.all(14),

                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(16),
                    ),

                    child: Row(

                      children: [

                        const Icon(
                          Icons.warning_amber_rounded,
                          color: Colors.orange,
                          size: 32,
                        ),

                        const SizedBox(width: 12),

                        const Expanded(
                          child: Column(

                            crossAxisAlignment:
                            CrossAxisAlignment.start,

                            children: [

                              Text(
                                "Conflict Detected",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),

                              SizedBox(height: 4),

                              Text(
                                "Choose which version should be kept.",
                              ),

                            ],
                          ),
                        )

                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  //--------------------------------------------------
                  // LOCAL
                  //--------------------------------------------------

                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "LOCAL VERSION",
                      style: TextStyle(
                        color: Colors.blue.shade700,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  Container(

                    width: double.infinity,

                    padding: const EdgeInsets.all(14),

                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.blue.shade200,
                      ),
                    ),

                    child: Column(

                      crossAxisAlignment:
                      CrossAxisAlignment.start,

                      children: [

                        Text(
                          localNote["title"],
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),

                        const SizedBox(height: 6),

                        Text(localNote["description"]),

                        const SizedBox(height: 10),

                        Row(
                          children: [

                            const Icon(
                              Icons.schedule,
                              size: 15,
                              color: Colors.grey,
                            ),

                            const SizedBox(width: 5),

                            Expanded(
                              child: Text(
                                formatDateTime(
                                  localNote["updated_at"],
                                ),
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ),

                          ],
                        ),

                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  //--------------------------------------------------
                  // SERVER
                  //--------------------------------------------------

                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "SERVER VERSION",
                      style: TextStyle(
                        color: Colors.green.shade700,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  Container(

                    width: double.infinity,

                    padding: const EdgeInsets.all(14),

                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.green.shade200,
                      ),
                    ),

                    child: Column(

                      crossAxisAlignment:
                      CrossAxisAlignment.start,

                      children: [

                        Text(
                          serverNote.title ?? "",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          serverNote.description ?? "",
                        ),

                        const SizedBox(height: 10),

                        Row(
                          children: [

                            const Icon(
                              Icons.schedule,
                              size: 15,
                              color: Colors.grey,
                            ),

                            const SizedBox(width: 5),

                            Expanded(
                              child: Text(
                                formatDateTime(
                                  serverNote.updatedAt ?? "",
                                ),
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ),

                          ],
                        ),

                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  //--------------------------------------------------
                  // Buttons
                  //--------------------------------------------------

                  Row(

                    children: [

                      Expanded(

                        child: OutlinedButton.icon(

                          icon: const Icon(
                            Icons.phone_android,
                          ),

                          label: const Text(
                            "Keep Local",
                          ),

                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            foregroundColor: Colors.blue,
                            side: BorderSide(
                              color: Colors.blue.shade300,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                              BorderRadius.circular(14),
                            ),
                          ),

                          onPressed: () {

                            context
                                .read<NotesBloc>()
                                .add(
                              KeepLocal(
                                localNote,
                              ),
                            );

                            Navigator.pop(context);

                            ScaffoldMessenger.of(context)
                                .showSnackBar(
                              const SnackBar(
                                content: Text(
                                  "Local version selected",
                                ),
                                backgroundColor:
                                Colors.green,
                              ),
                            );
                          },
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(

                        child: ElevatedButton.icon(

                          icon: const Icon(
                            Icons.cloud_done,
                          ),

                          label: const Text(
                            "Keep Server",
                          ),

                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 48),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                              BorderRadius.circular(14),
                            ),
                          ),

                          onPressed: () {

                            context
                                .read<NotesBloc>()
                                .add(
                              KeepServer(
                                localNote,
                                serverNote,
                              ),
                            );

                            Navigator.pop(context);

                            ScaffoldMessenger.of(context)
                                .showSnackBar(
                              const SnackBar(
                                content: Text(
                                  "Server version selected",
                                ),
                                backgroundColor:
                                Colors.green,
                              ),
                            );
                          },
                        ),
                      ),

                    ],
                  ),

                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // UI
  @override
  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 20,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            Text(
              "Offline Notes",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),

            Text(
              "Offline First Synchronization",
              style: TextStyle(
                color: Colors.grey,
                fontSize: 13,
              ),
            ),

          ],
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(15),

        child: Column(

          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [

                  Icon(
                    isConnected ? Icons.cloud_done : Icons.cloud_off,
                    color: isConnected ? Colors.green : Colors.orange,
                  ),

                  const SizedBox(width: 12),

                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        Text(
                          "Synchronization Status",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        SizedBox(height: 5),

                        Text(
                          "Automatically syncs when internet is available.",
                        ),
                      ],
                    ),
                  ),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isConnected
                          ? Colors.green.shade100
                          : Colors.orange.shade100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isConnected ? "Online" : "Offline",
                      style: TextStyle(
                        color: isConnected
                            ? Colors.green.shade800
                            : Colors.orange.shade800,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [

                Expanded(
                  child: SizedBox(
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: showAddDialog,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text(
                        "Add Note",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 16),

                Expanded(
                  child: SizedBox(
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: () async {

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Synchronizing..."),
                          ),
                        );

                        await syncService.downloadLatestNotes();

                        await loadNotes();

                        bool hasConflict =
                        await syncService.hasPendingConflicts();

                        if (hasConflict) {

                          if (!mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                "Resolve conflicts before synchronization.",
                              ),
                              backgroundColor: Colors.orange,
                            ),
                          );

                          return;
                        }

                        await syncService.syncPendingNotes();
                        await syncService.syncPendingUpdates();
                        await syncService.syncPendingDeletes();

                        await syncService.downloadLatestNotes();
                        await loadNotes();

                        if (!mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Synchronization Complete"),
                            backgroundColor: Colors.green,
                          ),
                        );
                      },
                      icon: const Icon(Icons.sync_rounded),
                      label: const Text(
                        "Sync Now",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF2563EB),
                        elevation: 0,
                        side: const BorderSide(
                          color: Color(0xFF2563EB),
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ),

              ],
            ),


            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [

                ChoiceChip(
                  showCheckmark: false,
                  avatar: const Icon(Icons.list, color: Colors.indigo),
                  label: const Text("All"),
                  selected: selectedFilter == "All",
                  selectedColor: Colors.indigo.shade50,
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: selectedFilter == "All"
                        ? Colors.indigo
                        : Colors.grey.shade300,
                  ),
                  labelStyle: TextStyle(
                    color: selectedFilter == "All"
                        ? Colors.indigo
                        : Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    selectedFilter = "All";
                    applyFilter();
                  },
                ),

                ChoiceChip(
                  showCheckmark: false,
                  avatar: const Icon(Icons.cloud_done, color: Colors.green),
                  label: const Text("Synced"),
                  selected: selectedFilter == "Synced",
                  selectedColor: Colors.green.shade50,
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: selectedFilter == "Synced"
                        ? Colors.green
                        : Colors.grey.shade300,
                  ),
                  labelStyle: TextStyle(
                    color: selectedFilter == "Synced"
                        ? Colors.green
                        : Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    selectedFilter = "Synced";
                    applyFilter();
                  },
                ),

                ChoiceChip(
                  showCheckmark: false,
                  avatar: const Icon(Icons.cloud_upload, color: Colors.orange),
                  label: const Text("Pending Sync"),
                  selected: selectedFilter == "Pending Sync",
                  selectedColor: Colors.orange.shade50,
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: selectedFilter == "Pending Sync"
                        ? Colors.orange
                        : Colors.grey.shade300,
                  ),
                  labelStyle: TextStyle(
                    color: selectedFilter == "Pending Sync"
                        ? Colors.orange
                        : Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    selectedFilter = "Pending Sync";
                    applyFilter();
                  },
                ),

                ChoiceChip(
                  showCheckmark: false,
                  avatar: const Icon(Icons.edit, color: Colors.blue),
                  label: const Text("Pending Update"),
                  selected: selectedFilter == "Pending Update",
                  selectedColor: Colors.blue.shade50,
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: selectedFilter == "Pending Update"
                        ? Colors.blue
                        : Colors.grey.shade300,
                  ),
                  labelStyle: TextStyle(
                    color: selectedFilter == "Pending Update"
                        ? Colors.blue
                        : Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    selectedFilter = "Pending Update";
                    applyFilter();
                  },
                ),

                ChoiceChip(
                  showCheckmark: false,
                  avatar: const Icon(Icons.delete, color: Colors.red),
                  label: const Text("Pending Delete"),
                  selected: selectedFilter == "Pending Delete",
                  selectedColor: Colors.red.shade50,
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: selectedFilter == "Pending Delete"
                        ? Colors.red
                        : Colors.grey.shade300,
                  ),
                  labelStyle: TextStyle(
                    color: selectedFilter == "Pending Delete"
                        ? Colors.red
                        : Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    selectedFilter = "Pending Delete";
                    applyFilter();
                  },
                ),

                ChoiceChip(
                  showCheckmark: false,
                  avatar: const Icon(Icons.warning_amber_rounded,
                      color: Colors.deepOrange),
                  label: const Text("Conflict"),
                  selected: selectedFilter == "Conflict",
                  selectedColor: Colors.deepOrange.shade50,
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: selectedFilter == "Conflict"
                        ? Colors.deepOrange
                        : Colors.grey.shade300,
                  ),
                  labelStyle: TextStyle(
                    color: selectedFilter == "Conflict"
                        ? Colors.deepOrange
                        : Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) {
                    selectedFilter = "Conflict";
                    applyFilter();
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: BlocBuilder<NotesBloc, NotesState>(
                builder: (context, state) {

                  if (state is NotesLoading) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (state is NotesError) {
                    return Center(
                      child: Text(state.message),
                    );
                  }

                  if (state is NotesLoaded) {

                    final allNotes = state.notes;

                    final notes = selectedFilter == "All"
                        ? allNotes
                        : allNotes.where(
                          (note) =>
                      note["sync_status"] == selectedFilter,
                    ).toList();

                    if (notes.isEmpty) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [

                            Icon(
                              Icons.note_alt_outlined,
                              size: 80,
                              color: Colors.grey,
                            ),

                            SizedBox(height: 15),

                            Text(
                              "No Notes Yet",
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            SizedBox(height: 10),

                            Text(
                              "Click 'Add Note' to create one.",
                            ),

                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: notes.length,
                      itemBuilder: (context, index) {

                        final note = notes[index];

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: Colors.blue.shade100,
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.blue.withOpacity(.06),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),

                          child: Row(
                            children: [

                              //--------------------------------------------------
                              // Left Icon
                              //--------------------------------------------------

                              Container(
                                height: 52,
                                width: 52,
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  note["sync_status"] == "Conflict"
                                      ? Icons.warning_amber_rounded
                                      : note["sync_status"] == "Pending Update"
                                      ? Icons.edit_note_rounded
                                      : note["sync_status"] == "Pending Delete"
                                      ? Icons.delete_outline_rounded
                                      : note["sync_status"] == "Pending Sync"
                                      ? Icons.cloud_upload_rounded
                                      : Icons.cloud_done_rounded,
                                  color: getStatusColor(
                                    note["sync_status"],
                                  ),
                                  size: 28,
                                ),
                              ),

                              const SizedBox(width: 16),

                              //--------------------------------------------------
                              // Middle Details
                              //--------------------------------------------------

                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [

                                    Text(
                                      note["title"],
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                      ),
                                    ),

                                    const SizedBox(height: 6),

                                    Text(
                                      note["description"],
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.grey.shade700,
                                        fontSize: 14,
                                      ),
                                    ),

                                    const SizedBox(height: 5),

                                    Text(
                                      formatDateTime(
                                        note["updated_at"],
                                      ),
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 12,
                                      ),
                                    ),

                                  ],
                                ),
                              ),

                              const SizedBox(width: 10),

                              //--------------------------------------------------
                              // Right Side
                              //--------------------------------------------------

                              Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.end,
                                children: [

                                  Container(
                                    padding:
                                    const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: getStatusColor(
                                        note["sync_status"],
                                      ).withOpacity(.15),
                                      borderRadius:
                                      BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      note["sync_status"],
                                      style: TextStyle(
                                        color: getStatusColor(
                                          note["sync_status"],
                                        ),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 10),

                                  Row(
                                    mainAxisSize:
                                    MainAxisSize.min,
                                    children: [

                                      if (note["sync_status"] !=
                                          "Conflict")
                                        InkWell(
                                          onTap: () =>
                                              showEditDialog(note),
                                          child: const Padding(
                                            padding:
                                            EdgeInsets.all(4),
                                            child: Icon(
                                              Icons.edit_outlined,
                                              size: 20,
                                              color: Colors.blue,
                                            ),
                                          ),
                                        ),

                                      const SizedBox(width: 8),

                                      InkWell(
                                        onTap: () =>
                                            deleteConfirmation(
                                              note["id"],
                                              note["server_id"],
                                            ),
                                        child: const Padding(
                                          padding:
                                          EdgeInsets.all(4),
                                          child: Icon(
                                            Icons.delete_outline,
                                            size: 20,
                                            color: Colors.red,
                                          ),
                                        ),
                                      ),

                                      if (note["sync_status"] ==
                                          "Conflict")
                                        InkWell(
                                          onTap: () =>
                                              showConflictDialog(
                                                note,
                                              ),
                                          child: const Padding(
                                            padding:
                                            EdgeInsets.only(
                                              left: 8,
                                            ),
                                            child: Icon(
                                              Icons.warning_amber_rounded,
                                              color:
                                              Colors.orange,
                                              size: 22,
                                            ),
                                          ),
                                        ),

                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  }

                  return const SizedBox();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
Color getStatusColor(String status) {
  switch (status) {
    case "Synced":
      return Colors.green;

    case "Pending Sync":
      return Colors.orange;

    case "Pending Update":
      return Colors.orange;

    case "Pending Delete":
      return Colors.red;

    case "Conflict":
      return Colors.deepOrange;

    default:
      return Colors.grey;
  }
}
String formatDateTime(String dateTime) {

  try {

    final parsedDate =
    DateTime.parse(dateTime);

    return DateFormat(
      "dd MMM yyyy, hh:mm a",
    ).format(parsedDate.toLocal());

  } catch (e) {

    return dateTime;
  }
}