import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'login_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  // Étapes : 1 = email, 2 = code, 3 = nouveau mot de passe
  int _step = 1;
  bool _isLoading = false;
  int _resendCooldown = 0;
  bool _isResending = false;

  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscureNew = true;
  bool _obscureConfirm = true;
  String _email = "";

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // ── Étape 1 : envoyer code ────────────────────────────────────────────────
  Future<void> _sendCode() async {
    final email = _emailController.text.trim().toLowerCase();
    if (email.isEmpty) {
      _showSnack("Veuillez entrer votre email", isError: true);
      return;
    }
    setState(() => _isLoading = true);
    try {
      final response = await http.post(
        Uri.parse("http://192.168.100.13:3000/forgot-password"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"email": email}),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        setState(() {
          _email = email;
          _step = 2;
          _resendCooldown = 60;
        });
        _startCooldown();
        _showSnack("✅ Code envoyé à $email", isError: false);
      } else {
        _showSnack(data["message"] ?? "Erreur", isError: true);
      }
    } catch (_) {
      _showSnack("Impossible de se connecter au serveur", isError: true);
    }
    setState(() => _isLoading = false);
  }

  // ── Étape 2 : vérifier le code ────────────────────────────────────────────
  Future<void> _verifyCode() async {
    final code = _codeController.text.trim();
    if (code.isEmpty || code.length < 6) {
      _showSnack("Entrez le code à 6 chiffres", isError: true);
      return;
    }
    // On passe directement à l'étape 3 (le code sera vérifié au reset)
    setState(() => _step = 3);
  }

  // ── Étape 3 : nouveau mot de passe ────────────────────────────────────────
  Future<void> _resetPassword() async {
    final newPassword = _newPasswordController.text;
    final confirm = _confirmPasswordController.text;
    final code = _codeController.text.trim();

    if (newPassword.isEmpty) {
      _showSnack("Entrez un nouveau mot de passe", isError: true);
      return;
    }
    if (newPassword.length < 8) {
      _showSnack("Le mot de passe doit faire au moins 8 caractères", isError: true);
      return;
    }
    if (!RegExp(r'[A-Z]').hasMatch(newPassword)) {
      _showSnack("Au moins une majuscule requise", isError: true);
      return;
    }
    if (!RegExp(r'[0-9]').hasMatch(newPassword)) {
      _showSnack("Au moins un chiffre requis", isError: true);
      return;
    }
    if (!RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(newPassword)) {
      _showSnack("Au moins un caractère spécial requis", isError: true);
      return;
    }
    if (newPassword != confirm) {
      _showSnack("Les mots de passe ne correspondent pas", isError: true);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final response = await http.post(
        Uri.parse("http://192.168.100.13:3000/reset-password"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": _email,
          "code": code,
          "new_password": newPassword,
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        _showSnack("✅ Mot de passe réinitialisé ! Connectez-vous.", isError: false);
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
            (route) => false,
          );
        }
      } else {
        _showSnack(data["message"] ?? "Erreur", isError: true);
        // Si le code est incorrect, retourner à l'étape 2
        if (data["message"]?.contains("Code") == true) {
          setState(() => _step = 2);
        }
      }
    } catch (_) {
      _showSnack("Impossible de se connecter au serveur", isError: true);
    }
    setState(() => _isLoading = false);
  }

  // ── Renvoyer le code ──────────────────────────────────────────────────────
  Future<void> _resendCode() async {
    if (_resendCooldown > 0 || _isResending) return;
    setState(() => _isResending = true);
    try {
      final response = await http.post(
        Uri.parse("http://192.168.100.13:3000/resend-code"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"email": _email, "type": "reset"}),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        _showSnack("✅ Code renvoyé à $_email", isError: false);
        setState(() => _resendCooldown = 60);
        _startCooldown();
      } else {
        _showSnack(data["message"] ?? "Erreur", isError: true);
      }
    } catch (_) {
      _showSnack("Erreur serveur", isError: true);
    }
    setState(() => _isResending = false);
  }

  void _startCooldown() async {
    while (_resendCooldown > 0) {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) setState(() => _resendCooldown--);
    }
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      backgroundColor: isError ? Colors.red : const Color(0xFF2E7D32),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5FA),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),

              // ── Retour ──────────────────────────────────────────────────
              GestureDetector(
                onTap: () {
                  if (_step > 1) {
                    setState(() => _step--);
                  } else {
                    Navigator.pop(context);
                  }
                },
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.arrow_back_ios_new_rounded,
                        size: 16, color: Color(0xFF1A1A2E)),
                    SizedBox(width: 4),
                    Text("Retour",
                        style: TextStyle(
                            fontSize: 14, color: Color(0xFF1A1A2E))),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // ── Logo ────────────────────────────────────────────────────
              Center(
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [Color(0xFF6B48FF), Color(0xFFB06BFF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.lock_reset_rounded,
                      color: Colors.white, size: 28),
                ),
              ),
              const SizedBox(height: 20),

              // ── Titre selon étape ────────────────────────────────────────
              Center(
                child: Text(
                  _step == 1
                      ? "Mot de passe oublié"
                      : _step == 2
                          ? "Entrez le code"
                          : "Nouveau mot de passe",
                  style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A2E)),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  _step == 1
                      ? "Entrez votre email pour recevoir un code"
                      : _step == 2
                          ? "Code envoyé à $_email"
                          : "Choisissez un nouveau mot de passe sécurisé",
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                ),
              ),
              const SizedBox(height: 12),

              // ── Indicateur d'étapes ──────────────────────────────────────
              Row(
                children: List.generate(3, (i) {
                  final active = i < _step;
                  return Expanded(
                    child: Container(
                      margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                      height: 4,
                      decoration: BoxDecoration(
                        color: active
                            ? const Color(0xFF6B48FF)
                            : Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 28),

              // ═══════════════════════════════════════════════════════════
              // ÉTAPE 1 : Email
              // ═══════════════════════════════════════════════════════════
              if (_step == 1) ...[
                const Text("Adresse email *",
                    style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                        color: Color(0xFF1A1A2E))),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _inputDeco(
                      "vous@exemple.com", Icons.mail_outline),
                ),
                const SizedBox(height: 28),
                _buildPrimaryButton(
                  label: "Envoyer le code",
                  icon: Icons.send_rounded,
                  onTap: _sendCode,
                ),
              ],

              // ═══════════════════════════════════════════════════════════
              // ÉTAPE 2 : Code
              // ═══════════════════════════════════════════════════════════
              if (_step == 2) ...[
                const Text("Code de réinitialisation *",
                    style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                        color: Color(0xFF1A1A2E))),
                const SizedBox(height: 8),
                TextField(
                  controller: _codeController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 8,
                      color: Color(0xFF1A1A2E)),
                  decoration: InputDecoration(
                    hintText: "• • • • • •",
                    hintStyle: TextStyle(
                        color: Colors.grey.shade300,
                        fontSize: 20,
                        letterSpacing: 8),
                    counterText: "",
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
                        borderSide: const BorderSide(
                            color: Color(0xFF6B48FF), width: 1.5)),
                    contentPadding: const EdgeInsets.symmetric(vertical: 18),
                  ),
                ),
                const SizedBox(height: 12),
                // Renvoyer
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Pas reçu? ",
                        style: TextStyle(fontSize: 13, color: Colors.grey)),
                    GestureDetector(
                      onTap: (_resendCooldown > 0 || _isResending)
                          ? null
                          : _resendCode,
                      child: _isResending
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                  color: Color(0xFF6B48FF), strokeWidth: 2))
                          : Text(
                              _resendCooldown > 0
                                  ? "Renvoyer (${_resendCooldown}s)"
                                  : "Renvoyer",
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _resendCooldown > 0
                                    ? Colors.grey
                                    : const Color(0xFF6B48FF),
                              ),
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                _buildPrimaryButton(
                  label: "Continuer",
                  icon: Icons.arrow_forward_rounded,
                  onTap: _verifyCode,
                ),
              ],

              // ═══════════════════════════════════════════════════════════
              // ÉTAPE 3 : Nouveau mot de passe
              // ═══════════════════════════════════════════════════════════
              if (_step == 3) ...[
                const Text("Nouveau mot de passe *",
                    style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                        color: Color(0xFF1A1A2E))),
                const SizedBox(height: 6),
                _buildPasswordField(
                  controller: _newPasswordController,
                  hint: "Minimum 8 caractères",
                  obscure: _obscureNew,
                  onToggle: () =>
                      setState(() => _obscureNew = !_obscureNew),
                ),
                const SizedBox(height: 14),
                const Text("Confirmer le mot de passe *",
                    style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                        color: Color(0xFF1A1A2E))),
                const SizedBox(height: 6),
                _buildPasswordField(
                  controller: _confirmPasswordController,
                  hint: "Répétez le nouveau mot de passe",
                  obscure: _obscureConfirm,
                  onToggle: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                ),
                const SizedBox(height: 12),
                // Règles mot de passe
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade100),
                  ),
                  child: Column(
                    children: [
                      _RuleItem(
                          ok: _newPasswordController.text.length >= 8,
                          text: "Au moins 8 caractères"),
                      _RuleItem(
                          ok: RegExp(r'[A-Z]')
                              .hasMatch(_newPasswordController.text),
                          text: "Au moins une majuscule"),
                      _RuleItem(
                          ok: RegExp(r'[0-9]')
                              .hasMatch(_newPasswordController.text),
                          text: "Au moins un chiffre"),
                      _RuleItem(
                          ok: RegExp(r'[!@#\$%^&*(),.?":{}|<>]')
                              .hasMatch(_newPasswordController.text),
                          text: "Au moins un caractère spécial"),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                _buildPrimaryButton(
                  label: "Réinitialiser le mot de passe",
                  icon: Icons.lock_reset_rounded,
                  onTap: _resetPassword,
                ),
              ],

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrimaryButton(
      {required String label,
      required IconData icon,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: _isLoading ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF6B48FF), Color(0xFFAB6BFF)]),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
                color: const Color(0xFF6B48FF).withOpacity(0.35),
                blurRadius: 12,
                offset: const Offset(0, 4))
          ],
        ),
        child: Center(
          child: _isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      color: Colors.white, strokeWidth: 2.5))
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Text(label,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white)),
                  ],
                ),
        ),
      ),
    );
  }

  InputDecoration _inputDeco(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
      prefixIcon: Icon(icon, color: Colors.grey.shade400, size: 20),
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
          borderSide: const BorderSide(color: Color(0xFF6B48FF), width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return StatefulBuilder(
      builder: (context, setLocal) => TextFormField(
        controller: controller,
        obscureText: obscure,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
          prefixIcon:
              Icon(Icons.lock_outline, color: Colors.grey.shade400, size: 20),
          suffixIcon: IconButton(
            icon: Icon(
              obscure
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              color: Colors.grey.shade400,
              size: 20,
            ),
            onPressed: onToggle,
          ),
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
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}

// ── Rule Item ──────────────────────────────────────────────────────────────

class _RuleItem extends StatelessWidget {
  final bool ok;
  final String text;
  const _RuleItem({required this.ok, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: ok
                  ? const Color(0xFF6B48FF).withOpacity(0.15)
                  : Colors.grey.shade100,
            ),
            child: Icon(
              ok ? Icons.check_rounded : Icons.close_rounded,
              size: 12,
              color: ok ? const Color(0xFF6B48FF) : Colors.grey.shade400,
            ),
          ),
          const SizedBox(width: 8),
          Text(text,
              style: TextStyle(
                  fontSize: 12,
                  color:
                      ok ? const Color(0xFF1A1A2E) : Colors.grey.shade500)),
        ],
      ),
    );
  }
}