// TODO Implement this library.import 'dart:convert';

import 'dart:convert';

import 'package:http/http.dart' as http;


import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:notes/Domain/Notes.dart';

class MockApiService {
  static const String baseUrl =
      "https://6a43ff456dba791499abba15.mockapi.io/api/v3/Notes";

  //-------------------------------------------------------
  // POST NOTE
  //-------------------------------------------------------

  Future<Notes?> postNote({
    required String title,
    required String description,
    required String syncStatus,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(baseUrl),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "title": title,
          "description": description,
          "sync_status": syncStatus,
          "updated_at": DateTime.now().toIso8601String(),
        }),
      );

      print("POST Status : ${response.statusCode}");
      print("POST Response : ${response.body}");

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);

        return Notes(
          serverId: data["id"],
          title: data["title"],
          description: data["description"],
          syncStatus: data["sync_status"],
          updatedAt: data["updated_at"],
        );
      }

      return null;
    } catch (e) {
      print("POST Error : $e");
      return null;
    }
  }

  //-------------------------------------------------------
// GET NOTES
//-------------------------------------------------------

  Future<List<Notes>> getNotes() async {
    try {
      final response = await http.get(
        Uri.parse(baseUrl),
      );

      print("GET Status : ${response.statusCode}");

      if (response.statusCode == 200) {

        final List data = jsonDecode(response.body);

        return data.map((e) {

          return Notes(
            serverId: e["id"],
            title: e["title"],
            description: e["description"],
            syncStatus: e["sync_status"],
            updatedAt: e["updated_at"],
          );

        }).toList();

      }

      throw Exception("Failed to fetch notes");

    } catch (e) {

      print("GET Error : $e");

      return [];

    }
  }

  //-------------------------------------------------------
  // UPDATE NOTE
  //-------------------------------------------------------

  Future<bool> updateNote(
      String serverId,
      Notes note,
      ) async
  {
    try {
      final response = await http.put(
        Uri.parse("$baseUrl/$serverId"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "title": note.title,
          "description": note.description,
          "sync_status": note.syncStatus,
          "updated_at": note.updatedAt,
        }),
      );

      print("PUT Status : ${response.statusCode}");
      print("PUT Response : ${response.body}");

      return response.statusCode == 200;
    } catch (e) {
      print("PUT Error : $e");
      return false;
    }
  }

  //-------------------------------------------------------
  // DELETE NOTE
  //-------------------------------------------------------

  Future<bool> deleteNote(String serverId) async {
    try {
      final response = await http.delete(
        Uri.parse("$baseUrl/$serverId"),
      );

      print("DELETE Status : ${response.statusCode}");

      return response.statusCode == 200;
    } catch (e) {
      print("DELETE Error : $e");
      return false;
    }
  }
}