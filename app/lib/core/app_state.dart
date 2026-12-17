import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'scoring.dart';

const int kAvatarCount = 30;
const int kMaxPlayers = 20;
const int kMinPlayers = 2;

String avatarAsset(int i) => 'assets/avatars/a${(i + 1).toString().padLeft(2, '0')}.png';

final Random rng = Random();

String newId() =>
    '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${rng.nextInt(1 << 30).toRadixString(36)}';

class AppState extends ChangeNotifier {
  static String langStatic = 'es';
  static PlayMode modeStatic = PlayMode.mixed;

  SharedPreferences? _prefs;
  String lang = 'es';
  bool invertTilt = false;
  bool sound = true;
  PlayMode defaultMode = PlayMode.mixed;
  List<SavedPlayer> memory = [];
  Session? session;
  Map<String, Map<String, dynamic>> gameConfigs = {};

  // ---------------------------------------------------------------- carga
  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final p = _prefs!;
    final s = p.getString('settings');
    if (s != null) {
      final j = jsonDecode(s);
      lang = j['lang'] ?? 'es';
      invertTilt = j['invertTilt'] ?? false;
      sound = j['sound'] ?? true;
      defaultMode = playModeFrom(j['mode']);
    }
    final m = p.getString('memory');
    if (m != null) {
      memory = (jsonDecode(m) as List).map((e) => SavedPlayer.fromJson(Map<String, dynamic>.from(e))).toList();
    }
    final ss = p.getString('session');
    if (ss != null) {
      try {
        session = Session.fromJson(Map<String, dynamic>.from(jsonDecode(ss)));
      } catch (_) {
        session = null;
      }
    }
    final c = p.getString('configs');
    if (c != null) {
      gameConfigs = (jsonDecode(c) as Map)
          .map((k, v) => MapEntry(k as String, Map<String, dynamic>.from(v as Map)));
    }
    langStatic = lang;
    modeStatic = session?.mode ?? defaultMode;
  }

  void _saveSettings() => _prefs?.setString(
      'settings',
      jsonEncode({'lang': lang, 'invertTilt': invertTilt, 'sound': sound, 'mode': defaultMode.name}));
  void _saveMemory() => _prefs?.setString('memory', jsonEncode(memory.map((e) => e.toJson()).toList()));
  void saveSession() {
    if (session == null) {
      _prefs?.remove('session');
    } else {
      _prefs?.setString('session', jsonEncode(session!.toJson()));
    }
  }

  // ------------------------------------------------------------- ajustes
  void setLang(String l) {
    lang = l;
    langStatic = l;
    _saveSettings();
    notifyListeners();
  }

  void setInvertTilt(bool v) {
    invertTilt = v;
    _saveSettings();
    notifyListeners();
  }

  void setSound(bool v) {
    sound = v;
    _saveSettings();
    notifyListeners();
  }

  void setDefaultMode(PlayMode m) {
    defaultMode = m;
    _saveSettings();
    notifyListeners();
  }

  PlayMode get mode => session?.mode ?? defaultMode;

  void setSessionMode(PlayMode m) {
    if (session == null) return;
    session!.mode = m;
    modeStatic = m;
    defaultMode = m;
    _saveSettings();
    saveSession();
    notifyListeners();
  }

  Map<String, dynamic> configFor(String gameId) => gameConfigs.putIfAbsent(gameId, () => {});

  void saveConfig(String gameId, Map<String, dynamic> cfg) {
    gameConfigs[gameId] = cfg;
    _prefs?.setString('configs', jsonEncode(gameConfigs));
  }

  // ------------------------------------------------------------- memoria
  SavedPlayer addMemory(String name, int avatar) {
    final sp = SavedPlayer(id: newId(), name: name.trim(), avatar: avatar);
    memory.add(sp);
    _saveMemory();
    notifyListeners();
    return sp;
  }

  void updateMemory(SavedPlayer sp, {String? name, int? avatar}) {
    if (name != null) sp.name = name.trim();
    if (avatar != null) sp.avatar = avatar;
    _saveMemory();
    notifyListeners();
  }

  void deleteMemory(SavedPlayer sp) {
    memory.removeWhere((e) => e.id == sp.id);
    for (final p in session?.players ?? <Player>[]) {
      if (p.memoryId == sp.id) p.memoryId = null;
    }
    _saveMemory();
    saveSession();
    notifyListeners();
  }

  SavedPlayer? memoryById(String? id) {
    if (id == null) return null;
    for (final m in memory) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// Sincroniza un jugador con la memoria: si tiene nombre propio se guarda
  /// (o se actualiza) en memoria. Si se borra el nombre, vuelve a "Jugador N"
  /// y se desvincula (la memoria solo se borra desde su sección).
  void syncPlayerToMemory(Player p) {
    if (p.isDefault) {
      p.name = null;
      p.memoryId = null;
    } else {
      final existing = memoryById(p.memoryId) ??
          memory.where((m) => m.name.toLowerCase() == p.name!.trim().toLowerCase()).firstOrNull;
      if (existing != null) {
        existing.name = p.name!.trim();
        existing.avatar = p.avatar;
        p.memoryId = existing.id;
      } else {
        final sp = SavedPlayer(id: newId(), name: p.name!.trim(), avatar: p.avatar);
        memory.add(sp);
        p.memoryId = sp.id;
      }
      _saveMemory();
    }
    saveSession();
    notifyListeners();
  }

  // ------------------------------------------------------------ jugadores
  static int freeAvatar(List<Player> players, {int? prefer}) {
    final used = players.map((p) => p.avatar).toSet();
    if (prefer != null && !used.contains(prefer)) return prefer;
    final free = [for (var i = 0; i < kAvatarCount; i++) if (!used.contains(i)) i];
    if (free.isEmpty) return rng.nextInt(kAvatarCount);
    return free[rng.nextInt(free.length)];
  }

  static int freeNumber(List<Player> players) {
    final used = players.where((p) => p.isDefault).map((p) => p.number).toSet();
    var n = 1;
    while (used.contains(n)) {
      n++;
    }
    return n;
  }

  static Player newDefaultPlayer(List<Player> players) =>
      Player(id: newId(), avatar: freeAvatar(players), number: freeNumber(players));

  static Player playerFromMemory(SavedPlayer sp, List<Player> players) => Player(
        id: newId(),
        name: sp.name,
        avatar: freeAvatar(players, prefer: sp.avatar),
        number: freeNumber(players),
        memoryId: sp.id,
      );

  // --------------------------------------------------------------- sesión
  void startSession(List<Player> players, PlayMode mode) {
    session = Session(
      players: players,
      scores: {for (final p in players) p.id: 0},
      history: [],
      used: {},
      mode: mode,
      started: DateTime.now(),
    );
    modeStatic = mode;
    defaultMode = mode;
    _saveSettings();
    saveSession();
    notifyListeners();
  }

  void endSession() {
    session = null;
    saveSession();
    notifyListeners();
  }

  void sessionPlayersChanged() {
    final s = session;
    if (s == null) return;
    for (final p in s.players) {
      s.scores.putIfAbsent(p.id, () => 0);
    }
    s.scores.removeWhere((id, _) => !s.players.any((p) => p.id == id));
    saveSession();
    notifyListeners();
  }

  Player? playerById(String id) {
    for (final p in session?.players ?? <Player>[]) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Aplica los puntos de un juego a la sesión.
  Map<String, int> applyResult(String gameId, Map<String, num> raw) {
    final s = session;
    if (s == null) return {};
    final filtered = {
      for (final p in s.players) p.id: raw[p.id] ?? 0,
    };
    final pts = rankPoints(filtered);
    pts.forEach((id, v) => s.scores[id] = (s.scores[id] ?? 0) + v);
    s.history.add(GameRecord(gameId: gameId, points: pts, at: DateTime.now()));
    saveSession();
    notifyListeners();
    return pts;
  }

  List<Player> get ranking {
    final s = session;
    if (s == null) return [];
    final list = [...s.players];
    list.sort((a, b) => (s.scores[b.id] ?? 0).compareTo(s.scores[a.id] ?? 0));
    return list;
  }

  // ----------------------------------------------------- mazos sin repetir
  /// Saca un índice al azar de [0, length) que no haya salido en la sesión
  /// para esta clave. Si ya salieron todos, se limpia y vuelve a empezar.
  int draw(String key, int length) {
    if (length <= 0) return 0;
    final s = session;
    if (s == null) return rng.nextInt(length);
    final used = s.used.putIfAbsent(key, () => []);
    if (used.length >= length) used.clear();
    final usedSet = used.toSet();
    final free = [for (var i = 0; i < length; i++) if (!usedSet.contains(i)) i];
    final pick = free[rng.nextInt(free.length)];
    used.add(pick);
    saveSession();
    return pick;
  }

  /// Igual que [draw] pero entre varias categorías a la vez. Devuelve
  /// (categoría, índice). Si se agotan todas las seleccionadas, las limpia.
  (String, int) drawFromCategories(String prefix, Map<String, int> lengths) {
    final s = session;
    final keys = lengths.keys.where((k) => lengths[k]! > 0).toList();
    if (keys.isEmpty) return ('', 0);
    List<(String, int)> pool() {
      final out = <(String, int)>[];
      for (final k in keys) {
        final used = (s?.used['$prefix:$k'] ?? const <int>[]).toSet();
        for (var i = 0; i < lengths[k]!; i++) {
          if (!used.contains(i)) out.add((k, i));
        }
      }
      return out;
    }

    var free = pool();
    if (free.isEmpty) {
      for (final k in keys) {
        s?.used.remove('$prefix:$k');
      }
      free = pool();
    }
    final pick = free[rng.nextInt(free.length)];
    s?.used.putIfAbsent('$prefix:${pick.$1}', () => []).add(pick.$2);
    saveSession();
    return pick;
  }

  /// Devuelve un índice al mazo (por ejemplo, una palabra pasada en pecera).
  void undraw(String key, int index) {
    session?.used[key]?.remove(index);
    saveSession();
  }
}
