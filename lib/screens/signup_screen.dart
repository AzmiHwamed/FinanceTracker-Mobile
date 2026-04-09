import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../config.dart';

import 'login_screen.dart';
import 'verify_email_screen.dart';



class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptTerms = false;
  bool _isLoading = false;

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  String _passwordStrength = '';
  Color _strengthColor = Colors.transparent;
  double _strengthValue = 0;

  void _checkPasswordStrength(String password) {
    double strength = 0;
    if (password.isEmpty) {
      setState(() { _passwordStrength = ''; _strengthColor = Colors.transparent; _strengthValue = 0; });
      return;
    }
    if (password.length >= 8) strength += 0.25;
    if (RegExp(r'[A-Z]').hasMatch(password)) strength += 0.25;
    if (RegExp(r'[0-9]').hasMatch(password)) strength += 0.25;
    if (RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(password)) strength += 0.25;

    String label; Color color;
    if (strength <= 0.25) { label = 'Très faible'; color = Colors.red; }
    else if (strength <= 0.5) { label = 'Faible'; color = Colors.orange; }
    else if (strength <= 0.75) { label = 'Moyen'; color = Colors.amber; }
    else { label = 'Fort 🔒'; color = const Color(0xFF2E7D32); }

    setState(() { _passwordStrength = label; _strengthColor = color; _strengthValue = strength; });
  }

  bool get _hasMinLength => _passwordController.text.length >= 8;
  bool get _hasUppercase => RegExp(r'[A-Z]').hasMatch(_passwordController.text);
  bool get _hasNumber => RegExp(r'[0-9]').hasMatch(_passwordController.text);
  bool get _hasSpecial => RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(_passwordController.text);

  Future<void> _signup() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_acceptTerms) {
      _showSnack('Veuillez accepter les conditions d\'utilisation', Colors.orange);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final email = _emailController.text.trim().toLowerCase();
      final response = await http.post(
        Uri.parse("$baseUrl/signup"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "name": _nameController.text.trim(),
          "email": email,
          "password": _passwordController.text,
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => VerifyEmailScreen(email: email)),
        );
      } else {
        _showSnack(data["message"] ?? 'Erreur lors de la création', Colors.red);
      }
    } catch (e) {
      _showSnack('Impossible de se connecter au serveur', Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  void dispose() {
    _nameController.dispose(); _emailController.dispose();
    _passwordController.dispose(); _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5FA),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 32),
                Container(
                  width: 60, height: 60,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6B48FF), Color(0xFFB06BFF)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.auto_awesome, color: Colors.white, size: 28),
                ),
                const SizedBox(height: 20),
                const Text('Créer un compte',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
                const SizedBox(height: 6),
                const Text('Commencez à gérer vos dépenses intelligemment',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Colors.grey)),
                const SizedBox(height: 24),

                _SocialButton(icon: Icons.g_mobiledata_rounded, label: 'Continuer avec Google', isLight: true, onTap: () {}),
                const SizedBox(height: 20),
                Row(children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text('ou avec email', style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
                  ),
                  const Expanded(child: Divider()),
                ]),
                const SizedBox(height: 20),

                _buildLabel('Nom complet *'),
                const SizedBox(height: 6),
                _buildValidatedField(
                  controller: _nameController, hint: 'Votre Nom', icon: Icons.person_outline,
                  keyboardType: TextInputType.name,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Le nom est requis';
                    if (v.trim().length < 2) return 'Le nom doit contenir au moins 2 caractères';
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                _buildLabel('Adresse email *'),
                const SizedBox(height: 6),
                _buildValidatedField(
                  controller: _emailController, hint: 'vous@exemple.com', icon: Icons.mail_outline,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'L\'email est requis';
                    if (!RegExp(r'^[\w\.\-]+@[\w\-]+\.\w{2,}$').hasMatch(v.trim())) return 'Adresse email invalide';
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                _buildLabel('Mot de passe *'),
                const SizedBox(height: 6),
                _PasswordField(
                  controller: _passwordController, obscure: _obscurePassword,
                  hint: 'Minimum 8 caractères',
                  onToggle: () => setState(() => _obscurePassword = !_obscurePassword),
                  onChanged: (v) { _checkPasswordStrength(v); setState(() {}); },
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Le mot de passe est requis';
                    if (v.length < 8) return 'Minimum 8 caractères';
                    if (!RegExp(r'[A-Z]').hasMatch(v)) return 'Au moins une majuscule requise';
                    if (!RegExp(r'[0-9]').hasMatch(v)) return 'Au moins un chiffre requis';
                    if (!RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(v)) return 'Au moins un caractère spécial requis';
                    return null;
                  },
                ),
                const SizedBox(height: 10),

                if (_passwordController.text.isNotEmpty) ...[
                  Row(children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: _strengthValue, minHeight: 5,
                          backgroundColor: Colors.grey.shade200,
                          valueColor: AlwaysStoppedAnimation<Color>(_strengthColor),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(_passwordStrength, style: TextStyle(fontSize: 12, color: _strengthColor, fontWeight: FontWeight.w500)),
                  ]),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade100)),
                    child: Column(children: [
                      _RuleItem(ok: _hasMinLength, text: 'Au moins 8 caractères'),
                      _RuleItem(ok: _hasUppercase, text: 'Au moins une majuscule (A-Z)'),
                      _RuleItem(ok: _hasNumber, text: 'Au moins un chiffre (0-9)'),
                      _RuleItem(ok: _hasSpecial, text: 'Au moins un caractère spécial (!@#\$...)'),
                    ]),
                  ),
                  const SizedBox(height: 14),
                ],

                _buildLabel('Confirmer le mot de passe *'),
                const SizedBox(height: 6),
                _PasswordField(
                  controller: _confirmController, obscure: _obscureConfirm,
                  hint: 'Répétez votre mot de passe',
                  onToggle: () => setState(() => _obscureConfirm = !_obscureConfirm),
                  onChanged: (_) => setState(() {}),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Veuillez confirmer votre mot de passe';
                    if (v != _passwordController.text) return 'Les mots de passe ne correspondent pas';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: 20, height: 20,
                    child: Checkbox(
                      value: _acceptTerms,
                      onChanged: (v) => setState(() => _acceptTerms = v ?? false),
                      activeColor: const Color(0xFF6B48FF),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: RichText(
                      text: const TextSpan(
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                        children: [
                          TextSpan(text: "J'accepte les "),
                          TextSpan(text: "conditions d'utilisation", style: TextStyle(color: Color(0xFF6B48FF), fontWeight: FontWeight.w500)),
                          TextSpan(text: " et la "),
                          TextSpan(text: "politique de confidentialité", style: TextStyle(color: Color(0xFF6B48FF), fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  child: GestureDetector(
                    onTap: _isLoading ? null : _signup,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 54,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: _acceptTerms
                              ? [const Color(0xFF6B48FF), const Color(0xFFAB6BFF)]
                              : [Colors.grey.shade300, Colors.grey.shade300],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: _acceptTerms ? [BoxShadow(color: const Color(0xFF6B48FF).withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 4))] : [],
                      ),
                      child: Center(
                        child: _isLoading
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                            : const Text('Créer mon compte', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                GestureDetector(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
                  child: RichText(
                    text: const TextSpan(
                      style: TextStyle(fontSize: 13, color: Colors.grey),
                      children: [
                        TextSpan(text: 'Vous avez déjà un compte? '),
                        TextSpan(text: 'Se connecter', style: TextStyle(color: Color(0xFF6B48FF), fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  _TrustBadge(icon: Icons.lock_outline, label: 'SSL 256-bit'),
                  const SizedBox(width: 16),
                  _TrustBadge(icon: Icons.verified_user_outlined, label: 'RGPD'),
                  const SizedBox(width: 16),
                  _TrustBadge(icon: Icons.no_accounts_outlined, label: 'Sans pub'),
                ]),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) => Align(
    alignment: Alignment.centerLeft,
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13, color: Color(0xFF1A1A2E))),
  );

  Widget _buildValidatedField({required TextEditingController controller, required String hint, required IconData icon, TextInputType keyboardType = TextInputType.text, String? Function(String?)? validator}) {
    return TextFormField(
      controller: controller, keyboardType: keyboardType, validator: validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      decoration: InputDecoration(
        hintText: hint, hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
        prefixIcon: Icon(icon, color: Colors.grey.shade400, size: 20),
        filled: true, fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF6B48FF), width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.red, width: 1.2)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.red, width: 1.5)),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        errorStyle: const TextStyle(fontSize: 11),
      ),
    );
  }
}

class _PasswordField extends StatelessWidget {
  final TextEditingController controller;
  final bool obscure;
  final String hint;
  final VoidCallback onToggle;
  final ValueChanged<String> onChanged;
  final String? Function(String?)? validator;
  const _PasswordField({required this.controller, required this.obscure, required this.hint, required this.onToggle, required this.onChanged, this.validator});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller, obscureText: obscure, onChanged: onChanged,
      validator: validator, autovalidateMode: AutovalidateMode.onUserInteraction,
      decoration: InputDecoration(
        hintText: hint, hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
        prefixIcon: Icon(Icons.lock_outline, color: Colors.grey.shade400, size: 20),
        suffixIcon: IconButton(
          icon: Icon(obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Colors.grey.shade400, size: 20),
          onPressed: onToggle,
        ),
        filled: true, fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade200)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF6B48FF), width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.red, width: 1.2)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.red, width: 1.5)),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        errorStyle: const TextStyle(fontSize: 11),
      ),
    );
  }
}

class _RuleItem extends StatelessWidget {
  final bool ok; final String text;
  const _RuleItem({required this.ok, required this.text});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 18, height: 18,
          decoration: BoxDecoration(shape: BoxShape.circle, color: ok ? const Color(0xFF6B48FF).withOpacity(0.15) : Colors.grey.shade100),
          child: Icon(ok ? Icons.check_rounded : Icons.close_rounded, size: 12, color: ok ? const Color(0xFF6B48FF) : Colors.grey.shade400),
        ),
        const SizedBox(width: 8),
        Text(text, style: TextStyle(fontSize: 12, color: ok ? const Color(0xFF1A1A2E) : Colors.grey.shade500)),
      ]),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final IconData icon; final String label; final bool isLight; final VoidCallback onTap;
  const _SocialButton({required this.icon, required this.label, required this.isLight, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isLight ? Colors.white : Colors.black,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isLight ? Colors.grey.shade200 : Colors.black),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: isLight ? Colors.black87 : Colors.white, size: 22),
          const SizedBox(width: 10),
          Text(label, style: TextStyle(color: isLight ? Colors.black87 : Colors.white, fontWeight: FontWeight.w500, fontSize: 15)),
        ]),
      ),
    );
  }
}

class _TrustBadge extends StatelessWidget {
  final IconData icon; final String label;
  const _TrustBadge({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Icon(icon, size: 13, color: Colors.grey.shade400),
      const SizedBox(width: 4),
      Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
    ]);
  }
}