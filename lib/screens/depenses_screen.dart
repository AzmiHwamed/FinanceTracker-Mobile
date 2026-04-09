import 'package:flutter/material.dart';
import 'api_service.dart';
import 'depenses_provider.dart';
import 'depenses_model.dart';

class DepensesScreen extends StatefulWidget {
  final int userId;
  const DepensesScreen({super.key, required this.userId});

  @override
  State<DepensesScreen> createState() => _DepensesScreenState();
}

class _DepensesScreenState extends State<DepensesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late DepensesProvider _provider;
  bool _loading = true;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() => setState(() {}));
    _provider = DepensesProvider(userId: widget.userId);
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _loading = true;
      _erreur = null;
    });
    try {
      await _provider.charger();
    } catch (e) {
      _erreur = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5FA),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF6B48FF)))
            : _erreur != null
                ? _ErreurView(message: _erreur!, onRetry: _charger)
                : Column(
                    children: [
                      // ── Header ─────────────────────────────────────────
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Dépenses',
                                style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1A1A2E))),
                            GestureDetector(
                              onTap: _charger,
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.grey.shade200),
                                ),
                                child: const Icon(Icons.refresh_rounded,
                                    size: 18, color: Color(0xFF6B48FF)),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ── Tab Bar ────────────────────────────────────────
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: TabBar(
                            controller: _tabController,
                            indicator: BoxDecoration(
                              color: const Color(0xFF6B48FF),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            indicatorSize: TabBarIndicatorSize.tab,
                            labelColor: Colors.white,
                            unselectedLabelColor: Colors.grey,
                            labelStyle: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w500),
                            tabs: [
                              Tab(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: const [
                                    Icon(Icons.add, size: 16),
                                    SizedBox(width: 6),
                                    Text('Ajouter'),
                                  ],
                                ),
                              ),
                              Tab(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.list_rounded, size: 16),
                                    const SizedBox(width: 6),
                                    Text('Liste (${_provider.depenses.length})'),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // ── Tab Views ──────────────────────────────────────
                      Expanded(
                        child: TabBarView(
                          controller: _tabController,
                          children: [
                            _AjouterTab(
                              provider: _provider,
                              onAdded: () {
                                setState(() {});
                                _tabController.animateTo(1);
                              },
                            ),
                            _ListeTab(
                              provider: _provider,
                              onChanged: () => setState(() {}),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
      ),
      bottomNavigationBar: _BottomNav(currentIndex: 1),
    );
  }
}

// ── Vue erreur ─────────────────────────────────────────────────────────────
class _ErreurView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErreurView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 56, color: Colors.grey),
              const SizedBox(height: 16),
              Text('Impossible de se connecter au serveur',
                  style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
                  textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(message,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  textAlign: TextAlign.center),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Réessayer'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6B48FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      );
}

// ════════════════════════════════════════════════════════════════════════════
// ONGLET AJOUTER
// ════════════════════════════════════════════════════════════════════════════

class _AjouterTab extends StatefulWidget {
  final DepensesProvider provider;
  final VoidCallback onAdded;
  const _AjouterTab({required this.provider, required this.onAdded});

  @override
  State<_AjouterTab> createState() => _AjouterTabState();
}

class _AjouterTabState extends State<_AjouterTab> {
  final _montantCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _nouvelleCatCtrl = TextEditingController();

  String? _categorie;
  String _paiement = 'Carte';
  DateTime _date = DateTime.now();
  bool _isLoading = false;
  bool _isIaLoading = false;
  String? _suggestionIA;
  bool _showNouvelleCategorie = false;

  static const _catBase = [
    {'label': 'Alimentation', 'icon': Icons.restaurant_menu_rounded, 'color': Color(0xFF6B48FF)},
    {'label': 'Transport',    'icon': Icons.directions_car_rounded,   'color': Color(0xFF1E88E5)},
    {'label': 'Factures',     'icon': Icons.bolt_rounded,             'color': Color(0xFFFF9800)},
    {'label': 'Shopping',     'icon': Icons.shopping_bag_rounded,     'color': Color(0xFFE91E63)},
    {'label': 'Santé',        'icon': Icons.favorite_rounded,         'color': Color(0xFF4CAF50)},
    {'label': 'Loisirs',      'icon': Icons.movie_filter_rounded,     'color': Color(0xFF9C27B0)},
  ];

  static const _paiements = ['Carte', 'Espèces', 'Virement', 'D17'];

  Future<void> _classifierIA(String desc) async {
    if (desc.trim().length < 3) return;
    setState(() {
      _isIaLoading = true;
      _suggestionIA = null;
    });
    try {
      final s = await classifierDepense(desc, widget.provider.nomsCategories);
      if (s != null) {
        final matched = widget.provider.nomsCategories.firstWhere(
          (c) => c.toLowerCase() == s.toLowerCase(),
          orElse: () => '',
        );
        setState(() => _suggestionIA = matched.isNotEmpty ? matched : s);
      } else {
        _suggestionLocale(desc);
      }
    } catch (_) {
      _suggestionLocale(desc);
    } finally {
      if (mounted) setState(() => _isIaLoading = false);
    }
  }

  void _suggestionLocale(String t) {
    t = t.toLowerCase();
    String? s;
    if (t.contains('monoprix') || t.contains('carrefour') || t.contains('café') ||
        t.contains('resto') || t.contains('pizza') || t.contains('burger')) s = 'Alimentation';
    else if (t.contains('uber') || t.contains('taxi') || t.contains('shell') ||
        t.contains('essence') || t.contains('stb')) s = 'Transport';
    else if (t.contains('netflix') || t.contains('spotify') || t.contains('cinéma')) s = 'Loisirs';
    else if (t.contains('jumia') || t.contains('zara') || t.contains('shopping')) s = 'Shopping';
    else if (t.contains('pharmacie') || t.contains('clinique')) s = 'Santé';
    else if (t.contains('steg') || t.contains('sonede') || t.contains('facture')) s = 'Factures';
    setState(() => _suggestionIA = s);
  }

  Future<void> _choisirDate() async {
    final p = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (p != null) setState(() => _date = p);
  }

  Future<void> _ajouterCategorie() async {
    final nom = _nouvelleCatCtrl.text.trim();
    if (nom.isEmpty) return;
    try {
      await widget.provider.ajouterCategorie(nom);
      setState(() {
        _categorie = nom;
        _showNouvelleCategorie = false;
        _nouvelleCatCtrl.clear();
      });
      _snack('✅ Catégorie "$nom" ajoutée !');
    } on ApiException catch (e) {
      _snack(e.message, isError: true);
    }
  }

  Future<void> _ajouter() async {
    final montant = double.tryParse(_montantCtrl.text.trim().replaceAll(',', '.'));
    if (montant == null || montant <= 0) return _snack('Montant invalide', isError: true);
    if (_descCtrl.text.trim().isEmpty) return _snack('Description requise', isError: true);
    if (_categorie == null) return _snack('Choisissez une catégorie', isError: true);

    setState(() => _isLoading = true);
    try {
      await widget.provider.ajouterDepense(Depense(
        id: '0',
        description: _descCtrl.text.trim(),
        montant: montant,
        categorie: _categorie!,
        date: _date,
        paiement: _paiement,
        notes: _notesCtrl.text.trim(),
      ));
      _montantCtrl.clear();
      _descCtrl.clear();
      _notesCtrl.clear();
      setState(() {
        _categorie = null;
        _paiement = 'Carte';
        _date = DateTime.now();
        _suggestionIA = null;
      });
      _snack('✅ Dépense ajoutée !');
      widget.onAdded();
    } on ApiException catch (e) {
      _snack(e.message, isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      backgroundColor: isError ? Colors.red : const Color(0xFF2E7D32),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  void dispose() {
    _montantCtrl.dispose();
    _descCtrl.dispose();
    _notesCtrl.dispose();
    _nouvelleCatCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Montant
          _label('Montant *'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _montantCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E)),
            textAlign: TextAlign.center,
            decoration: _inputDeco(
              hintText: '0,000 DT',
              suffix: 'DT',
              prefix: Icon(Icons.attach_money_rounded, color: Colors.grey.shade400),
            ),
          ),
          const SizedBox(height: 16),

          // Description + IA
          _label('Description *'),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: TextFormField(
                controller: _descCtrl,
                decoration: _inputDeco(hintText: 'Ex : Monoprix Lac'),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: _isIaLoading ? null : () => _classifierIA(_descCtrl.text),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFF6B48FF), Color(0xFFAB6BFF)]),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: _isIaLoading
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.auto_awesome, color: Colors.white, size: 22),
              ),
            ),
          ]),

          // Suggestion IA
          if (_suggestionIA != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF6B48FF).withOpacity(0.06),
                borderRadius: BorderRadius.circular(12),
                border:
                    Border.all(color: const Color(0xFF6B48FF).withOpacity(0.2)),
              ),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6B48FF).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.auto_awesome,
                      size: 14, color: Color(0xFF6B48FF)),
                ),
                const SizedBox(width: 10),
                Expanded(
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Suggestion IA',
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF6B48FF))),
                    Text('Catégorie suggérée : $_suggestionIA',
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFF1A1A2E))),
                  ],
                )),
                TextButton(
                  onPressed: () async {
                    if (!widget.provider.nomsCategories.contains(_suggestionIA)) {
                      try {
                        await widget.provider.ajouterCategorie(_suggestionIA!);
                      } catch (_) {}
                    }
                    setState(() => _categorie = _suggestionIA);
                    _snack('✨ Appliqué : $_suggestionIA');
                  },
                  child: const Text('Appliquer',
                      style: TextStyle(
                          color: Color(0xFF6B48FF),
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                ),
              ]),
            ),
          ],
          const SizedBox(height: 20),

          // Catégories
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _label('Catégorie *'),
              GestureDetector(
                onTap: () =>
                    setState(() => _showNouvelleCategorie = !_showNouvelleCategorie),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6B48FF).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(children: const [
                    Icon(Icons.add, size: 14, color: Color(0xFF6B48FF)),
                    SizedBox(width: 4),
                    Text('Nouvelle',
                        style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF6B48FF),
                            fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (_showNouvelleCategorie) ...[
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _nouvelleCatCtrl,
                  decoration: _inputDeco(hintText: 'Nom de la catégorie'),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: _ajouterCategorie,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6B48FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                child: const Text('Ajouter', style: TextStyle(fontSize: 13)),
              ),
            ]),
            const SizedBox(height: 10),
          ],

          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: widget.provider.nomsCategories.map((label) {
              final base = _catBase.firstWhere(
                (c) => c['label'] == label,
                orElse: () => {
                  'label': label,
                  'icon': Icons.label_rounded,
                  'color': const Color(0xFF607D8B)
                },
              );
              final color = base['color'] as Color;
              final icon = base['icon'] as IconData;
              final sel = _categorie == label;
              return GestureDetector(
                onTap: () => setState(() => _categorie = label),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: sel ? color.withOpacity(0.12) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: sel ? color : Colors.grey.shade200,
                        width: sel ? 1.5 : 1),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(icon,
                        size: 16,
                        color: sel ? color : Colors.grey.shade500),
                    const SizedBox(width: 6),
                    Text(label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              sel ? FontWeight.w600 : FontWeight.w400,
                          color: sel ? color : Colors.grey.shade700,
                        )),
                  ]),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          // Date & Paiement
          Row(children: [
            Expanded(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Date'),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _choisirDate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(children: [
                      Icon(Icons.calendar_today_rounded,
                          size: 16, color: Colors.grey.shade500),
                      const SizedBox(width: 8),
                      Text(
                          '${_date.day} ${_moisAbbr(_date.month)} ${_date.year}',
                          style: const TextStyle(
                              fontSize: 13, color: Color(0xFF1A1A2E))),
                    ]),
                  ),
                ),
              ],
            )),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Paiement'),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: DropdownButton<String>(
                    value: _paiement,
                    isExpanded: true,
                    underline: const SizedBox(),
                    style: const TextStyle(
                        fontSize: 13, color: Color(0xFF1A1A2E)),
                    items: _paiements
                        .map((p) => DropdownMenuItem(
                              value: p,
                              child: Row(children: [
                                Icon(_paiementIcon(p),
                                    size: 16, color: Colors.grey.shade500),
                                const SizedBox(width: 6),
                                Text(p),
                              ]),
                            ))
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _paiement = v ?? 'Carte'),
                  ),
                ),
              ],
            )),
          ]),
          const SizedBox(height: 16),

          // Notes
          _label('Notes (Optionnel)'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _notesCtrl,
            maxLines: 3,
            decoration: _inputDeco(hintText: 'Courses hebdomadaires...'),
          ),
          const SizedBox(height: 24),

          // Bouton ajouter
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              onTap: _isLoading ? null : _ajouter,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 54,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFF6B48FF), Color(0xFFAB6BFF)]),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6B48FF).withOpacity(0.35),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    )
                  ],
                ),
                child: Center(
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5))
                      : const Text('Ajouter la dépense',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String t) => Text(t,
      style: const TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 13,
          color: Color(0xFF1A1A2E)));

  InputDecoration _inputDeco(
          {String hintText = '', String? suffix, Widget? prefix}) =>
      InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
        suffixText: suffix,
        suffixStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF6B48FF)),
        prefixIcon: prefix,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade200)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade200)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
                const BorderSide(color: Color(0xFF6B48FF), width: 1.5)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      );

  String _moisAbbr(int m) {
    const mois = [
      'jan', 'fév', 'mars', 'avr', 'mai', 'juin',
      'juil', 'août', 'sept', 'oct', 'nov', 'déc'
    ];
    return mois[m - 1];
  }

  IconData _paiementIcon(String p) {
    switch (p) {
      case 'Carte':    return Icons.credit_card_rounded;
      case 'Espèces':  return Icons.payments_rounded;
      case 'Virement': return Icons.account_balance_rounded;
      case 'D17':      return Icons.phone_android_rounded;
      default:         return Icons.payment_rounded;
    }
  }
}

// ════════════════════════════════════════════════════════════════════════════
// ONGLET LISTE
// ════════════════════════════════════════════════════════════════════════════

class _ListeTab extends StatefulWidget {
  final DepensesProvider provider;
  final VoidCallback onChanged;
  const _ListeTab({required this.provider, required this.onChanged});

  @override
  State<_ListeTab> createState() => _ListeTabState();
}

class _ListeTabState extends State<_ListeTab> {
  String _filtre = 'Tout';

  List<Depense> get _filtrees {
    if (_filtre == 'Tout') return widget.provider.depenses;
    return widget.provider.depenses
        .where((d) => d.categorie == _filtre)
        .toList();
  }

  Map<String, List<Depense>> get _groupees {
    final Map<String, List<Depense>> g = {};
    for (final d in _filtrees) {
      g.putIfAbsent(_dateKey(d.date), () => []).add(d);
    }
    return g;
  }

  String _dateKey(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);
    if (d == today) return "Aujourd'hui - ${date.day} ${_moisNom(date.month)}";
    if (d == today.subtract(const Duration(days: 1)))
      return "Hier - ${date.day} ${_moisNom(date.month)}";
    return "${date.day} ${_moisNom(date.month)} ${date.year}";
  }

  String _moisNom(int m) {
    const mois = [
      'jan', 'fév', 'mars', 'avr', 'mai', 'juin',
      'juil', 'août', 'sept', 'oct', 'nov', 'déc'
    ];
    return mois[m - 1];
  }

  Future<void> _supprimer(String id) async {
    try {
      await widget.provider.supprimerDepense(id);
      widget.onChanged();
      setState(() {});
    } on ApiException catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.message),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ));
    }
  }

  void _modifier(BuildContext context, Depense d) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditDepenseSheet(
        depense: d,
        provider: widget.provider,
        onSaved: (updated) async {
          try {
            await widget.provider.modifierDepense(updated);
            widget.onChanged();
            if (mounted) setState(() {});
          } on ApiException catch (e) {
            if (mounted)
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(e.message),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
              ));
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final mois = widget.provider.depenses
        .where((d) => d.date.month == now.month && d.date.year == now.year)
        .toList();
    final total = mois.fold<double>(0, (s, d) => s + d.montant);
    final moy = mois.isEmpty ? 0.0 : total / mois.length;
    final filtres = ['Tout', ...widget.provider.nomsCategories];

    return Column(children: [
      // Stats du mois
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xFF6B48FF), Color(0xFF9B59FF)]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatItem(
                    label: 'Ce mois',
                    value: '${total.toStringAsFixed(3)} DT'),
                _Divider(),
                _StatItem(
                    label: 'Transactions', value: '${mois.length}'),
                _Divider(),
                _StatItem(
                    label: 'Moyenne',
                    value: '${moy.toStringAsFixed(3)} DT'),
              ]),
        ),
      ),

      // Filtres catégories
      SizedBox(
        height: 50,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: filtres.length,
          itemBuilder: (context, i) {
            final label = filtres[i];
            final sel = _filtre == label;
            return GestureDetector(
              onTap: () => setState(() => _filtre = label),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(right: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: sel ? const Color(0xFF6B48FF) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: sel
                          ? const Color(0xFF6B48FF)
                          : Colors.grey.shade200),
                ),
                child: Text(label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          sel ? FontWeight.w600 : FontWeight.w400,
                      color: sel ? Colors.white : Colors.grey.shade600,
                    )),
              ),
            );
          },
        ),
      ),

      // Liste groupée
      Expanded(
        child: _filtrees.isEmpty
            ? Center(
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                  Icon(Icons.receipt_long_rounded,
                      size: 56, color: Colors.grey.shade300),
                  const SizedBox(height: 12),
                  Text('Aucune dépense',
                      style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 16,
                          fontWeight: FontWeight.w500)),
                ]))
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                itemCount: _groupees.length,
                itemBuilder: (context, gi) {
                  final key = _groupees.keys.elementAt(gi);
                  final items = _groupees[key]!;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(key,
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade600)),
                      ),
                      ...items.map((d) => _DepenseItem(
                            depense: d,
                            onDelete: () => _supprimer(d.id),
                            onEdit: () => _modifier(context, d),
                          )),
                    ],
                  );
                },
              ),
      ),
    ]);
  }
}

// ── Widgets utilitaires ────────────────────────────────────────────────────

class _StatItem extends StatelessWidget {
  final String label, value;
  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(value,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(fontSize: 11, color: Colors.white70)),
        ],
      );
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 30, color: Colors.white.withOpacity(0.3));
}

class _DepenseItem extends StatelessWidget {
  final Depense depense;
  final VoidCallback onDelete, onEdit;
  const _DepenseItem(
      {required this.depense,
      required this.onDelete,
      required this.onEdit});

  static const _catData = {
    'Alimentation': {'icon': Icons.restaurant_menu_rounded, 'color': Color(0xFF6B48FF)},
    'Transport':    {'icon': Icons.directions_car_rounded,   'color': Color(0xFF1E88E5)},
    'Factures':     {'icon': Icons.bolt_rounded,             'color': Color(0xFFFF9800)},
    'Shopping':     {'icon': Icons.shopping_bag_rounded,     'color': Color(0xFFE91E63)},
    'Santé':        {'icon': Icons.favorite_rounded,         'color': Color(0xFF4CAF50)},
    'Loisirs':      {'icon': Icons.movie_filter_rounded,     'color': Color(0xFF9C27B0)},
  };

  @override
  Widget build(BuildContext context) {
    final cat = _catData[depense.categorie] ??
        {'icon': Icons.label_rounded, 'color': const Color(0xFF607D8B)};
    final color = cat['color'] as Color;
    final icon = cat['icon'] as IconData;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, size: 20, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
            child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(depense.description,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A2E))),
            const SizedBox(height: 2),
            Row(children: [
              Text(depense.categorie,
                  style: TextStyle(
                      fontSize: 11, color: Colors.grey.shade500)),
              const SizedBox(width: 8),
              Text(
                  '${depense.date.day}/${depense.date.month}/${depense.date.year}',
                  style: TextStyle(
                      fontSize: 11, color: Colors.grey.shade400)),
            ]),
          ],
        )),
        Text('-${depense.montant.toStringAsFixed(3)} DT',
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A2E))),
        const SizedBox(width: 10),
        GestureDetector(
            onTap: onEdit,
            child: Icon(Icons.edit_rounded,
                size: 18, color: Colors.grey.shade400)),
        const SizedBox(width: 8),
        GestureDetector(
            onTap: () => _confirmDelete(context),
            child: const Icon(Icons.delete_outline_rounded,
                size: 18, color: Colors.red)),
      ]),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Supprimer la dépense',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        content: Text('Supprimer "${depense.description}" ?',
            style: const TextStyle(color: Colors.grey, fontSize: 13)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler',
                  style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              onDelete();
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            child: const Text('Supprimer',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// EDIT BOTTOM SHEET
// ════════════════════════════════════════════════════════════════════════════

class _EditDepenseSheet extends StatefulWidget {
  final Depense depense;
  final DepensesProvider provider;
  final Function(Depense) onSaved;
  const _EditDepenseSheet(
      {required this.depense,
      required this.provider,
      required this.onSaved});

  @override
  State<_EditDepenseSheet> createState() => _EditDepenseSheetState();
}

class _EditDepenseSheetState extends State<_EditDepenseSheet> {
  late TextEditingController _descCtrl;
  late TextEditingController _montantCtrl;
  late String _categorie;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _descCtrl = TextEditingController(text: widget.depense.description);
    _montantCtrl = TextEditingController(
        text: widget.depense.montant.toStringAsFixed(3));
    _categorie = widget.depense.categorie;
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _montantCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
              child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2)),
          )),
          const SizedBox(height: 16),
          const Text('Modifier la dépense',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E))),
          const SizedBox(height: 16),
          TextField(
              controller: _descCtrl,
              decoration: _deco('Description', Icons.notes_rounded)),
          const SizedBox(height: 12),
          TextField(
            controller: _montantCtrl,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: _deco('Montant (DT)', Icons.attach_money_rounded),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: widget.provider.nomsCategories.map((c) {
              final sel = _categorie == c;
              return ChoiceChip(
                label: Text(c),
                selected: sel,
                onSelected: (_) => setState(() => _categorie = c),
                selectedColor: const Color(0xFF6B48FF),
                labelStyle: TextStyle(
                    color: sel ? Colors.white : Colors.grey.shade700,
                    fontSize: 12),
                backgroundColor: Colors.grey.shade100,
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving
                  ? null
                  : () async {
                      final m = double.tryParse(
                          _montantCtrl.text.replaceAll(',', '.'));
                      if (m == null || _descCtrl.text.trim().isEmpty)
                        return;
                      setState(() => _saving = true);
                      widget.onSaved(Depense(
                        id: widget.depense.id,
                        description: _descCtrl.text.trim(),
                        montant: m,
                        categorie: _categorie,
                        date: widget.depense.date,
                        paiement: widget.depense.paiement,
                        notes: widget.depense.notes,
                      ));
                      if (mounted) Navigator.pop(context);
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6B48FF),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Sauvegarder',
                      style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _deco(String hint, IconData icon) => InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, size: 18, color: Colors.grey.shade400),
        filled: true,
        fillColor: const Color(0xFFF5F5FA),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      );
}

// ════════════════════════════════════════════════════════════════════════════
// BOTTOM NAV
// ════════════════════════════════════════════════════════════════════════════

class _BottomNav extends StatelessWidget {
  final int currentIndex;
  const _BottomNav({required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    const items = [
      {'icon': Icons.home_rounded, 'label': 'Accueil'},
      {'icon': Icons.add_circle_rounded, 'label': 'Ajouter'},
      {'icon': Icons.bar_chart_rounded, 'label': 'Analyses'},
      {'icon': Icons.search_rounded, 'label': 'Recherche'},
      {'icon': Icons.person_rounded, 'label': 'Profil'}, 
    ];
    return Container(
      decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 12,
                offset: const Offset(0, -2))
          ]),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (i) {
              final active = i == currentIndex;
              return GestureDetector(
                onTap: i == 0 ? () => Navigator.pop(context) : null,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(items[i]['icon'] as IconData,
                      size: 24,
                      color: active
                          ? const Color(0xFF6B48FF)
                          : Colors.grey.shade400),
                  const SizedBox(height: 2),
                  Text(items[i]['label'] as String,
                      style: TextStyle(
                        fontSize: 10,
                        color: active
                            ? const Color(0xFF6B48FF)
                            : Colors.grey.shade400,
                        fontWeight: active
                            ? FontWeight.w600
                            : FontWeight.w400,
                      )),
                ]),
              );
            }),
          ),
        ),
      ),
    );
  }
}