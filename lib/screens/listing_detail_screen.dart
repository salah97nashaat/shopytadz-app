import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/config/app_config.dart';
import '../core/constants/syria_data.dart';
import '../core/theme/app_theme.dart';
import '../models/models.dart';
import '../state/app_controller.dart';
import 'auth_screen.dart';
import 'chat_room_screen.dart';

class ListingDetailScreen extends StatefulWidget {
  final AppController controller;
  final AdListing listing;

  const ListingDetailScreen({
    super.key,
    required this.controller,
    required this.listing,
  });

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen> {
  late AdListing _ad;
  int _photoIndex = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _ad = widget.listing;
    widget.controller.repo.incrementViews(_ad.id);
  }

  bool get _isOwner =>
      widget.controller.currentUser != null &&
      widget.controller.currentUser!.id == _ad.sellerId;

  bool get _isAdmin => widget.controller.currentUser?.isAdmin == true;

  Future<bool> _ensureLoggedIn() async {
    if (widget.controller.isLoggedIn) return true;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AuthScreen(controller: widget.controller),
      ),
    );
    return widget.controller.isLoggedIn;
  }

  Future<void> _openChat() async {
    if (!await _ensureLoggedIn()) return;
    if (_isOwner) return;
    setState(() => _busy = true);
    try {
      final conv = await widget.controller.startChatForListing(_ad);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatRoomScreen(
            controller: widget.controller,
            conversation: conv,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _callSeller() async {
    final uri = Uri(scheme: 'tel', path: _ad.sellerPhone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _whatsappSeller() async {
    final digits = _ad.sellerPhone.replaceAll(RegExp(r'[^0-9]'), '');
    final msg = Uri.encodeComponent(
      'مرحباً، أستفسر عن إعلانك في تطبيق ShopyTadz: ${_ad.title}',
    );
    final uri = Uri.parse('https://wa.me/$digits?text=$msg');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _shareListing() async {
    final url = AppConfig.listingShareUrl(_ad.id);
    final price = formatSyp(_ad.priceSyp, negotiable: _ad.negotiable);
    final location = _ad.neighborhood.isNotEmpty
        ? '${_ad.governorate} - ${_ad.neighborhood}'
        : _ad.governorate;
    final text = '${_ad.title}\n'
        '💰 السعر: $price\n'
        '📍 الموقع: $location\n\n'
        'شاهد تفاصيل الإعلان على ShopyTadz:\n$url';
    final box = context.findRenderObject() as RenderBox?;
    await Share.share(
      text,
      subject: _ad.title,
      sharePositionOrigin:
          box != null ? box.localToGlobal(Offset.zero) & box.size : null,
    );
  }

  Future<void> _showReportDialog() async {
    if (!await _ensureLoggedIn()) return;
    if (!mounted) return;
    var selectedReason = reportReasons.first;
    final detailsCtrl = TextEditingController();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('الإبلاغ عن الإعلان'),
          content: SingleChildScrollView(
            child: RadioGroup<String>(
              groupValue: selectedReason,
              onChanged: (v) {
                if (v != null) setDialogState(() => selectedReason = v);
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ...reportReasons.map(
                    (r) => RadioListTile<String>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: r,
                      title: Text(r),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: detailsCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'تفاصيل إضافية (اختياري)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(100, 42),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('إرسال البلاغ'),
            ),
          ],
        ),
      ),
    );

    if (submitted == true) {
      await widget.controller.reportContent(
        listingId: _ad.id,
        reportedUserId: _ad.sellerId,
        reason: selectedReason,
        details: detailsCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم استلام البلاغ وسيتم مراجعته من الإدارة.'),
        ),
      );
    }
  }

  Future<void> _confirmBlockSeller() async {
    if (!await _ensureLoggedIn()) return;
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حظر المستخدم'),
        content: Text(
          'هل تريد حظر "${_ad.sellerName}"؟ لن تظهر لك إعلاناته أو محادثاته بعد الآن.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              minimumSize: const Size(90, 42),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حظر'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.controller.blockUser(_ad.sellerId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حظر المستخدم بنجاح.')),
      );
      Navigator.pop(context);
    }
  }

  Future<void> _editPriceDialog() async {
    final initialFormatted = _ad.priceSyp > 0
        ? ThousandsSeparatorInputFormatter()
            .formatEditUpdate(
              TextEditingValue.empty,
              TextEditingValue(text: '${_ad.priceSyp}'),
            )
            .text
        : '';
    final ctrl = TextEditingController(text: initialFormatted);
    final newPrice = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل السعر (ل.س)'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          inputFormatters: [ThousandsSeparatorInputFormatter()],
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(
            hintText: 'مثال: 1,500,000',
            suffixText: 'ل.س',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(90, 42)),
            onPressed: () {
              final cleaned =
                  arabicToAsciiDigits(ctrl.text).replaceAll(RegExp(r'[^0-9]'), '');
              Navigator.pop(ctx, int.tryParse(cleaned) ?? 0);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (newPrice != null) {
      await widget.controller.updateListingPrice(_ad.id, newPrice);
      setState(() => _ad = _ad.copyWith(priceSyp: newPrice));
    }
  }

  Future<void> _toggleSold() async {
    final markSold = !_ad.isSold;
    await widget.controller.markListingSold(_ad.id, sold: markSold);
    setState(() => _ad = _ad.copyWith(status: markSold ? 'sold' : 'active'));
  }

  Future<void> _adminFeatureDialog() async {
    final days = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('تمييز / تثبيت الإعلان (إدارة)'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 7),
            child: const ListTile(
              dense: true,
              leading: Icon(Icons.star_rounded, color: Colors.amber),
              title: Text('تمييز لمدة 7 أيام'),
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 14),
            child: const ListTile(
              dense: true,
              leading: Icon(Icons.star_rounded, color: Colors.amber),
              title: Text('تمييز لمدة 14 يوماً'),
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, 30),
            child: const ListTile(
              dense: true,
              leading: Icon(Icons.star_rounded, color: Colors.amber),
              title: Text('تمييز لمدة 30 يوماً'),
            ),
          ),
          if (_ad.isActivelyFeatured)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, 0),
              child: const ListTile(
                dense: true,
                leading: Icon(Icons.star_outline_rounded, color: Colors.red),
                title: Text('إلغاء التمييز'),
              ),
            ),
        ],
      ),
    );
    if (days == null) return;
    final enable = days > 0;
    final until = enable ? DateTime.now().add(Duration(days: days)) : null;
    await widget.controller.setListingFeatured(
      _ad.id,
      featured: enable,
      until: until,
    );
    if (!mounted) return;
    setState(() {
      _ad = _ad.copyWith(
        isFeatured: enable,
        featuredUntil: until,
        clearFeaturedUntil: !enable,
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          enable ? 'تم تثبيت الإعلان كمميز لمدة $days يوماً!' : 'تم إلغاء التمييز.',
        ),
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الإعلان'),
        content: const Text('هل أنت متأكد من حذف هذا الإعلان نهائياً؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              minimumSize: const Size(90, 42),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.controller.deleteListing(_ad.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final fav = widget.controller.isFavorite(_ad.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(_ad.category.label),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_rounded),
            tooltip: 'مشاركة الإعلان',
            onPressed: _shareListing,
          ),
          IconButton(
            icon: Icon(
              fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: fav ? Colors.redAccent : null,
            ),
            onPressed: () async {
              if (!await _ensureLoggedIn()) return;
              await widget.controller.toggleFavorite(_ad.id);
              setState(() {});
            },
          ),
          if (!_isOwner || _isAdmin)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'report') _showReportDialog();
                if (value == 'block') _confirmBlockSeller();
                if (value == 'admin_feature') _adminFeatureDialog();
                if (value == 'admin_delete') _confirmDelete();
              },
              itemBuilder: (_) => [
                if (!_isOwner) ...[
                  const PopupMenuItem(
                    value: 'report',
                    child: Row(
                      children: [
                        Icon(Icons.flag_outlined, size: 20, color: Colors.orange),
                        SizedBox(width: 8),
                        Text('الإبلاغ عن الإعلان'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'block',
                    child: Row(
                      children: [
                        Icon(Icons.block_rounded, size: 20, color: Colors.red),
                        SizedBox(width: 8),
                        Text('حظر البائع'),
                      ],
                    ),
                  ),
                ],
                if (_isAdmin) ...[
                  const PopupMenuItem(
                    value: 'admin_feature',
                    child: Row(
                      children: [
                        Icon(Icons.star_rounded, size: 20, color: Colors.amber),
                        SizedBox(width: 8),
                        Text('تمييز / تثبيت الإعلان (إدارة)'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'admin_delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_forever_rounded,
                            size: 20, color: Colors.red),
                        SizedBox(width: 8),
                        Text('حذف الإعلان (إدارة)'),
                      ],
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 100),
        children: [
          // Photo carousel
          SizedBox(
            height: 260,
            child: _ad.imageUrls.isNotEmpty
                ? Stack(
                    children: [
                      PageView.builder(
                        itemCount: _ad.imageUrls.length,
                        onPageChanged: (i) => setState(() => _photoIndex = i),
                        itemBuilder: (_, i) => CachedNetworkImage(
                          imageUrl: _ad.imageUrls[i],
                          fit: BoxFit.cover,
                          width: double.infinity,
                        ),
                      ),
                      if (_ad.imageUrls.length > 1)
                        Positioned(
                          bottom: 12,
                          left: 0,
                          right: 0,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              _ad.imageUrls.length,
                              (i) => Container(
                                margin: const EdgeInsets.symmetric(horizontal: 3),
                                width: _photoIndex == i ? 20 : 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: _photoIndex == i
                                      ? AppTheme.primary
                                      : Colors.white.withValues(alpha: 0.7),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  )
                : Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          _ad.category.color
                              .withValues(alpha: isDark ? 0.35 : 0.16),
                          _ad.category.color
                              .withValues(alpha: isDark ? 0.12 : 0.04),
                        ],
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _ad.category.icon,
                          size: 68,
                          color: _ad.category.color,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _ad.category.label,
                          style: TextStyle(
                            color: _ad.category.color,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_ad.isSold)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.sell_rounded, color: Colors.red.shade700),
                        const SizedBox(width: 8),
                        Text(
                          'تم بيع هذا الإعلان من قبل البائع',
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),

                // Price & Title
                Text(
                  formatSyp(_ad.priceSyp, negotiable: _ad.negotiable),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppTheme.accent : AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _ad.title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),

                // Meta strip
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    _MetaChip(
                      icon: Icons.location_on_outlined,
                      label: _ad.neighborhood.isNotEmpty
                          ? '${_ad.governorate} - ${_ad.neighborhood}'
                          : _ad.governorate,
                    ),
                    _MetaChip(
                      icon: Icons.access_time_rounded,
                      label: formatRelativeArabicTime(_ad.createdAt),
                    ),
                    _MetaChip(
                      icon: Icons.visibility_outlined,
                      label: '${_ad.viewsCount} مشاهدة',
                    ),
                  ],
                ),

                // Smart Specs
                if (_ad.specs.isNotEmpty || _ad.condition.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Text(
                    'المواصفات',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          if (_ad.condition.isNotEmpty)
                            _SpecRow(label: 'الحالة', value: _ad.condition),
                          ..._ad.specs.entries.map(
                            (e) => _SpecRow(label: e.key, value: e.value),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                // Description
                const SizedBox(height: 18),
                const Text(
                  'الوصف',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      _ad.description,
                      style: const TextStyle(fontSize: 14.5, height: 1.6),
                    ),
                  ),
                ),

                // Seller Card
                const SizedBox(height: 18),
                const Text(
                  'المُعلِن',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppTheme.primary.withValues(alpha: 0.14),
                      child: const Icon(
                        Icons.person_rounded,
                        color: AppTheme.primary,
                      ),
                    ),
                    title: Text(
                      _ad.sellerName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      _ad.showPhone && _ad.sellerPhone.isNotEmpty
                          ? '${_ad.governorate} • ${formatSyrianPhoneDisplay(_ad.sellerPhone)}'
                          : _ad.governorate,
                    ),
                  ),
                ),

                // Owner Management Controls
                if (_isOwner) ...[
                  const SizedBox(height: 18),
                  const Text(
                    'إدارة إعلانك',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _editPriceDialog,
                          icon: const Icon(Icons.edit_rounded, size: 18),
                          label: const Text('تعديل السعر'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _toggleSold,
                          icon: Icon(
                            _ad.isSold
                                ? Icons.refresh_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 18,
                          ),
                          label: Text(_ad.isSold ? 'إعادة تفعيل' : 'تم البيع'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.red.shade700,
                      ),
                      onPressed: _confirmDelete,
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('حذف الإعلان نهائياً'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _isOwner
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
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
                      flex: 3,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 50),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          textStyle: const TextStyle(
                            fontFamily: 'IBMPlexSansArabic',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: _busy ? null : _openChat,
                        icon: const Icon(Icons.chat_bubble_outline_rounded,
                            size: 18),
                        label: const Text(
                          'محادثة',
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                    if (_ad.showPhone && _ad.sellerPhone.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 50),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            foregroundColor: const Color(0xFF16A34A),
                            side: const BorderSide(color: Color(0xFF16A34A)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            textStyle: const TextStyle(
                              fontFamily: 'IBMPlexSansArabic',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onPressed: _whatsappSeller,
                          icon: const Icon(Icons.message_rounded, size: 17),
                          label: const Text(
                            'واتساب',
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        style: IconButton.styleFrom(
                          minimumSize: const Size(50, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _callSeller,
                        icon: const Icon(Icons.call_rounded, size: 21),
                        tooltip: 'اتصال',
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: muted),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 12.5, color: muted)),
      ],
    );
  }
}

class _SpecRow extends StatelessWidget {
  final String label;
  final String value;
  const _SpecRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 13.5,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
          ),
        ],
      ),
    );
  }
}
