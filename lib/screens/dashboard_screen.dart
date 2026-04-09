import 'dart:math';
import 'package:flutter/material.dart';
import 'depenses_provider.dart';
import 'depenses_model.dart';
import 'depenses_screen.dart';
import 'chatbot_screen.dart';
import 'profil_screen.dart';
import 'recommendations_screen.dart';

class DashboardScreen extends StatefulWidget {
  final int userId;
  final String userName;
  final String userEmail;

  const DashboardScreen({
    super.key,
    required this.userId,
    this.userName = '',
    this.userEmail = '',
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  late DepensesProvider _provider;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  bool _loading = true;
  double _budgetMensuel = 1500.0;

  String get _userName => widget.userName;
  String get _userEmail => widget.userEmail;

  @override
  void initState() {
    super.initState();
    _animController =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();
    _provider = DepensesProvider(userId: widget.userId);
    _charger();
  }

  Future<void> _charger() async {
    setState(() => _loading = true);
    try {
      await _provider.charger();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  double get _totalMois => _provider.totalMoisCourant;
  int get _nbTransactions => _provider.nombreDepensesMois;
  double get _restant => (_budgetMensuel - _totalMois).clamp(0, _budgetMensuel);
  double get _progressBudget => (_totalMois / _budgetMensuel).clamp(0.0, 1.0);

  int get _joursRestants {
    final now = DateTime.now();
    final lastDay = DateTime(now.year, now.month + 1, 0);
    return lastDay.day - now.day;
  }

  double get _totalMoisPrecedent {
    final now = DateTime.now();
    final prevMonth = now.month == 1 ? 12 : now.month - 1;
    final prevYear = now.month == 1 ? now.year - 1 : now.year;
    return _provider.depenses
        .where((d) => d.date.month == prevMonth && d.date.year == prevYear)
        .fold(0.0, (s, d) => s + d.montant);
  }

  double get _pourcentageEvolution {
    if (_totalMoisPrecedent == 0) return 0;
    return ((_totalMois - _totalMoisPrecedent) / _totalMoisPrecedent) * 100;
  }

  List<Depense> get _recentesDepenses => _provider.depenses.take(5).toList();

  List<MapEntry<String, double>> get _topCategories {
    final totaux = _provider.totauxParCategorie;
    final entries = totaux.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.take(5).toList();
  }

  String _moisNom(int m) {
    const mois = [
      'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
      'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre'
    ];
    return mois[m - 1];
  }

  String _moisCourt(int m) {
    const mois = ['Jan', 'Fév', 'Mars', 'Avr', 'Mai', 'Juin',
      'Juil', 'Août', 'Sept', 'Oct', 'Nov', 'Déc'];
    return mois[m - 1];
  }

  void _editBudget() {
    final ctrl = TextEditingController(text: _budgetMensuel.toStringAsFixed(3));
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Modifier le budget mensuel',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E)),
        ),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: InputDecoration(
            suffixText: 'DT',
            labelText: 'Montant en Dinars',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFF6B48FF), width: 2),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6B48FF),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              final val = double.tryParse(ctrl.text.replaceAll(',', '.'));
              if (val != null && val > 0) {
                setState(() => _budgetMensuel = val);
              }
              Navigator.pop(context);
            },
            child: const Text('Enregistrer', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5FA),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: SafeArea(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF6B48FF)),
                )
              : RefreshIndicator(
                  color: const Color(0xFF6B48FF),
                  onRefresh: () async {
                    await _provider.charger();
                    setState(() {});
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(),
                        _buildBudgetCard(),
                        _buildQuickStats(),
                        _buildCategoriesChart(),
                        _buildTransactionsRecentes(),
                        _buildComparaisonMois(),
                      ],
                    ),
                  ),
                ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Bonjour, ',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                  Text(
                    '$_userName ! 💜',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color.fromARGB(255, 147, 24, 230),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'Gérez vos dépenses intelligemment',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
              ),
            ],
          ),
          Row(
            children: [
              // Bouton Chatbot IA
              _IconBtn(
                icon: Icons.auto_awesome,
                badge: false,
                iconColor: const Color(0xFF6B48FF),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatbotScreen(userName: _userName),
                    ),
                  );
                },
              ),
              const SizedBox(width: 8),
              // ← CORRIGÉ : icône notifications_rounded pour les recommandations IA
              _IconBtn(
                icon: Icons.notifications_rounded,
                badge: false,
                iconColor: const Color(0xFF6B48FF),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RecommendationsScreen(
                        userId: widget.userId,
                        budgetMensuel: _budgetMensuel,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Budget Card ───────────────────────────────────────────────────────────
  Widget _buildBudgetCard() {
    final pct = (_progressBudget * 100).toStringAsFixed(0);
    final Color barColor = _progressBudget > 0.9
        ? Colors.red.shade400
        : _progressBudget > 0.7
            ? Colors.orange.shade400
            : Colors.white.withOpacity(0.9);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF6B48FF), Color(0xFF9B59FF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6B48FF).withOpacity(0.35),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Total dépensé ce mois',
              style: TextStyle(fontSize: 13, color: Colors.white70),
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${_totalMois.toStringAsFixed(3)} DT',
                  style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),
                const Spacer(),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.account_balance_wallet_rounded,
                      color: Colors.white, size: 22),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: _editBudget,
                  child: Row(
                    children: [
                      Text(
                        'Budget: ${_budgetMensuel.toStringAsFixed(3)} DT',
                        style: const TextStyle(fontSize: 12, color: Colors.white70),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.edit_rounded, size: 12, color: Colors.white54),
                    ],
                  ),
                ),
                Text(
                  'Restant: ${_restant.toStringAsFixed(3)} DT',
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: _progressBudget,
                backgroundColor: Colors.white.withOpacity(0.25),
                valueColor: AlwaysStoppedAnimation<Color>(barColor),
                minHeight: 7,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$pct% utilisé',
                  style: const TextStyle(fontSize: 11, color: Colors.white60),
                ),
                Text(
                  '$_joursRestants jours restants',
                  style: const TextStyle(fontSize: 11, color: Colors.white60),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Quick Stats ───────────────────────────────────────────────────────────
  Widget _buildQuickStats() {
    final evol = _pourcentageEvolution;
    final evolPositive = evol >= 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          Expanded(
            child: _StatCard(
              icon: Icons.trending_up_rounded,
              iconColor: evolPositive ? Colors.red : Colors.green,
              label: 'vs Mois dernier',
              value: '${evolPositive ? '+' : ''}${evol.toStringAsFixed(1)}%',
              valueColor: evolPositive ? Colors.red : const Color(0xFF2E7D32),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _StatCard(
              icon: Icons.calendar_today_rounded,
              iconColor: const Color(0xFF6B48FF),
              label: 'Jours restants',
              value: '$_joursRestants jours',
              valueColor: const Color(0xFF6B48FF),
            ),
          ),
        ],
      ),
    );
  }

  // ── Dépenses par catégorie ────────────────────────────────────────────────
  Widget _buildCategoriesChart() {
    final now = DateTime.now();
    final cats = _topCategories;
    final total = cats.fold(0.0, (s, e) => s + e.value);

    if (cats.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: _SectionCard(
          title: 'Dépenses par catégorie',
          subtitle: _moisNom(now.month) + ' ${now.year}',
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Aucune dépense ce mois',
                  style: TextStyle(color: Colors.grey.shade400)),
            ),
          ),
        ),
      );
    }

    final colors = [
      const Color(0xFF6B48FF),
      const Color(0xFF1E88E5),
      const Color(0xFF4CAF50),
      const Color(0xFFFF9800),
      const Color(0xFFE91E63),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: _SectionCard(
        title: 'Dépenses par catégorie',
        subtitle: _moisNom(now.month) + ' ${now.year}',
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 12, 0, 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 110,
                height: 110,
                child: CustomPaint(
                  painter: _DonutPainter(
                    values: cats.map((e) => e.value).toList(),
                    colors: colors,
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  children: List.generate(cats.length, (i) {
                    final pct = total == 0 ? 0 : (cats[i].value / total * 100);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: colors[i % colors.length],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              cats[i].key,
                              style: const TextStyle(
                                  fontSize: 12, color: Color(0xFF1A1A2E)),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${cats[i].value.toStringAsFixed(3)} DT',
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1A1A2E)),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${pct.toStringAsFixed(0)}%',
                            style: TextStyle(
                                fontSize: 11, color: Colors.grey.shade500),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Transactions récentes ────────────────────────────────────────────────
  Widget _buildTransactionsRecentes() {
    final recentes = _recentesDepenses;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: _SectionCard(
        title: 'Transactions récentes',
        subtitle: 'Voir tout',
        onSubtitleTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => DepensesScreen(userId: widget.userId)),
        ).then((_) => setState(() {})),
        child: recentes.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: Text(
                    'Aucune transaction\nAjoutez votre première dépense !',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                  ),
                ),
              )
            : Column(
                children: recentes
                    .map((d) => _TransactionTile(depense: d))
                    .toList(),
              ),
      ),
    );
  }

  // ── Comparaison mois ─────────────────────────────────────────────────────
  Widget _buildComparaisonMois() {
    final now = DateTime.now();
    final prevMonth = now.month == 1 ? 12 : now.month - 1;

    final moisActuelNom = _moisCourt(now.month);
    final moisPrecedentNom = _moisCourt(prevMonth);

    final maxVal =
        [_totalMois, _totalMoisPrecedent].reduce((a, b) => a > b ? a : b);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: _SectionCard(
        title: 'Comparaison mensuelle',
        subtitle: '',
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 12, 0, 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _BarItem(
                label: moisPrecedentNom,
                value: _totalMoisPrecedent,
                maxValue: maxVal == 0 ? 1 : maxVal,
                color: Colors.grey.shade300,
              ),
              _BarItem(
                label: moisActuelNom,
                value: _totalMois,
                maxValue: maxVal == 0 ? 1 : maxVal,
                color: const Color(0xFF6B48FF),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Bottom Nav ────────────────────────────────────────────────────────────
  Widget _buildBottomNav() {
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
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (i) {
              final active = i == 0;
              return GestureDetector(
                onTap: i == 1
                    ? () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  DepensesScreen(userId: widget.userId)),
                        ).then((_) => setState(() {}))
                    : i == 4
                        ? () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ProfileScreen(email: _userEmail),
                              ),
                            ).then((_) => setState(() {}))
                        : null,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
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
                                : FontWeight.w400)),
                  ],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// WIDGETS RÉUTILISABLES
// ════════════════════════════════════════════════════════════════════════════

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final bool badge;
  final int badgeCount;
  final VoidCallback onTap;
  final Color iconColor;

  const _IconBtn({
    required this.icon,
    required this.onTap,
    this.badge = false,
    this.badgeCount = 0,
    this.iconColor = const Color(0xFF1A1A2E),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          if (badge)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                width: 16,
                height: 16,
                decoration: const BoxDecoration(
                    color: Color(0xFF6B48FF), shape: BoxShape.circle),
                child: Center(
                  child: Text(
                    '$badgeCount',
                    style: const TextStyle(
                        fontSize: 9,
                        color: Colors.white,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  final VoidCallback? onSubtitleTap;

  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.child,
    this.onSubtitleTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A2E))),
                if (subtitle.isNotEmpty)
                  GestureDetector(
                    onTap: onSubtitleTap,
                    child: Text(
                      subtitle,
                      style: TextStyle(
                          fontSize: 12,
                          color: onSubtitleTap != null
                              ? const Color(0xFF6B48FF)
                              : Colors.grey.shade500,
                          fontWeight: onSubtitleTap != null
                              ? FontWeight.w600
                              : FontWeight.normal),
                    ),
                  ),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final Color valueColor;

  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
              const SizedBox(height: 2),
              Text(value,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: valueColor)),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Transaction Tile ──────────────────────────────────────────────────────
class _TransactionTile extends StatelessWidget {
  final Depense depense;

  const _TransactionTile({required this.depense});

  static const Map<String, Map<String, dynamic>> _catData = {
    'Alimentation': {'icon': Icons.restaurant_menu_rounded, 'color': Color(0xFF6B48FF)},
    'Transport':    {'icon': Icons.directions_car_rounded,   'color': Color(0xFF1E88E5)},
    'Factures':     {'icon': Icons.bolt_rounded,             'color': Color(0xFFFF9800)},
    'Shopping':     {'icon': Icons.shopping_bag_rounded,     'color': Color(0xFFE91E63)},
    'Santé':        {'icon': Icons.favorite_rounded,         'color': Color(0xFF4CAF50)},
    'Loisirs':      {'icon': Icons.movie_filter_rounded,     'color': Color(0xFF9C27B0)},
  };

  String _dateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final d = DateTime(date.year, date.month, date.day);
    if (d == today) return "Aujourd'hui";
    if (d == yesterday) return 'Hier';
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final cat = _catData[depense.categorie] ??
        {'icon': Icons.label_rounded, 'color': const Color(0xFF607D8B)};
    final color = cat['color'] as Color;
    final icon = cat['icon'] as IconData;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(depense.description,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A2E))),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(depense.categorie,
                          style: TextStyle(
                              fontSize: 10,
                              color: color,
                              fontWeight: FontWeight.w500)),
                    ),
                    const SizedBox(width: 6),
                    Text(_dateLabel(depense.date),
                        style: TextStyle(fontSize: 10, color: Colors.grey.shade400)),
                  ],
                ),
              ],
            ),
          ),
          Text(
            '-${depense.montant.toStringAsFixed(3)} DT',
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A2E)),
          ),
        ],
      ),
    );
  }
}

// ── Bar Item ──────────────────────────────────────────────────────────────
class _BarItem extends StatelessWidget {
  final String label;
  final double value;
  final double maxValue;
  final Color color;

  const _BarItem({
    required this.label,
    required this.value,
    required this.maxValue,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = maxValue == 0 ? 0.0 : (value / maxValue).clamp(0.05, 1.0);

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          '${value.toStringAsFixed(3)} DT',
          style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1A1A2E)),
        ),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          width: 60,
          height: 100 * ratio,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(height: 8),
        Text(label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
      ],
    );
  }
}

// ── Donut Chart Painter ───────────────────────────────────────────────────
class _DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;

  _DonutPainter({required this.values, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold(0.0, (a, b) => a + b);
    if (total == 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    const strokeWidth = 18.0;
    final rect = Rect.fromCircle(center: center, radius: radius - strokeWidth / 2);

    double startAngle = -pi / 2;

    for (int i = 0; i < values.length; i++) {
      final sweepAngle = (values[i] / total) * 2 * pi;
      final paint = Paint()
        ..color = colors[i % colors.length]
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(rect, startAngle + 0.05, sweepAngle - 0.1, false, paint);
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => true;
}