import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'depenses_model.dart';

/// Adresse du backend — à changer si besoin
const String _baseUrl = 'http://192.168.100.13:3000';

/// Durée max pour chaque requête
const _timeout = Duration(seconds: 10);

/// Modèle léger pour une catégorie venant de la base
class Categorie {
  final int id;
  final String nom;
  final bool isDefault;

  const Categorie({required this.id, required this.nom, required this.isDefault});

  factory Categorie.fromJson(Map<String, dynamic> j) => Categorie(
        id: j['id'] as int,
        nom: j['nom'] as String,
        isDefault: j['is_default'] == 1 || j['is_default'] == true,
      );
}

/// Toutes les erreurs remontent avec ce message lisible
class ApiException implements Exception {
  final String message;
  const ApiException(this.message);
  @override
  String toString() => message;
}

Map<String, String> get _headers => {'Content-Type': 'application/json'};

/// Décode la réponse et lève une ApiException si erreur HTTP
Map<String, dynamic> _decode(http.Response r) {
  try {
    final body = jsonDecode(r.body) as Map<String, dynamic>;
    if (r.statusCode >= 400) {
      throw ApiException(body['message'] ?? 'Erreur ${r.statusCode}');
    }
    return body;
  } on FormatException {
    throw ApiException('Réponse invalide du serveur (${r.statusCode})');
  }
}

/// Wrapper qui catch les erreurs réseau communes
Future<T> _safeCall<T>(Future<T> Function() fn) async {
  try {
    return await fn();
  } on ApiException {
    rethrow;
  } on SocketException {
    throw const ApiException('Impossible de joindre le serveur.\nVérifiez votre connexion Wi-Fi.');
  } on HttpException {
    throw const ApiException('Erreur HTTP inattendue.');
  } on FormatException {
    throw const ApiException('Réponse invalide du serveur.');
  } catch (e) {
    throw ApiException('Erreur inattendue : $e');
  }
}

// ─────────────────────────────────────────────────────────────
// CATEGORIES
// ─────────────────────────────────────────────────────────────

Future<List<Categorie>> fetchCategories(int userId) => _safeCall(() async {
      final r = await http
          .get(
            Uri.parse('$_baseUrl/categories?user_id=$userId'),
            headers: _headers,
          )
          .timeout(_timeout,
              onTimeout: () =>
                  throw const ApiException('Délai dépassé — serveur trop lent.'));

      if (r.statusCode != 200) {
        throw ApiException('Impossible de charger les catégories (${r.statusCode})');
      }
      final list = jsonDecode(r.body) as List<dynamic>;
      return list
          .map((e) => Categorie.fromJson(e as Map<String, dynamic>))
          .toList();
    });

Future<Categorie> addCategorie(int userId, String nom) => _safeCall(() async {
      final r = await http
          .post(
            Uri.parse('$_baseUrl/categories'),
            headers: _headers,
            body: jsonEncode({'user_id': userId, 'nom': nom}),
          )
          .timeout(_timeout,
              onTimeout: () =>
                  throw const ApiException('Délai dépassé — serveur trop lent.'));

      final body = _decode(r);
      return Categorie(id: body['id'] as int, nom: nom, isDefault: false);
    });

Future<void> updateCategorie(
        int userId, int catId, String ancienNom, String nouveauNom) =>
    _safeCall(() async {
      final r = await http
          .put(
            Uri.parse('$_baseUrl/categories/$catId'),
            headers: _headers,
            body: jsonEncode({
              'user_id': userId,
              'ancien_nom': ancienNom,
              'nouveau_nom': nouveauNom,
            }),
          )
          .timeout(_timeout,
              onTimeout: () =>
                  throw const ApiException('Délai dépassé — serveur trop lent.'));
      _decode(r);
    });

Future<void> deleteCategorie(int userId, int catId) => _safeCall(() async {
      final r = await http
          .delete(
            Uri.parse('$_baseUrl/categories/$catId?user_id=$userId'),
            headers: _headers,
          )
          .timeout(_timeout,
              onTimeout: () =>
                  throw const ApiException('Délai dépassé — serveur trop lent.'));
      _decode(r);
    });

// ─────────────────────────────────────────────────────────────
// DÉPENSES
// ─────────────────────────────────────────────────────────────

Future<List<Depense>> fetchDepenses(int userId) => _safeCall(() async {
      final r = await http
          .get(
            Uri.parse('$_baseUrl/depenses?user_id=$userId'),
            headers: _headers,
          )
          .timeout(_timeout,
              onTimeout: () =>
                  throw const ApiException('Délai dépassé — serveur trop lent.'));

      if (r.statusCode != 200) {
        throw ApiException('Impossible de charger les dépenses (${r.statusCode})');
      }
      final list = jsonDecode(r.body) as List<dynamic>;
      return list
          .map((e) => Depense.fromJson(e as Map<String, dynamic>))
          .toList();
    });

Future<int> addDepense(int userId, Depense d) => _safeCall(() async {
      final r = await http
          .post(
            Uri.parse('$_baseUrl/depenses'),
            headers: _headers,
            body: jsonEncode({
              'user_id': userId,
              'description': d.description,
              'montant': d.montant,
              'categorie': d.categorie,
              'date':
                  '${d.date.year}-${d.date.month.toString().padLeft(2, '0')}-${d.date.day.toString().padLeft(2, '0')}',
              'paiement': d.paiement,
              'notes': d.notes,
            }),
          )
          .timeout(_timeout,
              onTimeout: () =>
                  throw const ApiException('Délai dépassé — serveur trop lent.'));

      final body = _decode(r);
      return body['id'] as int;
    });

Future<void> updateDepense(int userId, Depense d) => _safeCall(() async {
      final r = await http
          .put(
            Uri.parse('$_baseUrl/depenses/${d.id}'),
            headers: _headers,
            body: jsonEncode({
              'user_id': userId,
              'description': d.description,
              'montant': d.montant,
              'categorie': d.categorie,
              'date':
                  '${d.date.year}-${d.date.month.toString().padLeft(2, '0')}-${d.date.day.toString().padLeft(2, '0')}',
              'paiement': d.paiement,
              'notes': d.notes,
            }),
          )
          .timeout(_timeout,
              onTimeout: () =>
                  throw const ApiException('Délai dépassé — serveur trop lent.'));
      _decode(r);
    });

Future<void> deleteDepense(int userId, String depenseId) =>
    _safeCall(() async {
      final r = await http
          .delete(
            Uri.parse('$_baseUrl/depenses/$depenseId?user_id=$userId'),
            headers: _headers,
          )
          .timeout(_timeout,
              onTimeout: () =>
                  throw const ApiException('Délai dépassé — serveur trop lent.'));
      _decode(r);
    });

// ─────────────────────────────────────────────────────────────
// CLASSIFIER IA
// ─────────────────────────────────────────────────────────────

Future<String?> classifierDepense(
    String description, List<String> categories) async {
  try {
    final r = await http
        .post(
          Uri.parse('$_baseUrl/classifier'),
          headers: _headers,
          body: jsonEncode({
            'description': description,
            'categories': categories,
          }),
        )
        .timeout(const Duration(seconds: 6));

    if (r.statusCode == 200) {
      final body = jsonDecode(r.body) as Map<String, dynamic>;
      return body['suggestion'] as String?;
    }
  } catch (_) {}
  return null;
}