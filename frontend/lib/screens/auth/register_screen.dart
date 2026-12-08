import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const List<String> _universities = [
    'ĐH Bách Khoa TP.HCM',
    'ĐH Khoa học Tự nhiên',
    'ĐH Công nghệ Thông tin (UIT)',
    'ĐH Kinh tế TP.HCM (UEH)',
    'ĐH Sư phạm Kỹ thuật',
    'ĐH Bách Khoa Hà Nội',
    'ĐH Quốc gia Hà Nội',
    'ĐH FPT',
    'Khác',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _studentIdCtrl = TextEditingController();
  final _customUniCtrl = TextEditingController();

  String _selectedUniversity = _universities.first;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _studentIdCtrl.dispose();
    _customUniCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final universityValue = _selectedUniversity == 'Khác'
        ? _customUniCtrl.text.trim()
        : _selectedUniversity;

    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      fullName: _nameCtrl.text,
      email: _emailCtrl.text,
      password: _passwordCtrl.text,
      studentId: _studentIdCtrl.text,
      university: universityValue,
    );
    if (ok && mounted) {
      Navigator.of(context).pop();
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Đăng ký thất bại')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Đăng ký tài khoản')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Họ và tên *'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Vui lòng nhập họ tên' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email sinh viên *'),
                validator: (v) =>
                    (v == null || !v.contains('@')) ? 'Email không hợp lệ' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _passwordCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Mật khẩu *'),
                validator: (v) =>
                    (v == null || v.length < 6) ? 'Tối thiểu 6 ký tự' : null,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _selectedUniversity,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Trường Đại học *',
                  prefixIcon: Icon(Icons.account_balance_outlined),
                ),
                items: _universities
                    .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedUniversity = v);
                },
              ),
              if (_selectedUniversity == 'Khác') ...[
                const SizedBox(height: 14),
                TextFormField(
                  controller: _customUniCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nhập tên trường của bạn *',
                  ),
                  validator: (v) => (_selectedUniversity == 'Khác' &&
                          (v == null || v.trim().isEmpty))
                      ? 'Vui lòng nhập tên trường'
                      : null,
                ),
              ],
              const SizedBox(height: 14),
              TextFormField(
                controller: _studentIdCtrl,
                decoration: const InputDecoration(labelText: 'Mã số sinh viên'),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: auth.isLoading ? null : _submit,
                child: auth.isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Tạo tài khoản'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
