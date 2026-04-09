import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// ─────────────────────────────────────────────────────────────────────────────
// MODÈLE DE MESSAGE
// ─────────────────────────────────────────────────────────────────────────────
enum MessageRole { user, assistant }

class ChatMessage {
  final String text;
  final MessageRole role;
  final DateTime timestamp;
  final List<_ActionButton>? actions;
  final bool isTyping;

  ChatMessage({
    required this.text,
    required this.role,
    required this.timestamp,
    this.actions,
    this.isTyping = false,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// SCREEN PRINCIPALE
// ─────────────────────────────────────────────────────────────────────────────
class ChatbotScreen extends StatefulWidget {
  final String userName; // ← reçoit le vrai nom

  const ChatbotScreen({super.key, this.userName = ''});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen>
    with TickerProviderStateMixin {

  // ── Config Groq ───────────────────────────────────────────────────────────
  static const String _groqApiKey =
      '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';

  static const String _groqUrl =
      'https://api.groq.com/openai/v1/chat/completions';

  static const String _groqModel = 'openai/gpt-oss-20b';

  // Prompt système financier
  static const String _systemPrompt = '''
Tu es un assistant financier personnel intelligent et bienveillant. 
Réponds toujours en français, de façon concise et pratique (2-3 phrases maximum). 
Utilise des emojis pertinents pour rendre tes réponses claires.
Fournis des conseils concrets et chiffrés si possible.
''';

  // ── State ─────────────────────────────────────────────────────────────────
  final List<ChatMessage> _messages = [];
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = false;

  final List<Map<String, String>> _suggestions = [
    {'icon': '📊', 'text': 'Analyse mes dépenses du mois'},
    {'icon': '💰', 'text': 'Comment économiser plus?'},
    {'icon': '🎯', 'text': 'État de mes objectifs'},
  ];

  @override
  void initState() {
    super.initState();
    _addWelcomeMessage();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _addWelcomeMessage() {
    // Utilise le vrai nom s'il est disponible, sinon un message générique
    final greeting = widget.userName.isNotEmpty
        ? '👋 Bonjour ${widget.userName} !'
        : '👋 Bonjour !';

    _messages.add(ChatMessage(
      text: '$greeting\n\n'
          'Je suis votre assistant financier personnel. '
          'Je peux vous aider à optimiser vos dépenses, analyser vos habitudes et '
          'atteindre vos objectifs financiers.',
      role: MessageRole.assistant,
      timestamp: DateTime.now(),
    ));
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inSeconds < 60) return 'À l\'instant';
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty || _isLoading) return;

    setState(() {
      _messages.add(ChatMessage(
        text: text.trim(),
        role: MessageRole.user,
        timestamp: DateTime.now(),
      ));
      _isLoading = true;
      _messages.add(ChatMessage(
        text: '',
        role: MessageRole.assistant,
        timestamp: DateTime.now(),
        isTyping: true,
      ));
    });

    _inputController.clear();
    _scrollToBottom();

    try {
      final response = await _callGroq(text.trim());

      setState(() {
        _messages.removeWhere((m) => m.isTyping);
        _isLoading = false;

        List<_ActionButton>? actions;
        if (text.toLowerCase().contains('dépenses') ||
            text.toLowerCase().contains('analyse')) {
          actions = [
            _ActionButton(icon: '📊', label: 'Voir détails'),
            _ActionButton(icon: '🎯', label: 'Mes objectifs'),
            _ActionButton(icon: '💡', label: 'Conseils'),
            _ActionButton(icon: '📈', label: 'Prévisions'),
          ];
        }

        _messages.add(ChatMessage(
          text: response,
          role: MessageRole.assistant,
          timestamp: DateTime.now(),
          actions: actions,
        ));
      });
    } catch (e) {
      setState(() {
        _messages.removeWhere((m) => m.isTyping);
        _isLoading = false;
        _messages.add(ChatMessage(
          text: '⚠️ Erreur : $e\n\nVeuillez réessayer.',
          role: MessageRole.assistant,
          timestamp: DateTime.now(),
        ));
      });
    }

    _scrollToBottom();
  }

  // ── Appel API Groq ────────────────────────────────────────────────────────
  Future<String> _callGroq(String userMessage) async {
    const int maxRetries = 3;
    int retryCount = 0;

    while (retryCount < maxRetries) {
      try {
        final body = jsonEncode({
          'model': _groqModel,
          'messages': [
            {
              'role': 'system',
              'content': _systemPrompt,
            },
            {
              'role': 'user',
              'content': userMessage,
            },
          ],
          'temperature': 0.7,
          'max_tokens': 500,
        });

        final response = await http.post(
          Uri.parse(_groqUrl),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $_groqApiKey',
          },
          body: body,
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final choices = data['choices'] as List?;
          if (choices != null && choices.isNotEmpty) {
            final message = choices[0]['message'];
            return message['content'] as String;
          }
          return "L'IA n'a pas pu générer de réponse.";
        } else if (response.statusCode == 429) {
          retryCount++;
          if (retryCount < maxRetries) {
            await Future.delayed(Duration(seconds: 2 * retryCount * retryCount));
            continue;
          }
          return "⚠️ Service surchargé. Réessayez dans quelques secondes.";
        } else {
          final errorBody = jsonDecode(response.body);
          final errorMsg =
              errorBody['error']?['message'] ?? 'Erreur inconnue';
          return "⚠️ Erreur ${response.statusCode}: $errorMsg";
        }
      } catch (e) {
        return "⚠️ Erreur de connexion : $e";
      }
    }
    return "⚠️ Échec après plusieurs tentatives.";
  }

  // ── Header ────────────────────────────────────────────────────────────────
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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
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
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withOpacity(0.3)),
                ),
                child: const Icon(Icons.auto_awesome_rounded,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Assistant IA Financier',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white),
                    ),
                    const SizedBox(height: 2),
                    // Affiche le nom dans le sous-titre du header si disponible
                    Text(
                      widget.userName.isNotEmpty
                          ? 'Bonjour ${widget.userName} 👋'
                          : 'Conseiller personnel intelligent',
                      style: const TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: const Color(0xFF4CAF50).withOpacity(0.5)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                          color: Color(0xFF4CAF50), shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'En ligne',
                      style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF4CAF50),
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Liste des messages ────────────────────────────────────────────────────
  Widget _buildMessages() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            children: [
              _buildMessageBubble(_messages[0]),
              if (_messages.length == 1) ...[
                const SizedBox(height: 12),
                _buildSuggestionsLabel(),
                const SizedBox(height: 8),
                ..._suggestions.map((s) => _buildSuggestionChip(s)),
              ],
            ],
          );
        }
        return _buildMessageBubble(_messages[index]);
      },
    );
  }

  Widget _buildSuggestionsLabel() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          const Icon(Icons.lightbulb_outline_rounded,
              size: 14, color: Color(0xFFFF9800)),
          const SizedBox(width: 4),
          Text('Questions suggérées',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
        ],
      ),
    );
  }

  Widget _buildSuggestionChip(Map<String, String> suggestion) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: () => _sendMessage(suggestion['text']!),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              Text(suggestion['icon']!, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 10),
              Text(suggestion['text']!,
                  style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF1A1A2E),
                      fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    final isUser = message.role == MessageRole.user;

    if (message.isTyping) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _buildAvatarIA(),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                  bottomLeft: Radius.circular(4),
                ),
                border: Border.all(color: Colors.grey.shade100),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _TypingDot(delay: 0),
                  const SizedBox(width: 4),
                  _TypingDot(delay: 200),
                  const SizedBox(width: 4),
                  _TypingDot(delay: 400),
                  const SizedBox(width: 8),
                  Text('L\'IA analyse vos données...',
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey.shade500)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment:
            isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment:
                isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              if (!isUser) _buildAvatarIA(),
              if (!isUser) const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isUser ? const Color(0xFF6B48FF) : Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomRight: Radius.circular(isUser ? 4 : 16),
                      bottomLeft: Radius.circular(isUser ? 16 : 4),
                    ),
                    border: isUser
                        ? null
                        : Border.all(color: Colors.grey.shade100),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    message.text,
                    style: TextStyle(
                      fontSize: 13,
                      color:
                          isUser ? Colors.white : const Color(0xFF1A1A2E),
                      height: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.only(top: 4, left: isUser ? 0 : 44),
            child: Text(
              _formatTime(message.timestamp),
              style: TextStyle(fontSize: 10, color: Colors.grey.shade400),
            ),
          ),
          if (message.actions != null && message.actions!.isNotEmpty)
            _buildActionButtons(message.actions!),
          if (!isUser && message.text.toLowerCase().contains('économi'))
            _buildTipCard(),
        ],
      ),
    );
  }

  Widget _buildAvatarIA() {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [Color(0xFF6B48FF), Color(0xFF9B59FF)]),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.auto_awesome_rounded,
          color: Colors.white, size: 16),
    );
  }

  Widget _buildActionButtons(List<_ActionButton> actions) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, left: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bolt_rounded,
                  size: 13, color: Color(0xFFFF9800)),
              const SizedBox(width: 4),
              Text('Actions rapides',
                  style: TextStyle(
                      fontSize: 11, color: Colors.grey.shade500)),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: actions.map((action) {
              return GestureDetector(
                onTap: () => _sendMessage(action.label),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(action.icon,
                          style: const TextStyle(fontSize: 14)),
                      const SizedBox(width: 6),
                      Text(action.label,
                          style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF1A1A2E),
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTipCard() {
    return Padding(
      padding: const EdgeInsets.only(top: 10, left: 40),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFFE082)),
        ),
        child: Row(
          children: [
            const Text('🏆', style: TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Astuce d\'économie personnalisée',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A2E)),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Basée sur vos habitudes de dépenses',
                    style: TextStyle(
                        fontSize: 11, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Suggestions rapides (après premier échange) ───────────────────────────
  Widget _buildSuggestions() {
    if (_messages.length <= 1) return const SizedBox.shrink();
    final quickSuggestions = [
      '💡 Conseils épargne',
      '📊 Résumé du mois',
      '🎯 Mes objectifs',
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SizedBox(
        height: 40,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: quickSuggestions.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, i) => GestureDetector(
            onTap: () => _sendMessage(quickSuggestions[i].substring(3)),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Text(quickSuggestions[i],
                  style: const TextStyle(
                      fontSize: 12, color: Color(0xFF1A1A2E))),
            ),
          ),
        ),
      ),
    );
  }

  // ── Barre de saisie ───────────────────────────────────────────────────────
  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 46,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F5FA),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: _inputController,
                            enabled: !_isLoading,
                            style: const TextStyle(
                                fontSize: 13, color: Color(0xFF1A1A2E)),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              hintText: 'Posez votre question...',
                              hintStyle: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade400),
                              isDense: true,
                            ),
                            onSubmitted: _sendMessage,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Icon(Icons.mic_rounded,
                              size: 20, color: Colors.grey.shade400),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _isLoading
                      ? null
                      : () => _sendMessage(_inputController.text),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _isLoading
                            ? [Colors.grey.shade300, Colors.grey.shade400]
                            : [
                                const Color(0xFF6B48FF),
                                const Color(0xFF9B59FF)
                              ],
                      ),
                      shape: BoxShape.circle,
                      boxShadow: _isLoading
                          ? []
                          : [
                              BoxShadow(
                                color:
                                    const Color(0xFF6B48FF).withOpacity(0.4),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              )
                            ],
                    ),
                    child: Icon(
                      _isLoading
                          ? Icons.hourglass_top_rounded
                          : Icons.send_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.shield_rounded,
                      size: 12, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(
                    'Propulsé par Groq IA • Vos données restent privées 🔒',
                    style: TextStyle(
                        fontSize: 10, color: Colors.grey.shade400),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5FA),
      body: Column(
        children: [
          _buildHeader(),
          Expanded(child: _buildMessages()),
          _buildSuggestions(),
          _buildInputBar(),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// WIDGETS HELPERS
// ─────────────────────────────────────────────────────────────────────────────

class _ActionButton {
  final String icon;
  final String label;
  const _ActionButton({required this.icon, required this.label});
}

class _TypingDot extends StatefulWidget {
  final int delay;
  const _TypingDot({required this.delay});

  @override
  State<_TypingDot> createState() => _TypingDotState();
}

class _TypingDotState extends State<_TypingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _anim = Tween(begin: 0.0, end: -6.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _ctrl.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Transform.translate(
        offset: Offset(0, _anim.value),
        child: Container(
          width: 7,
          height: 7,
          decoration: const BoxDecoration(
            color: Color(0xFF6B48FF),
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}