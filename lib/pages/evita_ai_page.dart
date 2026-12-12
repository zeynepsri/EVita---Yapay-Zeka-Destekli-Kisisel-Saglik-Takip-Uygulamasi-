import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/evita_ai_engine.dart';
import '../services/evita_ai_service.dart';
import '../services/firestore_service.dart';
import '../theme/evita_theme.dart';

class EvitaAiPage extends StatefulWidget {
  const EvitaAiPage({
    super.key,
    required this.selectedDateId,
  });

  final String selectedDateId;

  @override
  State<EvitaAiPage> createState() => _EvitaAiPageState();
}

class _EvitaAiPageState extends State<EvitaAiPage> {
  final Color primaryPurple = const Color(0xFF6C5CE7);
  final Color softPurple = const Color(0xFFA29BFE);
  final Color accentMint = const Color(0xFF00B894);
  final Color darkText = const Color(0xFF2D2A40);
  final Color background = const Color(0xFFF8F7FF);

  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final EvitaAiService _aiService = EvitaAiService();

  final List<_ChatMessage> _messages = [
    _ChatMessage(
      isUser: false,
      text:
          'Merhaba, ben EVita AI. Bugünkü beslenmene göre öneri yapabilir, öğün alternatifi sunabilir ve düşük tempolu spor önerebilirim.\n\n'
          'Not: Cihazda yanıtlanamayan sorular, bugünkü beslenme özetin ve profil bilgilerinle birlikte yanıt üretmek için Google Gemini\'ye gönderilir. Tıbbi tavsiye yerine geçmez.',
    ),
  ];

  bool _isSending = false;
  String? _pendingMealType;

  final List<String> _quickPrompts = const [
    'Kahvaltıda ne yemeliyim?',
    'Öğle yemeğinde ne yemeliyim?',
    'Akşam yemeğinde ne yemeliyim?',
    'Ara öğünde ne yemeliyim?',
    'Bugün beslenmemi değerlendir?',
    'Düşük tempolu spor yapmak istiyorum, ne önerirsin?',
  ];

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage(String rawMessage) async {
    final message = rawMessage.trim();
    if (message.isEmpty || _isSending) return;
    if (message.length > EvitaAiLimits.promptMaxChars) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Mesaj en fazla ${EvitaAiLimits.promptMaxChars} karakter olabilir.',
          ),
        ),
      );
      return;
    }

    // Geçmiş, yeni mesaj eklenmeden önce alınır; yeni mesaj ayrıca gönderilir.
    final history = _conversationHistory();

    setState(() {
      _messages.add(_ChatMessage(isUser: true, text: message));
      _messageController.clear();
      _isSending = true;
    });
    _scrollToBottom();

    try {
      final context = await _loadAiContext();

      final localResult = EvitaAiEngine.tryAnswerLocally(
        prompt: message,
        context: context,
      );

      if (localResult != null) {
        _pendingMealType = localResult.mealType;
        _addBotMessage(
          localResult.answer,
          showGoalButtons: localResult.needsGoalSelection,
        );
        return;
      }

      final answer = await _aiService.ask(
        prompt: message,
        appContext: context.toGeminiContext(),
        history: history,
      );
      _addBotMessage(answer);
    } catch (e) {
      if (kDebugMode) debugPrint('EVita AI hatası: $e');
      _addBotMessage('Bir hata oluştu. Lütfen biraz sonra tekrar dene.');
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
        _scrollToBottom();
      }
    }
  }

  Future<void> _selectGoal(String goal) async {
    if (_pendingMealType == null || _isSending) return;

    setState(() {
      _messages.add(_ChatMessage(isUser: true, text: goal));
      _isSending = true;
    });
    _scrollToBottom();

    try {
      final context = await _loadAiContext();
      final answer = EvitaAiEngine.suggestMeal(
        mealType: _pendingMealType!,
        goal: goal,
        context: context,
      );

      _pendingMealType = null;
      _addBotMessage(answer);
    } catch (e) {
      if (kDebugMode) debugPrint('Hedef seçimi hatası: $e');
      _addBotMessage('Hedef seçimi işlenirken bir hata oluştu. Lütfen tekrar dene.');
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
        _scrollToBottom();
      }
    }
  }


  List<EvitaAiTurn> _conversationHistory() {
    // Kırpma ve rol eşlemesi EvitaAiService.buildPayload içinde yapılır.
    return _messages
        .map((message) => EvitaAiTurn(isUser: message.isUser, text: message.text))
        .toList();
  }

  void _addBotMessage(String text, {bool showGoalButtons = false}) {
    if (!mounted) return;
    setState(() {
      _messages.add(
        _ChatMessage(
          isUser: false,
          text: text,
          showGoalButtons: showGoalButtons,
        ),
      );
    });
  }

  Future<EvitaAiContext> _loadAiContext() async {
    await FirestoreService.createDailyRecordIfNotExists(widget.selectedDateId);

    final userSnapshot = await FirestoreService.userDoc().get();
    final dailySnapshot = await FirestoreService.dailyRecordDoc(widget.selectedDateId).get();

    final userData = userSnapshot.data() ?? <String, dynamic>{};
    final dailyData = dailySnapshot.data() ?? <String, dynamic>{};

    final meals = <String, List<String>>{};

    for (final mealType in EvitaAiEngine.mealTypes) {
      final items = await FirestoreService.dailyRecordDoc(widget.selectedDateId)
          .collection('meals')
          .doc(mealType)
          .collection('items')
          .orderBy('createdAt', descending: false)
          .get();

      meals[mealType] = items.docs.map((doc) {
        final data = doc.data();
        final foodName = (data['foodName'] ?? '').toString();
        final amountLabel = (data['amountLabel'] ?? data['unitName'] ?? '').toString();
        return amountLabel.isEmpty ? foodName : '$foodName ($amountLabel)';
      }).where((item) => item.trim().isNotEmpty).toList();
    }

    return EvitaAiContext(
      dateId: widget.selectedDateId,
      totalCalories: _toInt(dailyData['totalCalories']),
      totalProtein: _toDouble(dailyData['totalProtein']),
      totalCarbs: _toDouble(dailyData['totalCarbs']),
      totalFat: _toDouble(dailyData['totalFat']),
      waterMl: _toInt(dailyData['waterMl']),
      burnedCalories: _toInt(dailyData['burnedCalories']),
      mealNamesByType: meals,
      goals: (userData['goals'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{},
      profile: (userData['profile'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{},
    );
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value.toDouble();
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.replaceAll(',', '.')) ?? 0;
    return 0;
  }

  static int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.round();
    if (value is num) return value.round();
    if (value is String) return double.tryParse(value.replaceAll(',', '.'))?.round() ?? 0;
    return 0;
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = EvitaPalette.of(context);

    return Container(
      color: palette.background,
      child: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
              child: _header(),
            ),
          ),
          _quickPromptArea(),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              itemCount: _messages.length + (_isSending ? 1 : 0),
              itemBuilder: (context, index) {
                if (_isSending && index == _messages.length) {
                  return _typingBubble();
                }

                final message = _messages[index];
                return _messageBubble(message);
              },
            ),
          ),
          _inputArea(),
        ],
      ),
    );
  }

  Widget _header() {
    final palette = EvitaPalette.of(context);

    return Row(
      children: [
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [palette.primary, palette.secondary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: palette.primary.withValues(alpha: 0.30),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 30),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'EVita AI',
                style: TextStyle(
                  color: palette.text,
                  fontSize: 29,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Beslenme, öğün ve hafif spor asistanı',
                style: TextStyle(
                  color: palette.mutedText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: palette.surface,
            shape: BoxShape.circle,
            border: Border.all(color: palette.border),
          ),
          child: Icon(Icons.history_rounded, color: palette.mutedText),
        ),
      ],
    );
  }

  Widget _quickPromptArea() {
    final palette = EvitaPalette.of(context);
    final icons = [
      Icons.wb_sunny_rounded,
      Icons.light_mode_rounded,
      Icons.nightlight_round,
      Icons.eco_rounded,
      Icons.bar_chart_rounded,
      Icons.directions_run_rounded,
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 6),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: palette.border),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: GridView.builder(
        itemCount: _quickPrompts.length,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 285,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 3.9,
        ),
        itemBuilder: (context, index) {
          final prompt = _quickPrompts[index];
          return InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _sendMessage(prompt),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: palette.surfaceAlt,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: palette.border),
              ),
              child: Row(
                children: [
                  Icon(icons[index], color: palette.primary, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      prompt.replaceAll(', ne önerirsin?', ''),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _messageBubble(_ChatMessage message) {
    final palette = EvitaPalette.of(context);
    final alignment = message.isUser ? Alignment.centerRight : Alignment.centerLeft;
    final bubbleColor = message.isUser ? palette.primary : palette.surface;
    final textColor = message.isUser ? Colors.white : palette.text;

    return Align(
      alignment: alignment,
      child: Row(
        mainAxisAlignment:
            message.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser) ...[
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [palette.primary, palette.secondary]),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 21),
            ),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.78,
              ),
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: bubbleColor,
                gradient: message.isUser
                    ? LinearGradient(colors: [palette.primary, palette.secondary])
                    : null,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(24),
                  topRight: const Radius.circular(24),
                  bottomLeft: Radius.circular(message.isUser ? 24 : 8),
                  bottomRight: Radius.circular(message.isUser ? 8 : 24),
                ),
                border: message.isUser ? null : Border.all(color: palette.border),
                boxShadow: [
                  BoxShadow(
                    color: palette.shadow,
                    blurRadius: 18,
                    offset: const Offset(0, 9),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.text,
                    style: TextStyle(
                      color: textColor,
                      height: 1.48,
                      fontWeight: message.isUser ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                  if (message.showGoalButtons) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _goalButton('Kilo vermek'),
                        _goalButton('Kilomu sabit tutmak'),
                        _goalButton('Kilo almak'),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _goalButton(String label) {
    final palette = EvitaPalette.of(context);
    return ElevatedButton(
      onPressed: () => _selectGoal(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: palette.mint,
        foregroundColor: palette.isDark ? const Color(0xFF06131A) : Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
    );
  }

  Widget _typingBubble() {
    final palette = EvitaPalette.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12, left: 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: palette.border),
        ),
        child: Text(
          'EVita AI düşünüyor...',
          style: TextStyle(color: palette.mutedText, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _inputArea() {
    final palette = EvitaPalette.of(context);

    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        10,
        16,
        12 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: palette.background,
        border: Border(top: BorderSide(color: palette.border)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: palette.surface,
              shape: BoxShape.circle,
              border: Border.all(color: palette.border),
            ),
            child: Icon(Icons.add_rounded, color: palette.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _messageController,
              minLines: 1,
              maxLines: 4,
              maxLength: EvitaAiLimits.promptMaxChars,
              // Sayaç yalnızca sınıra yaklaşınca anlamlı; alanı kalabalık etmesin.
              buildCounter: (context,
                      {required currentLength, required isFocused, maxLength}) =>
                  currentLength > (maxLength ?? 0) - 100
                      ? Text('$currentLength/$maxLength')
                      : null,
              textInputAction: TextInputAction.send,
              onSubmitted: _sendMessage,
              style: TextStyle(color: palette.text),
              decoration: InputDecoration(
                hintText: 'EVita AI’a sor...',
                filled: true,
                fillColor: palette.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: palette.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: palette.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: palette.primary, width: 1.5),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [palette.primary, palette.secondary]),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: palette.primary.withValues(alpha: 0.28),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: IconButton(
              onPressed: _isSending ? null : () => _sendMessage(_messageController.text),
              color: Colors.white,
              icon: const Icon(Icons.send_rounded),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage({
    required this.isUser,
    required this.text,
    this.showGoalButtons = false,
  });

  final bool isUser;
  final String text;
  final bool showGoalButtons;
}
