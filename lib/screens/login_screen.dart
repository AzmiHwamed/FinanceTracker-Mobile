import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import 'signup_screen.dart';
import 'forgotpassword_screen.dart';
import 'dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _obscurePassword = true;
  bool _rememberMe = false;
  bool _isLoading = false;

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  int _failedAttempts = 0;
  bool _isBlocked = false;

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    if (_isBlocked) {
      _showSnack('Trop de tentatives. Réessayez dans quelques minutes.', Colors.red);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final email = _emailController.text.trim().toLowerCase();

      final response = await http.post(
        Uri.parse("http://192.168.100.13:3000/login"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": email,
          "password": _passwordController.text,
        }),
      );

      final data = jsonDecode(response.body);
      final userId = data['user_id'] as int;
      final userName = data['name'] as String? ?? '';

      if (response.statusCode == 200 && data["message"] == "Connexion réussie") {
        setState(() => _failedAttempts = 0);

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => DashboardScreen(
              userId: userId,
              userName: userName,
              userEmail: email, // ← email transmis au dashboard
            ),
          ),
        );
      } else {
        setState(() {
          _failedAttempts++;
          if (_failedAttempts >= 5) _isBlocked = true;
        });

        _showSnack(
          _failedAttempts >= 3
              ? 'Email ou mot de passe incorrect (${5 - _failedAttempts} essais restants)'
              : (data["message"] ?? 'Email ou mot de passe incorrect'),
          Colors.red,
        );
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
    _emailController.dispose();
    _passwordController.dispose();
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.arrow_back_ios_new_rounded,
                          size: 16, color: Color(0xFF1A1A2E)),
                      SizedBox(width: 4),
                      Text('Retour',
                          style: TextStyle(fontSize: 14, color: Color(0xFF1A1A2E))),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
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
                    child: const Icon(Icons.auto_awesome,
                        color: Colors.white, size: 28),
                  ),
                ),
                const SizedBox(height: 20),
                const Center(
                  child: Text('Bon retour!',
                      style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1A2E))),
                ),
                const SizedBox(height: 6),
                const Center(
                  child: Text('Connectez-vous à votre compte',
                      style: TextStyle(fontSize: 13, color: Colors.grey)),
                ),
                const SizedBox(height: 28),

                if (_isBlocked)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: const Row(children: [
                      Icon(Icons.block_rounded, color: Colors.red, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Compte temporairement bloqué. Réinitialisez votre mot de passe.',
                          style: TextStyle(fontSize: 12, color: Colors.red),
                        ),
                      ),
                    ]),
                  ),

                _SocialButton(
                    icon: Icons.g_mobiledata_rounded,
                    label: 'Continuer avec Google',
                    isLight: true,
                    onTap: () {}),
                const SizedBox(height: 20),
                Row(children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text('ou avec email',
                        style: TextStyle(
                            color: Colors.grey.shade500, fontSize: 13)),
                  ),
                  const Expanded(child: Divider()),
                ]),
                const SizedBox(height: 20),

                const Text('Adresse email *',
                    style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                        color: Color(0xFF1A1A2E))),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'L\'email est requis';
                    if (!RegExp(r'^[\w\.\-]+@[\w\-]+\.\w{2,}$').hasMatch(v.trim()))
                      return 'Adresse email invalide';
                    return null;
                  },
                  decoration: _inputDecoration('vous@exemple.com', Icons.mail_outline),
                ),
                const SizedBox(height: 14),

                const Text('Mot de passe *',
                    style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                        color: Color(0xFF1A1A2E))),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Le mot de passe est requis';
                    if (v.length < 6) return 'Mot de passe trop court';
                    return null;
                  },
                  decoration: _inputDecoration(
                    'Votre mot de passe',
                    Icons.lock_outline,
                    suffix: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: Colors.grey.shade400,
                        size: 20,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: Checkbox(
                          value: _rememberMe,
                          onChanged: (v) =>
                              setState(() => _rememberMe = v ?? false),
                          activeColor: const Color(0xFF6B48FF),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text('Se souvenir de moi',
                          style: TextStyle(fontSize: 13, color: Colors.grey)),
                    ]),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const ForgotPasswordScreen()),
                      ),
                      child: const Text(
                        'Mot de passe oublié?',
                        style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF6B48FF),
                            fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                GestureDetector(
                  onTap: _isLoading || _isBlocked ? null : _login,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: double.infinity,
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _isBlocked
                            ? [Colors.grey.shade300, Colors.grey.shade300]
                            : [const Color(0xFF6B48FF), const Color(0xFFAB6BFF)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: _isBlocked
                          ? []
                          : [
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
                          : const Text('Se connecter',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Center(
                  child: GestureDetector(
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const SignupScreen())),
                    child: RichText(
                      text: const TextSpan(
                        style: TextStyle(fontSize: 13, color: Colors.grey),
                        children: [
                          TextSpan(text: 'Pas encore de compte? '),
                          TextSpan(
                            text: 'Créer un compte',
                            style: TextStyle(
                                color: Color(0xFF6B48FF),
                                fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F0FF),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFD4C8FF)),
                  ),
                  child: const Row(children: [
                    Icon(Icons.fingerprint_rounded,
                        color: Color(0xFF6B48FF), size: 24),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Connexion biométrique disponible',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: Color(0xFF4A2FBF))),
                          SizedBox(height: 2),
                          Text('Activez Face ID ou empreinte dans les paramètres',
                              style: TextStyle(
                                  fontSize: 12, color: Color(0xFF7B61FF))),
                        ],
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 16),

                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFA5D6A7)),
                  ),
                  child: const Row(children: [
                    Icon(Icons.shield_outlined,
                        color: Color(0xFF2E7D32), size: 22),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Connexion sécurisée',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: Color(0xFF1B5E20))),
                          SizedBox(height: 2),
                          Text(
                            'Vos données sont protégées avec un chiffrement de bout en bout',
                            style: TextStyle(
                                fontSize: 12, color: Color(0xFF388E3C)),
                          ),
                        ],
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon,
      {Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
      prefixIcon: Icon(icon, color: Colors.grey.shade400, size: 20),
      suffixIcon: suffix,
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
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 1.2)),
      focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
      errorStyle: const TextStyle(fontSize: 11),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isLight;
  final VoidCallback onTap;
  const _SocialButton(
      {required this.icon,
      required this.label,
      required this.isLight,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isLight ? Colors.white : Colors.black,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: isLight ? Colors.grey.shade200 : Colors.black),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: isLight ? Colors.black87 : Colors.white, size: 22),
            const SizedBox(width: 10),
            Text(label,
                style: TextStyle(
                    color: isLight ? Colors.black87 : Colors.white,
                    fontWeight: FontWeight.w500,
                    fontSize: 15)),
          ],
        ),
      ),
    );
  }
}