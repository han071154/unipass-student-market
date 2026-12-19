import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../providers/auth_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _studentIdCtrl = TextEditingController();
  final _customLocCtrl = TextEditingController();

  String _accountType = 'student'; // 'student' | 'alumni' | 'general'
  String _selectedUniversity = AppTheme.universities.first;
  String _selectedArea = AppTheme.areas.first;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _phoneCtrl.dispose();
    _studentIdCtrl.dispose();
    _customLocCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final isGeneral = _accountType == 'general';

    final uniValue = isGeneral
        ? null
        : (_selectedUniversity == 'Khác'
            ? _customLocCtrl.text.trim()
            : _selectedUniversity);

    final areaValue = isGeneral
        ? (_selectedArea == 'Khác'
            ? _customLocCtrl.text.trim()
            : _selectedArea)
        : null;

    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      fullName: _nameCtrl.text,
      email: _emailCtrl.text,
      password: _passwordCtrl.text,
      accountType: _accountType,
      studentId: isGeneral ? null : _studentIdCtrl.text,
      university: uniValue,
      area: areaValue,
      phone: _phoneCtrl.text,
    );
    if (ok && mounted) {
      Navigator.of(context).pop();
      if (Navigator.canPop(context)) Navigator.of(context).pop(true);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Đăng ký thất bại')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isGeneral = _accountType == 'general';

    return Scaffold(
      appBar: AppBar(title: const Text('Đăng ký tài khoản')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Bạn là ai?',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Sinh viên'),
                        selected: _accountType == 'student',
                        selectedColor: AppTheme.userSoft,
                        onSelected: (_) =>
                            setState(() => _accountType = 'student'),
                      ),
                      ChoiceChip(
                        label: const Text('Cựu sinh viên'),
                        selected: _accountType == 'alumni',
                        selectedColor: AppTheme.modSoft,
                        onSelected: (_) =>
                            setState(() => _accountType = 'alumni'),
                      ),
                      ChoiceChip(
                        label: const Text('Người dùng phổ thông'),
                        selected: _accountType == 'general',
                        selectedColor: const Color(0xFFFEF3C7),
                        onSelected: (_) =>
                            setState(() => _accountType = 'general'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: 'Họ và tên *'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Vui lòng nhập họ tên'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email *'),
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Email không hợp lệ'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passwordCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Mật khẩu *'),
                    validator: (v) => (v == null || v.length < 6)
                        ? 'Tối thiểu 6 ký tự'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  if (!isGeneral) ...[
                    DropdownButtonFormField<String>(
                      initialValue: _selectedUniversity,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Trường Đại học *',
                        prefixIcon: Icon(Icons.school_outlined),
                      ),
                      items: AppTheme.universities
                          .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedUniversity = v);
                      },
                    ),
                    if (_selectedUniversity == 'Khác') ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _customLocCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nhập tên trường của bạn *',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Vui lòng nhập tên trường'
                            : null,
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _studentIdCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Mã số sinh viên'),
                    ),
                  ] else ...[
                    DropdownButtonFormField<String>(
                      initialValue: _selectedArea,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Khu vực sinh sống (Quận/Huyện) *',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                      items: AppTheme.areas
                          .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedArea = v);
                      },
                    ),
                    if (_selectedArea == 'Khác') ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _customLocCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nhập Quận/Huyện của bạn *',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Vui lòng nhập khu vực'
                            : null,
                      ),
                    ],
                  ],
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration:
                        const InputDecoration(labelText: 'Số điện thoại'),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: auth.isLoading ? null : _submit,
                    child: auth.isLoading
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Tạo tài khoản'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
