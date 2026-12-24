import 'package:flutter/material.dart';
import '../core/constants/syria_data.dart';
import '../core/theme/app_theme.dart';
import '../state/app_controller.dart';
import '../widgets/listing_card.dart';
import 'auth_screen.dart';
import 'listing_detail_screen.dart';
import 'privacy_policy_screen.dart';

class ProfileScreen extends StatelessWidget {
  final AppController controller;
  const ProfileScreen({super.key, required this.controller});

  Future<void> _editProfileDialog(BuildContext context) async {
    final user = controller.currentUser;
    if (user == null) return;
    final nameCtrl = TextEditingController(text: user.fullName);
    var gov = syrianGovernorates.contains(user.governorate)
        ? user.governorate
        : syrianGovernorates.first;

    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('تعديل بيانات الحساب'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'الاسم الكامل'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: gov,
                decoration: const InputDecoration(labelText: 'المحافظة'),
                items: syrianGovernorates
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => gov = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(90, 42)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    if (save == true && nameCtrl.text.trim().length >= 2) {
      await controller.updateProfile(fullName: nameCtrl.text, governorate: gov);
    }
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الحساب نهائياً'),
        content: const Text(
          'سيتم حذف حسابك وجميع إعلاناتك ومحادثاتك نهائياً ولا يمكن التراجع عن هذه الخطوة. هل أنت متأكد؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              minimumSize: const Size(100, 42),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف نهائي'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await controller.deleteMyAccount();
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حذف حسابك بنجاح.')),
        );
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر حذف الحساب: $e')),
        );
      }
    }
  }

  Future<void> _changePhoneDialog(BuildContext context) async {
    final user = controller.currentUser;
    if (user == null) return;
    final phoneCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final newPhone = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تغيير رقم الهاتف'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'الرقم الحالي: ${formatSyrianPhoneDisplay(user.phone)}',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                inputFormatters: [SyrianPhoneInputFormatter()],
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'رقم الهاتف الجديد (بدون صفر)',
                  hintText: '9XX XXX XXX',
                  suffixText: '+963',
                ),
                validator: (v) {
                  if (v == null || normalizeSyrianPhone(v) == null) {
                    return 'أدخل 9 أرقام تبدأ بـ 9 بدون صفر';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(96, 42)),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, phoneCtrl.text);
              }
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );

    if (newPhone == null) return;
    try {
      await controller.changeMyPhone(newPhone);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تغيير رقم هاتفك بنجاح!')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  void _openPrivacyPolicy(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = controller.currentUser;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('حسابي')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          // Header Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: user == null
                  ? Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Image.asset(
                            'assets/images/logo.png',
                            width: 64,
                            height: 64,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'مرحباً بك في ShopyTadz',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'سجّل دخولك برقم هاتفك لنشر إعلاناتك وإدارتها بسهولة.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    AuthScreen(controller: controller),
                              ),
                            );
                          },
                          child: const Text('تسجيل الدخول / حساب جديد'),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor:
                              AppTheme.primary.withValues(alpha: 0.14),
                          child: const Icon(
                            Icons.person_rounded,
                            size: 32,
                            color: AppTheme.primary,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      user.fullName,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  if (user.isAdmin) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.navy,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'إدارة',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${formatSyrianPhoneDisplay(user.phone)} • ${user.governorate}',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          tooltip: 'تعديل الملف الشخصي',
                          onPressed: () => _editProfileDialog(context),
                        ),
                      ],
                    ),
            ),
          ),

          // Admin Moderation Panel (Only visible to Admins)
          if (user != null && user.isAdmin) ...[
            const SizedBox(height: 16),
            const Text(
              'لوحة الإدارة — البلاغات المعلّقة',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Card(
              child: controller.pendingReports.isEmpty
                  ? const ListTile(
                      leading: Icon(Icons.verified_user_outlined,
                          color: AppTheme.primary),
                      title: Text('لا توجد بلاغات معلّقة حالياً'),
                    )
                  : Column(
                      children: controller.pendingReports.map((r) {
                        return ListTile(
                          leading: const Icon(Icons.flag_rounded,
                              color: Colors.orange),
                          title: Text(r.reason),
                          subtitle: r.details.isNotEmpty
                              ? Text(r.details)
                              : Text(formatRelativeArabicTime(r.createdAt)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (r.listingId != null)
                                IconButton(
                                  tooltip: 'حذف الإعلان',
                                  icon: const Icon(Icons.delete_outline,
                                      color: Colors.red),
                                  onPressed: () async {
                                    await controller
                                        .deleteListing(r.listingId!);
                                    await controller.resolveReport(
                                        r.id, 'resolved');
                                  },
                                ),
                              IconButton(
                                tooltip: 'إغلاق البلاغ',
                                icon: const Icon(Icons.check_circle_outline,
                                    color: AppTheme.primary),
                                onPressed: () =>
                                    controller.resolveReport(r.id, 'dismissed'),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
            ),
          ],

          // My Listings
          if (user != null) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                const Text(
                  'إعلاناتي',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(width: 8),
                Text(
                  '(${controller.myListings.length})',
                  style: TextStyle(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (controller.myListings.isEmpty)
              const Card(
                child: ListTile(
                  leading: Icon(Icons.campaign_outlined),
                  title: Text('لم تنشر أي إعلان بعد'),
                  subtitle: Text('اضغط على زر "إضافة" في الأسفل لنشر إعلانك الأول.'),
                ),
              )
            else
              ...controller.myListings.map(
                (ad) => ListingCard(
                  listing: ad,
                  isFavorite: controller.isFavorite(ad.id),
                  onFavoriteTap: () => controller.toggleFavorite(ad.id),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ListingDetailScreen(
                          controller: controller,
                          listing: ad,
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],

          // App Settings
          const SizedBox(height: 18),
          const Text(
            'الإعدادات والخصوصية',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: const Text('الوضع الداكن'),
                  value: controller.isDarkMode,
                  onChanged: controller.toggleDarkMode,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('سياسة الخصوصية'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _openPrivacyPolicy(context),
                ),
                if (user != null) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.phone_android_rounded),
                    title: const Text('تغيير رقم الهاتف'),
                    subtitle: Text(
                      formatSyrianPhoneDisplay(user.phone),
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _changePhoneDialog(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.logout_rounded),
                    title: const Text('تسجيل الخروج'),
                    onTap: controller.logout,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.delete_forever_outlined,
                        color: Colors.red.shade700),
                    title: Text(
                      'حذف الحساب نهائياً',
                      style: TextStyle(color: Colors.red.shade700),
                    ),
                    onTap: () => _confirmDeleteAccount(context),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
