import 'package:flutter/material.dart';
import 'package:predicto_frontend/services/bot_chat_service.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

class BotScreen extends StatefulWidget {
  const BotScreen({super.key});

  @override
  State<BotScreen> createState() => _BotScreenState();
}

class _BotScreenState extends State<BotScreen> with TickerProviderStateMixin {
  final _botService = BotChatService();
  final TextEditingController _userText = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, String>> _messages = [];
  bool _isLoading = false;
  bool _inputHasFocus = false;

  late AnimationController _typingController;

  // ── Design tokens ──────────────────────────────────────────────────
  static const _bg = Color(0xFF0D0F14);
  static const _surface = Color(0xFF161A22);
  static const _card = Color(0xFF1E2330);
  static const _accent = Color(0xFF4F8EF7);
  static const _accentSoft = Color(0x334F8EF7);
  static const _onBg = Color(0xFFE4E8F0);
  static const _muted = Color(0xFF6B728A);
  static const _divider = Color(0xFF252B3B);
  static const _userBubble = Color(0xFF2C4A8C);

  @override
  void initState() {
    super.initState();
    _typingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _typingController.dispose();
    _scrollController.dispose();
    _userText.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final message = _userText.text.trim();
    if (message.isEmpty || _isLoading) return;

    setState(() {
      _messages.add({"role": "user", "content": message});
      _isLoading = true;
    });
    _userText.clear();
    _scrollToBottom();

    final reply = await _botService.sendMessage(message);

    setState(() {
      _messages.add({"role": "bot", "content": reply});
      _isLoading = false;
    });
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(child: _buildMessageList()),
          _buildInputBar(),
        ],
      ),
    );
  }

  // ── Header ──────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        border: Border(bottom: BorderSide(color: _divider, width: 1)),
      ),
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 12,
        bottom: 14,
        left: 20,
        right: 20,
      ),
      child: Row(
        children: [
          // Back button
          GestureDetector(
            onTap: () => Navigator.maybePop(context),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _divider),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 16,
                color: _onBg,
              ),
            ),
          ),
          const SizedBox(width: 14),

          // Avatar
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4F8EF7), Color(0xFF8B5CF6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: _accent.withOpacity(0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              size: 20,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),

          // Name + status
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Predicto AI',
                  style: TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: _onBg,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: _isLoading
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFF34D399),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color:
                                (_isLoading
                                        ? const Color(0xFFF59E0B)
                                        : const Color(0xFF34D399))
                                    .withOpacity(0.5),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _isLoading ? 'Thinking…' : 'Online',
                      style: const TextStyle(
                        fontSize: 12,
                        color: _muted,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Menu button
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _divider),
            ),
            child: const Icon(Icons.more_horiz_rounded, size: 20, color: _onBg),
          ),
        ],
      ),
    );
  }

  // ── Message list ────────────────────────────────────────────────────
  Widget _buildMessageList() {
    if (_messages.isEmpty) return _buildEmptyState();

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      itemCount: _messages.length + (_isLoading ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _messages.length) return _buildTypingIndicator();
        final msg = _messages[index];
        final isUser = msg["role"] == "user";
        return _AnimatedMessage(
          key: ValueKey(index),
          isUser: isUser,
          content: msg["content"] ?? "",
          index: index,
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4F8EF7), Color(0xFF8B5CF6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: _accent.withOpacity(0.3),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              size: 32,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'How can I help you today?',
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: _onBg,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Ask me anything — I\'m here to assist.',
            style: TextStyle(fontSize: 14, color: _muted),
          ),
          const SizedBox(height: 32),
          _buildSuggestions(),
        ],
      ),
    );
  }

  Widget _buildSuggestions() {
    const chips = [
      '✦  Summarize a topic',
      '✦  Write some code',
      '✦  Explain a concept',
    ];
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: chips.map((label) {
        return GestureDetector(
          onTap: () {
            _userText.text = label.replaceAll('✦  ', '');
            _sendMessage();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _divider),
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: _onBg,
                letterSpacing: 0.1,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _BotAvatar(),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomRight: Radius.circular(18),
                bottomLeft: Radius.circular(4),
              ),
              border: Border.all(color: _divider),
            ),
            child: _TypingDots(controller: _typingController),
          ),
        ],
      ),
    );
  }

  // ── Input bar ───────────────────────────────────────────────────────
  Widget _buildInputBar() {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        border: Border(top: BorderSide(color: _divider, width: 1)),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.of(context).padding.bottom + 12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Focus(
              onFocusChange: (v) => setState(() => _inputHasFocus = v),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _inputHasFocus ? _accent : _divider,
                    width: _inputHasFocus ? 1.5 : 1,
                  ),
                  boxShadow: _inputHasFocus
                      ? [
                          BoxShadow(
                            color: _accent.withOpacity(0.15),
                            blurRadius: 12,
                          ),
                        ]
                      : [],
                ),
                child: TextField(
                  controller: _userText,
                  style: const TextStyle(
                    color: _onBg,
                    fontSize: 15,
                    height: 1.4,
                  ),
                  maxLines: 4,
                  minLines: 1,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendMessage(),
                  decoration: const InputDecoration(
                    hintText: 'Message Predicto…',
                    hintStyle: TextStyle(color: _muted, fontSize: 15),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _sendMessage,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: _isLoading
                    ? null
                    : const LinearGradient(
                        colors: [Color(0xFF4F8EF7), Color(0xFF6366F1)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                color: _isLoading ? _card : null,
                borderRadius: BorderRadius.circular(16),
                boxShadow: _isLoading
                    ? []
                    : [
                        BoxShadow(
                          color: _accent.withOpacity(0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
              ),
              child: _isLoading
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _muted,
                      ),
                    )
                  : const Icon(
                      Icons.arrow_upward_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Animated message bubble ─────────────────────────────────────────
class _AnimatedMessage extends StatefulWidget {
  final bool isUser;
  final String content;
  final int index;

  const _AnimatedMessage({
    super.key,
    required this.isUser,
    required this.content,
    required this.index,
  });

  @override
  State<_AnimatedMessage> createState() => _AnimatedMessageState();
}

class _AnimatedMessageState extends State<_AnimatedMessage>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _opacity;
  late Animation<Offset> _slide;

  static const _bg = Color(0xFF0D0F14);
  static const _card = Color(0xFF1E2330);
  static const _accent = Color(0xFF4F8EF7);
  static const _onBg = Color(0xFFE4E8F0);
  static const _muted = Color(0xFF6B728A);
  static const _divider = Color(0xFF252B3B);
  static const _userBubble = Color(0xFF2C4A8C);

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _opacity = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: Offset(widget.isUser ? 0.08 : -0.08, 0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: widget.isUser
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            children: widget.isUser
                ? [_bubble(), const SizedBox(width: 8), _UserAvatar()]
                : [_BotAvatar(), const SizedBox(width: 10), _bubble()],
          ),
        ),
      ),
    );
  }

  Widget _bubble() {
    return Flexible(
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.72,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: widget.isUser ? _userBubble : _card,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: widget.isUser
                ? const Radius.circular(18)
                : const Radius.circular(4),
            bottomRight: widget.isUser
                ? const Radius.circular(4)
                : const Radius.circular(18),
          ),
          border: Border.all(
            color: widget.isUser ? _accent.withOpacity(0.3) : _divider,
          ),
          boxShadow: widget.isUser
              ? [
                  BoxShadow(
                    color: _accent.withOpacity(0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: widget.isUser
            ? Text(
                widget.content,
                style: const TextStyle(color: _onBg, fontSize: 15, height: 1.5),
              )
            : MarkdownBody(
                data: widget.content,
                styleSheet: MarkdownStyleSheet(
                  p: const TextStyle(color: _onBg, fontSize: 15, height: 1.6),
                  code: const TextStyle(
                    color: Color(0xFF93C5FD),
                    backgroundColor: Color(0xFF111827),
                    fontFamily: 'monospace',
                    fontSize: 13,
                  ),
                  codeblockDecoration: BoxDecoration(
                    color: const Color(0xFF111827),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _divider),
                  ),
                  blockquoteDecoration: BoxDecoration(
                    border: Border(left: BorderSide(color: _accent, width: 3)),
                  ),
                  h1: const TextStyle(
                    color: _onBg,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                  h2: const TextStyle(
                    color: _onBg,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                  h3: const TextStyle(
                    color: _onBg,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                  strong: const TextStyle(
                    color: _onBg,
                    fontWeight: FontWeight.w700,
                  ),
                  em: const TextStyle(
                    color: Color(0xFFA5B4FC),
                    fontStyle: FontStyle.italic,
                  ),
                  listBullet: const TextStyle(color: _accent),
                  a: const TextStyle(color: _accent),
                ),
              ),
      ),
    );
  }
}

// ── Avatar widgets ───────────────────────────────────────────────────
class _BotAvatar extends StatelessWidget {
  static const _accent = Color(0xFF4F8EF7);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4F8EF7), Color(0xFF8B5CF6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: _accent.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: const Icon(
        Icons.auto_awesome_rounded,
        size: 16,
        color: Colors.white,
      ),
    );
  }
}

class _UserAvatar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: const Color(0xFF252B3B),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF252B3B)),
      ),
      child: const Icon(
        Icons.person_rounded,
        size: 18,
        color: Color(0xFF6B728A),
      ),
    );
  }
}

// ── Typing dots animation ────────────────────────────────────────────
class _TypingDots extends StatelessWidget {
  final AnimationController controller;
  static const _accent = Color(0xFF4F8EF7);

  const _TypingDots({required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final phase = (controller.value - i * 0.18).clamp(0.0, 1.0);
            final scale = (1 + 0.5 * (1 - (phase * 2 - 1).abs())).clamp(
              0.8,
              1.5,
            );
            return Padding(
              padding: EdgeInsets.only(right: i < 2 ? 5 : 0),
              child: Transform.scale(
                scale: scale,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: _accent.withOpacity(0.5 + 0.5 * scale - 0.8),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
