import 'package:flutter/material.dart';
import '../core/constants/syria_data.dart';
import '../core/theme/app_theme.dart';
import '../state/app_controller.dart';

class AuthScreen extends StatefulWidget {
  final AppController controller;
  const AuthScreen({super.key, required this.controller});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _isRegister = true;
  bool _obscure = true;
  bool _loading = false;
  String _governorate = 'دمشق';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      if (_isRegister) {
        await widget.controller.register(
          fullName: _nameCtrl.text,
          phone: _phoneCtrl.text,
          password: _passwordCtrl.text,
          governorate: _governorate,
        );
      } else {
        await widget.controller.login(
          phone: _phoneCtrl.text,
          password: _passwordCtrl.text,
        );
      }
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDemo = widget.controller.isDemoMode;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isRegister ? 'إنشاء حساب جديد' : 'تسجيل الدخول'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'assets/images/logo.png',
                      width: 78,
                      height: 78,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  _isRegister
                      ? 'انضم إلى ShopyTadz'
                      : 'مرحباً بعودتك إلى ShopyTadz',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'سجّل برقم هاتفك واسمك فقط بكل سهولة وسرعة.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),

                // Toggle Sign In / Register
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: true,
                      label: Text('حساب جديد'),
                      icon: Icon(Icons.person_add_alt_1_rounded, size: 18),
                    ),
                    ButtonSegment(
                      value: false,
                      label: Text('لدي حساب'),
                      icon: Icon(Icons.login_rounded, size: 18),
                    ),
                  ],
                  selected: {_isRegister},
                  onSelectionChanged: (s) =>
                      setState(() => _isRegister = s.first),
                ),
                const SizedBox(height: 20),

                if (_isRegister) ...[
                  TextFormField(
                    controller: _nameCtrl,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'الاسم الكامل *',
                      hintText: 'مثال: أحمد العلي',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                    validator: (v) => (v == null || v.trim().length < 2)
                        ? 'يرجى إدخال اسمك الكامل'
                        : null,
                  ),
                  const SizedBox(height: 12),
                ],

                // Phone Input (+963 without leading zero)
                TextFormField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [SyrianPhoneInputFormatter()],
                  textDirection: TextDirection.ltr,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'رقم الهاتف (بدون صفر) *',
                    hintText: '9XX XXX XXX',
                    helperText: 'أدخل 9 أرقام تبدأ بـ 9 بدون الصفر الأول',
                    prefixIcon: Icon(Icons.phone_android_rounded),
                    suffixText: '+963',
                  ),
                  validator: (v) {
                    if (v == null || normalizeSyrianPhone(v) == null) {
                      return 'أدخل 9 أرقام تبدأ بـ 9 بدون صفر (مثال: 944123456)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),

                // Password / 6-digit PIN
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: 'كلمة المرور (أو رمز من 6 أرقام) *',
                    helperText: 'لحماية حسابك وإعلاناتك ومحادثاتك',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  validator: (v) => (v == null || v.length < 6)
                      ? 'يجب أن تكون 6 أحرف أو أرقام على الأقل'
                      : null,
                ),

                if (_isRegister) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _governorate,
                    decoration: const InputDecoration(
                      labelText: 'المحافظة',
                      prefixIcon: Icon(Icons.location_city_rounded),
                    ),
                    items: syrianGovernorates
                        .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _governorate = v);
                    },
                  ),
                ],

                const SizedBox(height: 22),
                FilledButton(
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(_isRegister ? 'إنشاء الحساب' : 'دخول'),
                ),

                if (isDemo && !_isRegister) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'حساب تجريبي جاهز للمعاينة:\nالرقم: 0999000111   |   كلمة المرور: Demo1234',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
