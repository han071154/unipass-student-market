import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../providers/auth_provider.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _uniCtrl;
  late TextEditingController _areaCtrl;
  late TextEditingController _studentIdCtrl;
  late String _accountType;
  XFile? _pickedAvatar;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final u = context.read<AuthProvider>().user;
    _nameCtrl = TextEditingController(text: u?.fullName ?? '');
    _phoneCtrl = TextEditingController(text: u?.phone ?? '');
    _uniCtrl = TextEditingController(text: u?.university ?? '');
    _areaCtrl = TextEditingController(text: u?.area ?? '');
    _studentIdCtrl = TextEditingController(text: u?.studentId ?? '');
    _accountType = u?.accountType ?? 'student';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _uniCtrl.dispose();
    _areaCtrl.dispose();
    _studentIdCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );
    if (file != null) setState(() => _pickedAvatar = file);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final auth = context.read<AuthProvider>();
    final ok = await auth.updateProfile(
      fullName: _nameCtrl.text,
      accountType: _accountType,
      university: _uniCtrl.text,
      area: _areaCtrl.text,
      phone: _phoneCtrl.text,
      studentId: _studentIdCtrl.text,
      avatar: _pickedAvatar,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã cập nhật hồ sơ cá nhân!')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Lỗi cập nhật hồ sơ')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final isGeneral = _accountType == 'general';

    return Scaffold(
      appBar: AppBar(title: const Text('Chỉnh sửa hồ sơ')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Stack(
                      children: [
                        FutureBuilder<Uint8List>(
                          future: _pickedAvatar != null
                              ? _pickedAvatar!.readAsBytes()
                              : null,
                          builder: (_, snap) {
                            ImageProvider? bgImage;
                            if (snap.hasData) {
                              bgImage = MemoryImage(snap.data!);
                            } else if (user?.avatarUrl != null &&
                                user!.avatarUrl!.isNotEmpty) {
                              bgImage = NetworkImage(user.avatarUrl!);
                            }
                            return CircleAvatar(
                              radius: 42,
                              backgroundColor: const Color(0xFFD1FAE5),
                              backgroundImage: bgImage,
                              child: bgImage == null
                                  ? const Icon(Icons.person,
                                      size: 42, color: Color(0xFF065F46))
                                  : null,
                            );
                          },
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: InkWell(
                            onTap: _pickAvatar,
                            child: const CircleAvatar(
                              radius: 15,
                              backgroundColor: AppTheme.userPrimary,
                              child: Icon(Icons.camera_alt_rounded,
                                  size: 16, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text('Loại tài khoản',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Sinh viên'),
                        selected: _accountType == 'student',
                        selectedColor: AppTheme.userSoft,
                        onSelected: (_) =>
                            setState(() => _accountType = 'student'),
                      ),
                      ChoiceChip(
                        label: const Text('Cựu SV'),
                        selected: _accountType == 'alumni',
                        selectedColor: AppTheme.modSoft,
                        onSelected: (_) =>
                            setState(() => _accountType = 'alumni'),
                      ),
                      ChoiceChip(
                        label: const Text('Người ngoài'),
                        selected: _accountType == 'general',
                        selectedColor: const Color(0xFFFEF3C7),
                        onSelected: (_) =>
                            setState(() => _accountType = 'general'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: 'Họ và tên *'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Vui lòng nhập họ tên'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  if (!isGeneral) ...[
                    TextFormField(
                      controller: _uniCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Trường Đại học',
                        prefixIcon: Icon(Icons.school_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _studentIdCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Mã số sinh viên'),
                    ),
                  ] else
                    TextFormField(
                      controller: _areaCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Khu vực sinh sống (Quận/Huyện)',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                    ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Số điện thoại',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _save,
                    child: _isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Lưu thay đổi'),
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
