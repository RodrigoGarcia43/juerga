enum PlayMode { points, drinks, mixed }

PlayMode playModeFrom(String? s) =>
    PlayMode.values.firstWhere((m) => m.name == s, orElse: () => PlayMode.mixed);

class Player {
  final String id;
  String? name; // null => "Jugador N"
  int avatar; // 0..kAvatarCount-1
  int number;
  String? memoryId;

  Player({
    required this.id,
    this.name,
    required this.avatar,
    required this.number,
    this.memoryId,
  });

  bool get isDefault => name == null || name!.trim().isEmpty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'avatar': avatar,
        'number': number,
        'memoryId': memoryId,
      };

  factory Player.fromJson(Map<String, dynamic> j) => Player(
        id: j['id'],
        name: j['name'],
        avatar: j['avatar'] ?? 0,
        number: j['number'] ?? 1,
        memoryId: j['memoryId'],
      );
}

class SavedPlayer {
  final String id;
  String name;
  int avatar;

  SavedPlayer({required this.id, required this.name, required this.avatar});

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'avatar': avatar};

  factory SavedPlayer.fromJson(Map<String, dynamic> j) =>
      SavedPlayer(id: j['id'], name: j['name'], avatar: j['avatar'] ?? 0);
}

class GameRecord {
  final String gameId;
  final Map<String, int> points;
  final DateTime at;

  GameRecord({required this.gameId, required this.points, required this.at});

  Map<String, dynamic> toJson() =>
      {'gameId': gameId, 'points': points, 'at': at.toIso8601String()};

  factory GameRecord.fromJson(Map<String, dynamic> j) => GameRecord(
        gameId: j['gameId'],
        points: (j['points'] as Map).map((k, v) => MapEntry(k as String, (v as num).toInt())),
        at: DateTime.tryParse(j['at'] ?? '') ?? DateTime.now(),
      );
}

class Session {
  List<Player> players;
  Map<String, int> scores;
  List<GameRecord> history;
  Map<String, List<int>> used;
  PlayMode mode;
  DateTime started;

  Session({
    required this.players,
    required this.scores,
    required this.history,
    required this.used,
    required this.mode,
    required this.started,
  });

  Map<String, dynamic> toJson() => {
        'players': players.map((p) => p.toJson()).toList(),
        'scores': scores,
        'history': history.map((h) => h.toJson()).toList(),
        'used': used,
        'mode': mode.name,
        'started': started.toIso8601String(),
      };

  factory Session.fromJson(Map<String, dynamic> j) => Session(
        players: (j['players'] as List).map((e) => Player.fromJson(Map<String, dynamic>.from(e))).toList(),
        scores: (j['scores'] as Map).map((k, v) => MapEntry(k as String, (v as num).toInt())),
        history: (j['history'] as List? ?? [])
            .map((e) => GameRecord.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        used: (j['used'] as Map? ?? {})
            .map((k, v) => MapEntry(k as String, (v as List).map((e) => (e as num).toInt()).toList())),
        mode: playModeFrom(j['mode']),
        started: DateTime.tryParse(j['started'] ?? '') ?? DateTime.now(),
      );
}
