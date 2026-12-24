import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/constants/syria_data.dart';
import '../core/theme/app_theme.dart';
import '../models/models.dart';
import '../state/app_controller.dart';

class ChatRoomScreen extends StatefulWidget {
  final AppController controller;
  final ChatConversation conversation;

  const ChatRoomScreen({
    super.key,
    required this.controller,
    required this.conversation,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  List<ChatMessage> _localMessages = [];
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    final msgs = await widget.controller.repo
        .fetchMessages(widget.conversation.id);
    if (mounted) {
      setState(() => _localMessages = msgs);
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    final me = widget.controller.currentUser;
    if (text.isEmpty || me == null || _sending) return;

    setState(() => _sending = true);
    _msgCtrl.clear();
    try {
      final msg = await widget.controller.repo.sendMessage(
        conversationId: widget.conversation.id,
        senderId: me.id,
        body: text,
      );
      if (widget.controller.isDemoMode && mounted) {
        setState(() => _localMessages = [..._localMessages, msg]);
      }
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر إرسال الرسالة: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _openWhatsapp() async {
    final phone = widget.conversation.otherUserPhone;
    if (phone.isEmpty) return;
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final uri = Uri.parse('https://wa.me/$digits');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _blockOther() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حظر المستخدم'),
        content: Text(
          'هل تريد حظر "${widget.conversation.otherUserName}" وإخفاء محادثاته وإعلاناته؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              minimumSize: const Size(88, 40),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حظر'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.controller.blockUser(widget.conversation.otherUserId);
      if (mounted) Navigator.pop(context);
    }
  }

  Widget _buildMessageList(List<ChatMessage> messages, String myId) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'اكتب رسالتك الأولى للاستفسار عن "${widget.conversation.listingTitle}"',
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      );
    }

    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      itemCount: messages.length,
      itemBuilder: (_, idx) {
        final msg = messages[idx];
        final isMe = msg.senderId == myId;
        return Align(
          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.76,
            ),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isMe
                  ? AppTheme.primary
                  : (isDark ? const Color(0xFF1C2B26) : Colors.white),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(isMe ? 16 : 4),
                bottomRight: Radius.circular(isMe ? 4 : 16),
              ),
              border: isMe
                  ? null
                  : Border.all(
                      color: theme.dividerColor.withValues(alpha: 0.25),
                    ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  msg.body,
                  style: TextStyle(
                    fontSize: 14.5,
                    color: isMe ? Colors.white : theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  formatRelativeArabicTime(msg.createdAt),
                  style: TextStyle(
                    fontSize: 10.5,
                    color: isMe
                        ? Colors.white.withValues(alpha: 0.75)
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final myId = widget.controller.currentUser?.id ?? '';
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.conversation.otherUserName,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            if (widget.conversation.listingTitle.isNotEmpty)
              Text(
                widget.conversation.listingTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppTheme.primary,
                ),
              ),
          ],
        ),
        actions: [
          if (widget.conversation.otherUserPhone.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.message_rounded, color: Color(0xFF16A34A)),
              tooltip: 'مراسلة عبر واتساب',
              onPressed: _openWhatsapp,
            ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'block') _blockOther();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'block',
                child: Row(
                  children: [
                    Icon(Icons.block_rounded, size: 19, color: Colors.red),
                    SizedBox(width: 8),
                    Text('حظر المستخدم'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: widget.controller.isDemoMode
                ? _buildMessageList(_localMessages, myId)
                : StreamBuilder<List<ChatMessage>>(
                    stream: widget.controller.repo
                        .watchMessages(widget.conversation.id),
                    initialData: _localMessages,
                    builder: (_, snap) {
                      final msgs = snap.data ?? _localMessages;
                      return _buildMessageList(msgs, myId);
                    },
                  ),
          ),
          // Text-only lightweight composer
          SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              decoration: BoxDecoration(
                color: theme.cardColor,
                border: Border(
                  top: BorderSide(
                    color: theme.dividerColor.withValues(alpha: 0.25),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      maxLength: 1000,
                      maxLines: 3,
                      minLines: 1,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        counterText: '',
                        hintText: 'اكتب رسالتك هنا...',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(46, 46),
                    ),
                    onPressed: _sending ? null : _send,
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
