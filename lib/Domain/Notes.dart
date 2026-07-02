class Notes {
  int? id;                  // SQLite ID
  String? serverId;         // MockAPI ID

  String title;
  String description;
  String syncStatus;
  String updatedAt;

  Notes({
    this.id,
    this.serverId,
    required this.title,
    required this.description,
    required this.syncStatus,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      "id": id,
      "server_id": serverId,
      "title": title,
      "description": description,
      "sync_status": syncStatus,
      "updated_at": updatedAt,
    };
  }

  factory Notes.fromMap(Map<String, dynamic> map) {
    return Notes(
      id: map["id"],
      serverId: map["server_id"],
      title: map["title"],
      description: map["description"],
      syncStatus: map["sync_status"],
      updatedAt: map["updated_at"],
    );
  }
}