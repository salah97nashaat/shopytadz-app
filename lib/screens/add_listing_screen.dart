import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/constants/syria_data.dart';
import '../core/theme/app_theme.dart';
import '../state/app_controller.dart';
import 'auth_screen.dart';

class AddListingScreen extends StatefulWidget {
  final AppController controller;
  final VoidCallback onPublished;

  const AddListingScreen({
    super.key,
    required this.controller,
    required this.onPublished,
  });

  @override
  State<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends State<AddListingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _neighborhoodCtrl = TextEditingController();

  // Dynamic category-specific controllers
  final _spec1Ctrl = TextEditingController();
  final _spec2Ctrl = TextEditingController();
  final _spec3Ctrl = TextEditingController();

  AdCategory _category = AdCategory.realEstate;
  String _governorate = 'دمشق';
  String _condition = itemConditions.first;
  bool _negotiable = false;
  bool _showPhone = true;
  bool _submitting = false;

  final List<({String filename, Uint8List bytes})> _pickedImages = [];
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final userGov = widget.controller.currentUser?.governorate;
    if (userGov != null && syrianGovernorates.contains(userGov)) {
      _governorate = userGov;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _neighborhoodCtrl.dispose();
    _spec1Ctrl.dispose();
    _spec2Ctrl.dispose();
    _spec3Ctrl.dispose();
    super.dispose();
  }

  List<({String label, String hint, TextEditingController ctrl})>
      _specFieldsFor(AdCategory cat) {
    switch (cat) {
      case AdCategory.realEstate:
        return [
          (label: 'نوع العرض', hint: 'للبيع أو للإيجار', ctrl: _spec1Ctrl),
          (label: 'المساحة', hint: 'مثال: 120 م²', ctrl: _spec2Ctrl),
          (label: 'عدد الغرف والطابق', hint: 'مثال: 3 غرف - طابق 2', ctrl: _spec3Ctrl),
        ];
      case AdCategory.cars:
        return [
          (label: 'الماركة والموديل', hint: 'مثال: كيا ريو / هيونداي', ctrl: _spec1Ctrl),
          (label: 'سنة الصنع', hint: 'مثال: 2018', ctrl: _spec2Ctrl),
          (label: 'ناقل الحركة', hint: 'أوتوماتيك أو عادي', ctrl: _spec3Ctrl),
        ];
      case AdCategory.electronics:
        return [
          (label: 'الماركة / السعة', hint: 'مثال: Samsung / 256GB', ctrl: _spec1Ctrl),
          (label: 'الملحقات', hint: 'كرتونة، شاحن، كفالة...', ctrl: _spec2Ctrl),
        ];
      case AdCategory.machinery:
        return [
          (label: 'النوع / الاستطاعة', hint: 'مثال: إنفرتر 5 كيلو / مولدة', ctrl: _spec1Ctrl),
          (label: 'الكفالة / الصيانة', hint: 'اختياري', ctrl: _spec2Ctrl),
        ];
      case AdCategory.tutors:
        return [
          (label: 'المادة', hint: 'مثال: رياضيات، إنكليزي، فيزياء', ctrl: _spec1Ctrl),
          (label: 'المرحلة الدراسية', hint: 'بكالوريا، تاسع، جامعي...', ctrl: _spec2Ctrl),
          (label: 'طريقة التدريس', hint: 'حضوري / أونلاين', ctrl: _spec3Ctrl),
        ];
      case AdCategory.jobs:
        return [
          (label: 'نوع الدوام', hint: 'دوام كامل / جزئي / عن بعد', ctrl: _spec1Ctrl),
          (label: 'الخبرة المطلوبة', hint: 'مثال: سنة على الأقل / بدون خبرة', ctrl: _spec2Ctrl),
        ];
    }
  }

  Future<void> _pickPhotos() async {
    if (_pickedImages.length >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الحد الأقصى 5 صور لكل إعلان لتوفير السرعة')),
      );
      return;
    }
    final files = await _picker.pickMultiImage(
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 72,
    );
    if (files.isEmpty) return;
    final remaining = 5 - _pickedImages.length;
    for (final file in files.take(remaining)) {
      final bytes = await file.readAsBytes();
      _pickedImages.add((filename: file.name, bytes: bytes));
    }
    if (mounted) setState(() {});
  }

  Future<void> _submit() async {
    if (!widget.controller.isLoggedIn) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AuthScreen(controller: widget.controller),
        ),
      );
      if (!widget.controller.isLoggedIn) return;
    }

    if (!_formKey.currentState!.validate()) return;

    final priceDigits = arabicToAsciiDigits(_priceCtrl.text)
        .replaceAll(RegExp(r'[^0-9]'), '');
    final priceSyp = int.tryParse(priceDigits) ?? 0;

    final specs = <String, String>{};
    for (final field in _specFieldsFor(_category)) {
      if (field.ctrl.text.trim().isNotEmpty) {
        specs[field.label] = field.ctrl.text.trim();
      }
    }

    setState(() => _submitting = true);
    try {
      await widget.controller.publishListing(
        title: _titleCtrl.text,
        description: _descCtrl.text,
        category: _category,
        priceSyp: priceSyp,
        negotiable: _negotiable,
        governorate: _governorate,
        neighborhood: _neighborhoodCtrl.text,
        condition:
            (_category == AdCategory.jobs || _category == AdCategory.tutors)
                ? ''
                : _condition,
        specs: specs,
        showPhone: _showPhone,
        images: List.of(_pickedImages),
      );
      if (!mounted) return;
      _titleCtrl.clear();
      _descCtrl.clear();
      _priceCtrl.clear();
      _neighborhoodCtrl.clear();
      _spec1Ctrl.clear();
      _spec2Ctrl.clear();
      _spec3Ctrl.clear();
      _pickedImages.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم نشر إعلانك بنجاح!')),
      );
      widget.onPublished();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final theme = Theme.of(context);

    if (!c.isLoggedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('إضافة إعلان جديد')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.add_business_rounded,
                    size: 38,
                    color: AppTheme.primary,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'سجّل دخولك برقم هاتفك لنشر إعلانك',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  'التسجيل مجاني وسريع جداً برقم هاتفك واسمك فقط.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AuthScreen(controller: c),
                      ),
                    );
                  },
                  child: const Text('تسجيل الدخول / إنشاء حساب'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final specFields = _specFieldsFor(_category);

    return Scaffold(
      appBar: AppBar(title: const Text('إضافة إعلان جديد')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            // Photos Picker
            const Text(
              'صور الإعلان (حتى 5 صور)',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 100,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  InkWell(
                    onTap: _pickPhotos,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 96,
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppTheme.primary.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo_rounded,
                            color: AppTheme.primary,
                            size: 28,
                          ),
                          SizedBox(height: 4),
                          Text(
                            'إضافة صور',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ..._pickedImages.asMap().entries.map((entry) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.memory(
                              entry.value.bytes,
                              width: 96,
                              height: 100,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 4,
                            left: 4,
                            child: InkWell(
                              onTap: () => setState(
                                () => _pickedImages.removeAt(entry.key),
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),

            const SizedBox(height: 16),
            DropdownButtonFormField<AdCategory>(
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: 'القسم',
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: AdCategory.values
                  .map(
                    (cat) => DropdownMenuItem(
                      value: cat,
                      child: Row(
                        children: [
                          Icon(cat.icon, size: 18, color: cat.color),
                          const SizedBox(width: 8),
                          Text(cat.label),
                        ],
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) {
                  setState(() {
                    _category = v;
                    _spec1Ctrl.clear();
                    _spec2Ctrl.clear();
                    _spec3Ctrl.clear();
                  });
                }
              },
            ),

            const SizedBox(height: 12),
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'عنوان الإعلان *',
                hintText: 'مثال: شقة للبيع في المزة / كيا ريو 2018...',
              ),
              validator: (v) =>
                  (v == null || v.trim().length < 4) ? 'أدخل عنواناً واضحاً' : null,
            ),

            const SizedBox(height: 12),
            TextFormField(
              controller: _priceCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsSeparatorInputFormatter()],
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(
                labelText: _category == AdCategory.jobs
                    ? 'الراتب الشهري بالليرة السورية (اختياري)'
                    : 'السعر بالليرة السورية (ل.س)',
                hintText: 'مثال: 1,500,000',
                suffixText: 'ل.س',
              ),
            ),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _negotiable,
              title: const Text('السعر قابل للتفاوض'),
              onChanged: (v) => setState(() => _negotiable = v),
            ),

            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _governorate,
                    decoration: const InputDecoration(labelText: 'المحافظة'),
                    items: syrianGovernorates
                        .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _governorate = v);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _neighborhoodCtrl,
                    decoration: const InputDecoration(
                      labelText: 'المنطقة / الحي',
                      hintText: 'مثال: المزة، الفرقان...',
                    ),
                  ),
                ),
              ],
            ),

            if (_category != AdCategory.jobs &&
                _category != AdCategory.tutors) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _condition,
                decoration: const InputDecoration(labelText: 'الحالة'),
                items: itemConditions
                    .map((x) => DropdownMenuItem(value: x, child: Text(x)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _condition = v);
                },
              ),
            ],

            // Smart category-specific specs
            const SizedBox(height: 16),
            Text(
              'تفاصيل ${_category.label} (اختياري)',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            const SizedBox(height: 8),
            ...specFields.map(
              (f) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextFormField(
                  controller: f.ctrl,
                  decoration: InputDecoration(
                    labelText: f.label,
                    hintText: f.hint,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 4),
            TextFormField(
              controller: _descCtrl,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'وصف الإعلان *',
                hintText: 'اكتب تفاصيل واضحة عن المنتج أو الخدمة...',
                alignLabelWithHint: true,
              ),
              validator: (v) =>
                  (v == null || v.trim().length < 8) ? 'أدخل وصفاً واضحاً' : null,
            ),

            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _showPhone,
              title: const Text('إظهار رقمي للاتصال والواتساب'),
              subtitle: const Text(
                'عند إيقافه يتم التواصل عبر الدردشة داخل التطبيق فقط',
                style: TextStyle(fontSize: 12),
              ),
              onChanged: (v) => setState(() => _showPhone = v),
            ),

            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.publish_rounded),
              label: Text(_submitting ? 'جاري النشر...' : 'نشر الإعلان الآن'),
            ),
          ],
        ),
      ),
    );
  }
}
