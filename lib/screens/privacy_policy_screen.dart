import 'package:flutter/material.dart';
import '../core/config/app_config.dart';
import '../core/theme/app_theme.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('سياسة الخصوصية')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          'assets/images/logo.png',
                          width: 44,
                          height: 44,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'سياسة الخصوصية — ShopyTadz',
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'آخر تحديث: ديسمبر 2026',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 28),
                  const Text(
                    'يحترم تطبيق ShopyTadz خصوصية جميع مستخدميه. التطبيق منصة مجانية للإعلانات المبوبة (عقارات، سيارات، إلكترونيات وهواتف، آلات ومعدات، دروس خاصة، إعلانات وظائف) ولا يتضمن أي عمليات دفع مالي أو بنكي داخل التطبيق.',
                    style: TextStyle(height: 1.7, fontSize: 14),
                  ),
                  const SizedBox(height: 18),
                  const _PolicySection(
                    title: '1. البيانات التي نجمعها',
                    body:
                        '• الاسم الكامل ورقم الهاتف والمحافظة عند إنشاء حساب.\n'
                        '• الإعلانات والصور التي تقوم بنشرها باختيارك.\n'
                        '• الرسائل النصية المتبادلة داخل المحادثة بين البائع والمشتري.',
                  ),
                  const _PolicySection(
                    title: '2. استخدام البيانات وحمايتها',
                    body:
                        'تُستخدم بياناتك فقط لعرض الإعلانات وتسهيل التواصل المباشر بين البائعين والمشترين. نحن لا نبيع أو نشارك بياناتك الشخصية مع أي جهة إعلانية أو طرف ثالث.',
                  ),
                  const _PolicySection(
                    title: '3. الإبلاغ والحظر وسلامة المحتوى',
                    body:
                        'يتيح التطبيق لجميع المستخدمين الإبلاغ عن أي إعلان مخالف أو حظر أي مستخدم مباشرة من صفحة الإعلان أو المحادثة، وتقوم الإدارة بمراجعة البلاغات وإزالة المحتوى المخالف فوراً.',
                  ),
                  const _PolicySection(
                    title: '4. تعديل أو حذف حسابك',
                    body:
                        'يمكنك تعديل اسمك أو تغيير رقم هاتفك أو حذف حسابك وجميع إعلاناتك ومحادثاتك نهائياً وفوراً من داخل التطبيق عبر: حسابي ← الإعدادات والخصوصية ← حذف الحساب نهائياً.',
                  ),
                  const _PolicySection(
                    title: '5. التواصل والدعم الفني',
                    body:
                        'لأي استفسار أو طلب يتعلق بالخصوصية أو الدعم الفني، يمكنك مراسلتنا عبر البريد الإلكتروني:\n${AppConfig.supportEmail}',
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'جميع الحقوق محفوظة © ShopyTadz',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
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

class _PolicySection extends StatelessWidget {
  final String title;
  final String body;
  const _PolicySection({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(height: 1.7, fontSize: 13.8),
          ),
        ],
      ),
    );
  }
}
