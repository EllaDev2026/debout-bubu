// Le dépôt est le seul fichier qui sait où sont rangées les données.
// Pour passer à SQLite ou Supabase plus tard, on écrit un autre Depot : les écrans ne changent pas.
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

abstract class Depot {
  Map<String, dynamic>? lire();
  Future<void> ecrire(Map<String, dynamic> donnees);
}

class DepotLocal implements Depot {
  final SharedPreferences _p;
  DepotLocal(this._p);
  static const _cle = 'debout_bubu_v1';
  @override
  Map<String, dynamic>? lire() {
    final s = _p.getString(_cle);
    if (s == null) return null;
    try {
      return jsonDecode(s) as Map<String, dynamic>;
    } on FormatException {
      return null;
    }
  }
  @override
  Future<void> ecrire(Map<String, dynamic> donnees) => _p.setString(_cle, jsonEncode(donnees));
}

class DepotMemoire implements Depot {
  Map<String, dynamic>? _d;
  DepotMemoire([this._d]);
  @override
  Map<String, dynamic>? lire() => _d;
  @override
  Future<void> ecrire(Map<String, dynamic> donnees) async => _d = donnees;
}
