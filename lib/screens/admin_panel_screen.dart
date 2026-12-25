import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../core/constants/syria_data.dart';
import '../core/theme/app_theme.dart';
import '../state/app_controller.dart';

class AdminPanelScreen extends StatefulWidget {
  final AppController controller;
  const AdminPanelScreen({super.key, required this.controller});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  final _waCtrl = TextEditingController();
  bool _savingWa = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _waCtrl.text = widget.controller.supportWhatsapp;
    widget.controller.refreshBanners();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _waCtrl.dispose();
    super.dispose();
  }

  Future<void> _openAddBannerSheet() async {
    final titleCtrl = TextEditingController();
    final linkCtrl = TextEditingController();
    int durationDays = 30; // 0 = open / no expiry
    Uint8List? pickedBytes;
    bool saving = false;
    final picker = ImagePicker();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              6,
              18,
              MediaQuery.of(ctx).viewInsets.bottom + 18,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'إضافة بانر إعلاني جديد',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () async {
                      final file = await picker.pickImage(
                        source: ImageSource.gallery,
                        maxWidth: 1400,
                        maxHeight: 900,
                        imageQuality: 78,
                      );
                      if (file != null) {
                        final bytes = await file.readAsBytes();
                        setSheetState(() => pickedBytes = bytes);
                      }
                    },
                    child: Container(
                      height: 145,
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppTheme.primary.withValues(alpha: 0.35),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: pickedBytes != null
                          ? Image.memory(pickedBytes!, fit: BoxFit.cover)
                          : const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_photo_alternate_outlined,
                                  size: 36,
                                  color: AppTheme.primary,
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'اضغط لاختيار صورة البانر (عرضي)',
                                  style: TextStyle(
                                    color: AppTheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'عنوان البانر (اختياري)',
                      hintText: 'مثال: عروض شركة النور للعقارات',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: linkCtrl,
                    decoration: const InputDecoration(
                      labelText: 'رابط عند الضغط (واتساب أو موقع — اختياري)',
                      hintText: 'https://wa.me/9639... أو https://...',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: durationDays,
                    decoration: const InputDecoration(
                      labelText: 'مدة العرض (يختفي تلقائياً بعد انتهائها)',
                    ),
                    items: const [
                      DropdownMenuItem(value: 7, child: Text('أسبوع (7 أيام)')),
                      DropdownMenuItem(value: 14, child: Text('أسبوعان (14 يوماً)')),
                      DropdownMenuItem(value: 30, child: Text('شهر (30 يوماً)')),
                      DropdownMenuItem(value: 0, child: Text('مفتوح بدون تاريخ انتهاء')),
                    ],
                    onChanged: (v) {
                      if (v != null) setSheetState(() => durationDays = v);
                    },
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: saving
                        ? null
                        : () async {
                            if (pickedBytes == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('يرجى اختيار صورة البانر أولاً'),
                                ),
                              );
                              return;
                            }
                            setSheetState(() => saving = true);
                            try {
                              final exp = durationDays > 0
                                  ? DateTime.now()
                                      .add(Duration(days: durationDays))
                                  : null;
                              await widget.controller.createBanner(
                                title: titleCtrl.text,
                                actionUrl: linkCtrl.text,
                                imageBytes: pickedBytes!,
                                expiresAt: exp,
                              );
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                            } catch (e) {
                              setSheetState(() => saving = false);
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('تعذر إضافة البانر: $e')),
                              );
                            }
                          },
                    icon: const Icon(Icons.publish_rounded),
                    label: Text(saving ? 'جاري النشر...' : 'نشر البانر الآن'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _saveSupportWhatsapp() async {
    final text = _waCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _savingWa = true);
    try {
      await widget.controller.updateSupportWhatsapp(text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تحديث رقم واتساب الإدارة بنجاح!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر الحفظ: $e')),
      );
    } finally {
      if (mounted) setState(() => _savingWa = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final banners = c.allBanners;
        final reports = c.pendingReports;

        return Scaffold(
          appBar: AppBar(
            title: const Text('لوحة الإدارة والتحكم'),
            bottom: TabBar(
              controller: _tabCtrl,
              tabs: [
                Tab(text: 'البانرات (${banners.length})'),
                Tab(text: 'البلاغات (${reports.length})'),
                const Tab(text: 'الدعم'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabCtrl,
            children: [
              // TAB 1: Banners Management
              Scaffold(
                floatingActionButton: FloatingActionButton.extended(
                  onPressed: _openAddBannerSheet,
                  icon: const Icon(Icons.add_photo_alternate_rounded),
                  label: const Text('إضافة بانر'),
                ),
                body: banners.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(28),
                          child: Text(
                            'لا توجد بانرات حالياً.\nاضغط "إضافة بانر" لعرض بانر في الشاشة الرئيسية، وعند إيقافه أو انتهاء مدته يختفي تلقائياً.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
                        itemCount: banners.length,
                        itemBuilder: (_, idx) {
                          final b = banners[idx];
                          final statusText = b.isExpired
                              ? 'منتهي'
                              : (b.isActive ? 'نشط' : 'متوقف');
                          final statusColor = b.isExpired
                              ? Colors.red
                              : (b.isActive ? AppTheme.primary : Colors.orange);
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (b.imageUrl.isNotEmpty)
                                  CachedNetworkImage(
                                    imageUrl: b.imageUrl,
                                    height: 135,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              b.title.isEmpty
                                                  ? 'بانر إعلاني'
                                                  : b.title,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Row(
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: statusColor
                                                        .withValues(alpha: 0.14),
                                                    borderRadius:
                                                        BorderRadius.circular(8),
                                                  ),
                                                  child: Text(
                                                    statusText,
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: statusColor,
                                                    ),
                                                  ),
                                                ),
                                                if (b.expiresAt != null) ...[
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    'ينتهي: ${DateFormat('yyyy/MM/dd', 'en_US').format(b.expiresAt!)}',
                                                    style: const TextStyle(
                                                      fontSize: 11.5,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      Switch(
                                        value: b.isActive,
                                        onChanged: (v) =>
                                            c.toggleBannerActive(b.id, v),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: Colors.red,
                                        ),
                                        onPressed: () => c.deleteBanner(b.id),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),

              // TAB 2: Pending Reports
              reports.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            size: 52,
                            color: AppTheme.primary,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'لا توجد بلاغات معلّقة حالياً',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: reports.length,
                      itemBuilder: (_, idx) {
                        final r = reports[idx];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: const Icon(
                              Icons.flag_rounded,
                              color: Colors.orange,
                            ),
                            title: Text(
                              r.reason,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              r.details.isNotEmpty
                                  ? '${r.details}\n${formatRelativeArabicTime(r.createdAt)}'
                                  : formatRelativeArabicTime(r.createdAt),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (r.listingId != null)
                                  IconButton(
                                    tooltip: 'حذف الإعلان',
                                    icon: const Icon(
                                      Icons.delete_forever_rounded,
                                      color: Colors.red,
                                    ),
                                    onPressed: () async {
                                      await c.deleteListing(r.listingId!);
                                      await c.resolveReport(r.id, 'resolved');
                                    },
                                  ),
                                IconButton(
                                  tooltip: 'إغلاق البلاغ',
                                  icon: const Icon(
                                    Icons.check_circle_outline_rounded,
                                    color: AppTheme.primary,
                                  ),
                                  onPressed: () =>
                                      c.resolveReport(r.id, 'dismissed'),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

              // TAB 3: Support WhatsApp Settings
              ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'رقم واتساب الإدارة / الدعم',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'هذا الرقم يُفتح مباشرة عندما يضغط أي مستخدم على "تواصل مع الإدارة / الدعم" في الإعدادات.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _waCtrl,
                            keyboardType: TextInputType.phone,
                            textDirection: TextDirection.ltr,
                            decoration: const InputDecoration(
                              labelText: 'رقم الواتساب مع رمز الدولة',
                              hintText: '+963999189637',
                              prefixIcon: Icon(Icons.message_rounded),
                            ),
                          ),
                          const SizedBox(height: 14),
                          FilledButton.icon(
                            onPressed: _savingWa ? null : _saveSupportWhatsapp,
                            icon: const Icon(Icons.save_rounded),
                            label: Text(_savingWa ? 'جاري الحفظ...' : 'حفظ الرقم'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Card(
                    child: ListTile(
                      leading: Icon(Icons.star_rounded, color: Colors.amber),
                      title: Text(
                        'تثبيت / تمييز أي إعلان',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        'لتمييز أي إعلان ورفعه لأعلى القائمة، افتح الإعلان واضغط القائمة (⋮) بالأعلى ثم "تمييز / تثبيت الإعلان (إدارة)".',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
