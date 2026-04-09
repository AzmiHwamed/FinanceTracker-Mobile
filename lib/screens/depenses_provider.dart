import 'api_service.dart';
import 'depenses_model.dart';

/// Catégories de base (jamais supprimables / modifiables)
const List<String> categoriesBase = [
  'Alimentation', 'Transport', 'Factures', 'Shopping', 'Santé', 'Loisirs',
];

/// Provider connecté à la base de données via [api_service.dart].
/// Plus de données locales ou de démo : tout passe par le backend MySQL.
class DepensesProvider {
  final int userId;

  DepensesProvider({required this.userId});

  // ── Cache local mis à jour après chaque opération ────────────────────────
  List<Categorie> _categories = [];
  List<Depense> _depenses = [];

  List<Categorie> get categories => List.unmodifiable(_categories);
  List<String> get nomsCategories => _categories.map((c) => c.nom).toList();

  List<Depense> get depenses {
    final sorted = List<Depense>.from(_depenses);
    sorted.sort((a, b) => b.date.compareTo(a.date));
    return List.unmodifiable(sorted);
  }

  // ── Chargement initial ───────────────────────────────────────────────────

  Future<void> charger() async {
    _categories = await fetchCategories(userId);
    _depenses = await fetchDepenses(userId);
  }

  // ── CATEGORIES ───────────────────────────────────────────────────────────

  Future<void> ajouterCategorie(String nom) async {
    final nouvelle = await addCategorie(userId, nom);
    _categories.add(nouvelle);
  }

  Future<void> modifierCategorie(
      int catId, String ancienNom, String nouveauNom) async {
    await updateCategorie(userId, catId, ancienNom, nouveauNom);
    final i = _categories.indexWhere((c) => c.id == catId);
    if (i != -1) {
      _categories[i] =
          Categorie(id: catId, nom: nouveauNom, isDefault: _categories[i].isDefault);
    }
    // Mise à jour cache dépenses
    for (int j = 0; j < _depenses.length; j++) {
      if (_depenses[j].categorie == ancienNom) {
        _depenses[j] = _depenses[j].copyWith(categorie: nouveauNom);
      }
    }
  }

  Future<void> supprimerCategorie(int catId, String nomCat) async {
    await deleteCategorie(userId, catId);
    _categories.removeWhere((c) => c.id == catId);
    for (int j = 0; j < _depenses.length; j++) {
      if (_depenses[j].categorie == nomCat) {
        _depenses[j] = _depenses[j].copyWith(categorie: 'Autre');
      }
    }
  }

  // ── DÉPENSES ─────────────────────────────────────────────────────────────

  Future<Depense> ajouterDepense(Depense depense) async {
    final newId = await addDepense(userId, depense);
    final saved = depense.copyWith(id: newId.toString());
    _depenses.add(saved);
    return saved;
  }

  Future<void> modifierDepense(Depense updated) async {
    await updateDepense(userId, updated);
    final i = _depenses.indexWhere((d) => d.id == updated.id);
    if (i != -1) _depenses[i] = updated;
  }

  Future<void> supprimerDepense(String id) async {
    await deleteDepense(userId, id);
    _depenses.removeWhere((d) => d.id == id);
  }

  // ── STATS ─────────────────────────────────────────────────────────────────

  double get totalMoisCourant {
    final now = DateTime.now();
    return _depenses
        .where((d) => d.date.month == now.month && d.date.year == now.year)
        .fold(0.0, (s, d) => s + d.montant);
  }

  int get nombreDepensesMois {
    final now = DateTime.now();
    return _depenses
        .where((d) => d.date.month == now.month && d.date.year == now.year)
        .length;
  }

  double get moyenneMois {
    final n = nombreDepensesMois;
    return n == 0 ? 0 : totalMoisCourant / n;
  }

  Map<String, double> get totauxParCategorie {
    final Map<String, double> totaux = {};
    for (final d in _depenses) {
      totaux[d.categorie] = (totaux[d.categorie] ?? 0) + d.montant;
    }
    return totaux;
  }
}