import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'login_screen.dart';

// ✅ URL de base centralisée — change uniquement ici si besoin
const String baseUrl = "http://192.168.100.13:3000";

class ProfileScreen extends StatefulWidget {
  final String email;
  const ProfileScreen({super.key, required this.email});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  final _oldPassController = TextEditingController();
  final _newPassController = TextEditingController();
  final _confirmPassController = TextEditingController();
  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _showPasswordSection = false;

  bool notifDepenses = true;
  bool notifBudget = true;
  bool notifDepassement = true;

  bool isLoading = false;
  bool isSaving = false;
  File? _imageFile;
  String? _photoUrl;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _oldPassController.dispose();
    _newPassController.dispose();
    _confirmPassController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() => isLoading = true);
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/profile?email=${widget.email}"),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _nameController.text = data["name"] ?? "";
          _photoUrl = data["avatar"];
          notifDepenses = data["notif_depenses"] == 1 || data["notif_depenses"] == true;
          notifBudget = data["notif_budget"] == 1 || data["notif_budget"] == true;
          notifDepassement = data["notif_depassement"] == 1 || data["notif_depassement"] == true;
        });
      }
    } catch (e) {
      showMessage("Erreur de chargement du profil");
    }
    setState(() => isLoading = false);
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked != null) setState(() => _imageFile = File(picked.path));
  }

  Future<void> _saveProfile() async {
    if (_nameController.text.trim().isEmpty) {
      showMessage("Le nom ne peut pas être vide");
      return;
    }

    if (_showPasswordSection) {
      if (_oldPassController.text.isEmpty || _newPassController.text.isEmpty) {
        showMessage("Remplissez les deux champs de mot de passe");
        return;
      }
      if (_newPassController.text.length < 8) {
        showMessage("Nouveau mot de passe minimum 8 caractères");
        return;
      }
      if (_newPassController.text != _confirmPassController.text) {
        showMessage("Les mots de passe ne correspondent pas");
        return;
      }
    }

    setState(() => isSaving = true);
    try {
      final Map<String, dynamic> body = {
        "email": widget.email,
        "name": _nameController.text.trim(),
        "notif_depenses": notifDepenses,
        "notif_budget": notifBudget,
        "notif_depassement": notifDepassement,
      };

      if (_showPasswordSection && _oldPassController.text.isNotEmpty) {
        body["old_password"] = _oldPassController.text;
        body["new_password"] = _newPassController.text;
      }

      final response = await http.put(
        Uri.parse("$baseUrl/profile"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        showMessage("✅ Profil mis à jour !");
        _oldPassController.clear();
        _newPassController.clear();
        _confirmPassController.clear();
        setState(() => _showPasswordSection = false);
        await _loadProfile();
      } else {
        showMessage(data["message"] ?? "Erreur de sauvegarde");
      }
    } catch (e) {
      showMessage("Erreur serveur");
    }
    setState(() => isSaving = false);
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text("Déconnexion",
            style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
        content: const Text("Voulez-vous vraiment vous déconnecter ?",
            style: TextStyle(color: Colors.grey)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Annuler", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false);
            },
            child: const Text("Déconnecter", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      backgroundColor: msg.contains("✅") ? const Color(0xFF2E7D32) : Colors.red,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text("Mon Profil", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF6B48FF),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
              icon: const Icon(Icons.logout),
              tooltip: "Déconnecter",
              onPressed: _logout),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF6B48FF)))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildPhotoSection(),
                  const SizedBox(height: 20),

                  // ── Informations personnelles ───────────────────────────
                  _buildCard(
                    title: "Informations personnelles",
                    icon: Icons.person_outline,
                    children: [
                      TextField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          labelText: "Nom complet",
                          prefixIcon: const Icon(Icons.person, color: Color(0xFF6B48FF)),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: Color(0xFF6B48FF), width: 1.5)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        initialValue: widget.email,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: "Email",
                          prefixIcon: const Icon(Icons.email_outlined, color: Colors.grey),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          filled: true,
                          fillColor: Colors.grey[100],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ── Changer mot de passe ────────────────────────────────
                  _buildCard(
                    title: "Sécurité",
                    icon: Icons.lock_outline,
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          _showPasswordSection ? "Masquer" : "Modifier le mot de passe",
                          style: const TextStyle(
                              color: Color(0xFF6B48FF), fontWeight: FontWeight.w500),
                        ),
                        trailing: Icon(
                          _showPasswordSection
                              ? Icons.keyboard_arrow_up
                              : Icons.keyboard_arrow_down,
                          color: const Color(0xFF6B48FF),
                        ),
                        onTap: () => setState(() => _showPasswordSection = !_showPasswordSection),
                      ),
                      if (_showPasswordSection) ...[
                        const Divider(),
                        const SizedBox(height: 8),
                        // Ancien mot de passe
                        TextField(
                          controller: _oldPassController,
                          obscureText: _obscureOld,
                          decoration: InputDecoration(
                            labelText: "Ancien mot de passe",
                            prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF6B48FF)),
                            suffixIcon: IconButton(
                              icon: Icon(_obscureOld
                                  ? Icons.visibility_off
                                  : Icons.visibility),
                              onPressed: () => setState(() => _obscureOld = !_obscureOld),
                            ),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: Color(0xFF6B48FF), width: 1.5)),
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Nouveau mot de passe
                        TextField(
                          controller: _newPassController,
                          obscureText: _obscureNew,
                          decoration: InputDecoration(
                            labelText: "Nouveau mot de passe",
                            prefixIcon: const Icon(Icons.lock_open, color: Color(0xFF6B48FF)),
                            suffixIcon: IconButton(
                              icon: Icon(_obscureNew
                                  ? Icons.visibility_off
                                  : Icons.visibility),
                              onPressed: () => setState(() => _obscureNew = !_obscureNew),
                            ),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: Color(0xFF6B48FF), width: 1.5)),
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Confirmer mot de passe
                        TextField(
                          controller: _confirmPassController,
                          obscureText: _obscureConfirm,
                          decoration: InputDecoration(
                            labelText: "Confirmer le mot de passe",
                            prefixIcon: const Icon(Icons.lock_reset, color: Color(0xFF6B48FF)),
                            suffixIcon: IconButton(
                              icon: Icon(_obscureConfirm
                                  ? Icons.visibility_off
                                  : Icons.visibility),
                              onPressed: () =>
                                  setState(() => _obscureConfirm = !_obscureConfirm),
                            ),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(color: Color(0xFF6B48FF), width: 1.5)),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ── Notifications ───────────────────────────────────────
                  _buildCard(
                    title: "Notifications push",
                    icon: Icons.notifications_outlined,
                    children: [
                      _notifTile(
                          "Nouvelles dépenses",
                          "Recevoir une alerte à chaque dépense",
                          notifDepenses,
                          (v) => setState(() => notifDepenses = v)),
                      _notifTile(
                          "Alertes budget",
                          "Vous avertir à 80% du budget",
                          notifBudget,
                          (v) => setState(() => notifBudget = v)),
                      _notifTile(
                          "Dépassement budget",
                          "Alerte en cas de dépassement",
                          notifDepassement,
                          (v) => setState(() => notifDepassement = v)),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ── Bouton Sauvegarder ──────────────────────────────────
                  ElevatedButton.icon(
                    onPressed: isSaving ? null : _saveProfile,
                    icon: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.save),
                    label: Text(isSaving ? "Sauvegarde..." : "Sauvegarder les modifications"),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52),
                      backgroundColor: const Color(0xFF6B48FF),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ── Bouton Déconnexion ──────────────────────────────────
                  OutlinedButton.icon(
                    onPressed: _logout,
                    icon: const Icon(Icons.logout, color: Colors.red),
                    label: const Text("Déconnexion",
                        style: TextStyle(color: Colors.red)),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52),
                      side: const BorderSide(color: Colors.red),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
    );
  }

  Widget _buildPhotoSection() {
    return Center(
      child: Stack(
        children: [
          CircleAvatar(
            radius: 55,
            backgroundColor: const Color(0xFF6B48FF).withOpacity(0.1),
            backgroundImage: _imageFile != null
                ? FileImage(_imageFile!)
                : (_photoUrl != null && _photoUrl!.isNotEmpty
                    ? NetworkImage(_photoUrl!) as ImageProvider
                    : null),
            child: (_imageFile == null && (_photoUrl == null || _photoUrl!.isEmpty))
                ? const Icon(Icons.person, size: 55, color: Color(0xFF6B48FF))
                : null,
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: GestureDetector(
              onTap: _pickImage,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFF6B48FF),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(Icons.camera_alt, size: 18, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(
      {required String title,
      required IconData icon,
      required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: const Color(0xFF6B48FF), size: 20),
            const SizedBox(width: 8),
            Text(title,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold)),
          ]),
          const Divider(height: 20),
          ...children,
        ],
      ),
    );
  }

  Widget _notifTile(String title, String subtitle, bool value,
      Function(bool) onChanged) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle,
          style: const TextStyle(fontSize: 12, color: Colors.grey)),
      value: value,
      onChanged: onChanged,
      activeColor: const Color(0xFF6B48FF),
    );
  }
}