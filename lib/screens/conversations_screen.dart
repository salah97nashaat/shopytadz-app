import 'package:flutter/material.dart';
import '../core/constants/syria_data.dart';
import '../core/theme/app_theme.dart';
import '../state/app_controller.dart';
import 'auth_screen.dart';
import 'chat_room_screen.dart';

class ConversationsScreen extends StatelessWidget {
  final AppController controller;
  const ConversationsScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (!controller.isLoggedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('المحادثات')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.forum_outlined,
                  size: 62,
                  color: AppTheme.primary.withValues(alpha: 0.7),
                ),
                const SizedBox(height: 14),
                const Text(
                  'سجّل دخولك لمتابعة محادثاتك مع البائعين والمشترين',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AuthScreen(controller: controller),
                      ),
                    );
                  },
                  child: const Text('تسجيل الدخول'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final convs = controller.conversations;

    return Scaffold(
      appBar: AppBar(title: const Text('المحادثات')),
      body: RefreshIndicator(
        onRefresh: controller.refreshConversations,
        child: convs.isEmpty
            ? ListView(
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height * 0.25),
                  Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 56,
                    color: theme.colorScheme.onSurfaceVariant
                        .withValues(alpha: 0.45),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'لا توجد محادثات بعد',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'تواصل مع أي بائع من صفحة الإعلان وستظهر محادثاتك هنا.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.all(14),
                itemCount: convs.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, idx) {
                  final conv = convs[idx];
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      leading: CircleAvatar(
                        backgroundColor:
                            AppTheme.primary.withValues(alpha: 0.14),
                        child: const Icon(
                          Icons.person_rounded,
                          color: AppTheme.primary,
                        ),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              conv.otherUserName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Text(
                            formatRelativeArabicTime(conv.lastMessageAt),
                            style: TextStyle(
                              fontSize: 11,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (conv.listingTitle.isNotEmpty)
                            Text(
                              conv.listingTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppTheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          const SizedBox(height: 2),
                          Text(
                            conv.lastMessage.isEmpty
                                ? 'ابدأ المحادثة...'
                                : conv.lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatRoomScreen(
                              controller: controller,
                              conversation: conv,
                            ),
                          ),
                        ).then((_) => controller.refreshConversations());
                      },
                    ),
                  );
                },
              ),
      ),
    );
  }
}
