import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const String _baseUrl = 'http://192.168.100.13:3000';

// ─────────────────────────────────────────────────────────────
// MODÈLES
// ─────────────────────────────────────────────────────────────

class Recommandation {
  final int id;
  final String priorite;
  final String categorieCible;
  final String titre;
  final String description;
  final String action;
  final String economiePotentielle;
  final String icone;

  const Recommandation({
    required this.id,
    required this.priorite,
    required this.categorieCible,
    required this.titre,
    required this.description,
    required this.action,
    required this.economiePotentielle,
    required this.icone,
  });

  factory Recommandation.fromJson(Map<String, dynamic> j) => Recommandation(
        id: j['id'] as int? ?? 0,
        priorite: j['priorite'] as String? ?? 'moyenne',
        categorieCible: j['categorie_cible'] as String? ?? 'Global',
        titre: j['titre'] as String? ?? '',
        description: j['description'] as String? ?? '',
        action: j['action'] as String? ?? '',
        economiePotentielle: j['economie_potentielle'] as String? ?? '',
        icone: j['icone'] as String? ?? 'lightbulb',
      );
}

class PredictionData {
  final double finDeMois;
  final bool depassement;
  final double montantDepassement;
  final String conseilPrediction;

  const PredictionData({
    required this.finDeMois,
    required this.depassement,
    required this.montantDepassement,
    required this.conseilPrediction,
  });

  factory PredictionData.fromJson(Map<String, dynamic> j) => PredictionData(
        finDeMois: double.tryParse(j['fin_de_mois'].toString()) ?? 0,
        depassement: j['depassement'] as bool? ?? false,
        montantDepassement:
            double.tryParse(j['montant_depassement'].toString()) ?? 0,
        conseilPrediction: j['conseil_prediction'] as String? ?? '',
      );
}

class AIAnalysis {
  final int scoresSante;
  final String statut;
  final String resume;
  final String? alertePrincipale;
  final List<Recommandation> recommandations;
  final PredictionData prediction;
  final String pointPositif;

  const AIAnalysis({
    required this.scoresSante,
    required this.statut,
    required this.resume,
    this.alertePrincipale,
    required this.recommandations,
    required this.prediction,
    required this.pointPositif,
  });

  factory AIAnalysis.fromJson(Map<String, dynamic> j) => AIAnalysis(
        scoresSante: j['score_sante'] as int? ?? 50,
        statut: j['statut'] as String? ?? 'bon',
        resume: j['resume'] as String? ?? '',
        alertePrincipale: j['alerte_principale'] as String?,
        recommandations: (j['recommandations'] as List<dynamic>? ?? [])
            .map((e) => Recommandation.fromJson(e as Map<String, dynamic>))
            .toList(),
        prediction: PredictionData.fromJson(
            j['prediction'] as Map<String, dynamic>? ?? {}),
        pointPositif: j['point_positif'] as String? ?? '',
      );
}

// ─────────────────────────────────────────────────────────────
// SCREEN
// ─────────────────────────────────────────────────────────────

class RecommendationsScreen extends StatefulWidget {
  final int userId;
  final double budgetMensuel;

  const RecommendationsScreen({
    super.key,
    required this.userId,
    required this.budgetMensuel,
  });

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen>
    with TickerProviderStateMixin {
  AIAnalysis? _analysis;
  bool _loading = true;
  String? _error;
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
    _fetchRecommendations();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchRecommendations() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/ai-recommendations'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'user_id': widget.userId,
              'budget_mensuel': widget.budgetMensuel,
            }),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (json.containsKey('message') && !json.containsKey('score_sante')) {
          setState(() {
            _error = json['message'] as String;
            _loading = false;
          });
          return;
        }
        setState(() {
          _analysis = AIAnalysis.fromJson(json);
          _loading = false;
        });
      } else {
        setState(() {
          _error = 'Erreur serveur (${response.statusCode})';
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Impossible de joindre le serveur.\nVérifiez votre connexion.';
        _loading = false;
      });
    }
  }

  // ── Couleurs selon statut ────────────────────────────────────
  Color _statutColor(String statut) {
    switch (statut) {
      case 'excellent': return const Color(0xFF2E7D32);
      case 'bon':       return const Color(0xFF1565C0);
      case 'attention': return const Color(0xFFF57F17);
      case 'critique':  return const Color(0xFFC62828);
      default:          return const Color(0xFF6B48FF);
    }
  }

  String _statutLabel(String statut) {
    switch (statut) {
      case 'excellent': return '✨ Excellent';
      case 'bon':       return '👍 Bon';
      case 'attention': return '⚠️ Attention';
      case 'critique':  return '🚨 Critique';
      default:          return statut;
    }
  }

  Color _prioriteColor(String p) {
    switch (p) {
      case 'haute':   return const Color(0xFFC62828);
      case 'moyenne': return const Color(0xFFF57F17);
      default:        return const Color(0xFF2E7D32);
    }
  }

  IconData _iconeData(String icone) {
    switch (icone) {
      case 'savings':       return Icons.savings_rounded;
      case 'warning':       return Icons.warning_amber_rounded;
      case 'trending_down': return Icons.trending_down_rounded;
      case 'lightbulb':     return Icons.lightbulb_rounded;
      case 'category':      return Icons.category_rounded;
      default:              return Icons.auto_awesome_rounded;
    }
  }

  // ─────────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5FA),
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: _loading
                ? _buildLoading()
                : _error != null
                    ? _buildError()
                    : _buildContent(),
          ),
        ],
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF6B48FF), Color(0xFF9B59FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: Colors.white, size: 16),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Analyse IA',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white),
                    ),
                    Text(
                      'Recommandations personnalisées',
                      style: TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: _loading ? null : _fetchRecommendations,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.refresh_rounded,
                      color: Colors.white, size: 18),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Loading ───────────────────────────────────────────────────
  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ScaleTransition(
            scale: _pulseAnim,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6B48FF), Color(0xFF9B59FF)],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF6B48FF).withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(Icons.auto_awesome_rounded,
                  color: Colors.white, size: 36),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'L\'IA analyse vos données...',
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1A2E)),
          ),
          const SizedBox(height: 8),
          Text(
            'Calcul des tendances et prédictions',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  // ── Error ─────────────────────────────────────────────────────
  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_off_rounded, size: 56, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(_error!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _fetchRecommendations,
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

  // ── Contenu principal ─────────────────────────────────────────
  Widget _buildContent() {
    final a = _analysis!;
    return RefreshIndicator(
      color: const Color(0xFF6B48FF),
      onRefresh: _fetchRecommendations,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Score de santé financière
            _buildScoreCard(a),
            const SizedBox(height: 16),

            // Alerte critique
            if (a.alertePrincipale != null) ...[
              _buildAlerteBanner(a.alertePrincipale!),
              const SizedBox(height: 16),
            ],

            // Prédiction fin de mois
            _buildPredictionCard(a.prediction),
            const SizedBox(height: 16),

            // Recommandations
            const Text(
              'Recommandations',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E)),
            ),
            const SizedBox(height: 12),
            ...a.recommandations.map((r) => _buildRecommandationCard(r)),

            // Point positif
            _buildPointPositif(a.pointPositif),
          ],
        ),
      ),
    );
  }

  // ── Score de santé ─────────────────────────────────────────────
  Widget _buildScoreCard(AIAnalysis a) {
    final color = _statutColor(a.statut);
    final score = a.scoresSante.clamp(0, 100);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.9), color],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          // Score circulaire
          SizedBox(
            width: 80,
            height: 80,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 80,
                  height: 80,
                  child: CircularProgressIndicator(
                    value: score / 100,
                    strokeWidth: 6,
                    backgroundColor: Colors.white.withOpacity(0.25),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                Text(
                  '$score',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _statutLabel(a.statut),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  a.resume,
                  style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white,
                      height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Alerte bannière ────────────────────────────────────────────
  Widget _buildAlerteBanner(String alerte) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFFB300), width: 1.5),
      ),
      child: Row(
        children: [
          const Text('🚨', style: TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              alerte,
              style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF5D4037),
                  fontWeight: FontWeight.w500,
                  height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  // ── Prédiction fin de mois ─────────────────────────────────────
  Widget _buildPredictionCard(PredictionData p) {
    final isRisk = p.depassement;
    final riskColor =
        isRisk ? const Color(0xFFC62828) : const Color(0xFF2E7D32);
    final riskBg = isRisk
        ? const Color(0xFFFFEBEE)
        : const Color(0xFFE8F5E9);
    final riskBorder =
        isRisk ? const Color(0xFFEF9A9A) : const Color(0xFFA5D6A7);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: riskBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: riskBorder, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isRisk
                    ? Icons.trending_up_rounded
                    : Icons.check_circle_outline_rounded,
                color: riskColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Prédiction fin de mois',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: riskColor),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _PredictionStat(
                label: 'Projection',
                value: '${p.finDeMois.toStringAsFixed(3)} DT',
                color: riskColor,
              ),
              if (isRisk)
                _PredictionStat(
                  label: 'Dépassement',
                  value: '+${p.montantDepassement.toStringAsFixed(3)} DT',
                  color: const Color(0xFFC62828),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            p.conseilPrediction,
            style: TextStyle(
                fontSize: 12, color: riskColor.withOpacity(0.8), height: 1.4),
          ),
        ],
      ),
    );
  }

  // ── Carte recommandation ───────────────────────────────────────
  Widget _buildRecommandationCard(Recommandation r) {
    final prioriteColor = _prioriteColor(r.priorite);
    final icone = _iconeData(r.icone);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête carte
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: prioriteColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icone, color: prioriteColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.titre,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1A1A2E)),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: prioriteColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              r.priorite.toUpperCase(),
                              style: TextStyle(
                                  fontSize: 9,
                                  color: prioriteColor,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            r.categorieCible,
                            style: TextStyle(
                                fontSize: 11, color: Colors.grey.shade500),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Description
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Text(
              r.description,
              style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade700,
                  height: 1.5),
            ),
          ),

          // Action à faire
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF6B48FF).withOpacity(0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.bolt_rounded,
                      size: 14, color: Color(0xFF6B48FF)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      r.action,
                      style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF6B48FF),
                          fontWeight: FontWeight.w500,
                          height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Économie potentielle
          if (r.economiePotentielle.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: Row(
                children: [
                  const Icon(Icons.savings_rounded,
                      size: 14, color: Color(0xFF2E7D32)),
                  const SizedBox(width: 6),
                  Text(
                    r.economiePotentielle,
                    style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF2E7D32),
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            )
          else
            const SizedBox(height: 14),
        ],
      ),
    );
  }

  // ── Point positif ──────────────────────────────────────────────
  Widget _buildPointPositif(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F0FF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD4C8FF)),
      ),
      child: Row(
        children: [
          const Text('🏆', style: TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Point positif',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4A2FBF)),
                ),
                const SizedBox(height: 4),
                Text(
                  text,
                  style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF7B61FF),
                      height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// WIDGET HELPER
// ─────────────────────────────────────────────────────────────

class _PredictionStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _PredictionStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(fontSize: 11, color: color.withOpacity(0.7))),
        const SizedBox(height: 2),
        Text(value,
            style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color)),
      ],
    );
  }
}