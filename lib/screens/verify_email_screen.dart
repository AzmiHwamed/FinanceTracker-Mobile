import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../config.dart';

import 'login_screen.dart';

class VerifyEmailScreen extends StatefulWidget {
  final String email;
  const VerifyEmailScreen({super.key, required this.email});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen>
    with SingleTickerProviderStateMixin {

  final TextEditingController codeController = TextEditingController();

  bool isLoading = false;
  bool isResending = false;
  int _resendCooldown = 0;
  int _remainingTime = 60;

  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _startTimer();

    // ❤️ animation
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0.8, end: 1.2).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    codeController.dispose();
    super.dispose();
  }

  // ⏱️ TIMER
  void _startTimer() async {
    _remainingTime = 60;

    while (_remainingTime > 0) {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) {
        setState(() => _remainingTime--);
      }
    }
  }

  Future<void> verifyCode() async {
    String codeText = codeController.text.trim();

    if (codeText.isEmpty) {
      _showSnack("Veuillez entrer le code", isError: true);
      return;
    }

    int? code = int.tryParse(codeText);

    if (code == null) {
      _showSnack("Code invalide", isError: true);
      return;
    }

    setState(() => isLoading = true);

    try {
      final response = await http.post(
        Uri.parse("$baseUrl/verify-email"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": widget.email.trim(),
          "code": code,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        _showSnack("✅ Email vérifié !", isError: false);

        await Future.delayed(const Duration(seconds: 1));

        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
            (route) => false,
          );
        }
      } else {
        _showSnack(data["message"] ?? "Code incorrect", isError: true);
      }
    } catch (_) {
      _showSnack("Erreur serveur", isError: true);
    }

    setState(() => isLoading = false);
  }

  Future<void> _resendCode() async {
    if (_resendCooldown > 0 || isResending) return;

    setState(() => isResending = true);

    try {
      final response = await http.post(
        Uri.parse("$baseUrl/resend-code"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": widget.email,
          "type": "signup"
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        _showSnack("💌 Nouveau code envoyé !", isError: false);

        setState(() {
          _resendCooldown = 60;
        });

        _startCooldown();
        _startTimer(); // reset timer
      } else {
        _showSnack(data["message"] ?? "Erreur envoi", isError: true);
      }
    } catch (_) {
      _showSnack("Erreur serveur", isError: true);
    }

    setState(() => isResending = false);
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
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            children: [
              const SizedBox(height: 32),

              // 💜 HEART ANIMATION
              ScaleTransition(
                scale: _animation,
                child: const Text("💜", style: TextStyle(fontSize: 40)),
              ),

              const SizedBox(height: 10),

              const Text(
                "Bienvenue sur SmartSpend !",
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E)),
              ),

              const SizedBox(height: 6),

              Text(
                "Voici votre code de vérification 💌",
                style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 14),
              ),

              const SizedBox(height: 10),

              Text(
                "Code expire dans : 00:${_remainingTime.toString().padLeft(2, '0')}",
                style: const TextStyle(
                    color: Colors.red,
                    fontSize: 13,
                    fontWeight: FontWeight.w500),
              ),

              const SizedBox(height: 32),

              TextField(
                controller: codeController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 8),
                decoration: InputDecoration(
                  hintText: "• • • • • •",
                  counterText: "",
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),

              const SizedBox(height: 28),

              GestureDetector(
                onTap: isLoading ? null : verifyCode,
                child: Container(
                  width: double.infinity,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [Color(0xFF6B48FF), Color(0xFFAB6BFF)]),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                    child: isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text("Vérifier",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold)),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Pas reçu ? "),
                  GestureDetector(
                    onTap: (_resendCooldown > 0 || isResending)
                        ? null
                        : _resendCode,
                    child: Text(
                      _resendCooldown > 0
                          ? "Renvoyer (${_resendCooldown}s)"
                          : "Renvoyer",
                      style: TextStyle(
                          color: _resendCooldown > 0
                              ? Colors.grey
                              : const Color(0xFF6B48FF),
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}