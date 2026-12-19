import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/status_badge.dart';

class VerifyAccountScreen extends StatefulWidget {
  const VerifyAccountScreen({super.key});

  @override
  State<VerifyAccountScreen> createState() => _VerifyAccountScreenState();
}

class _VerifyAccountScreenState extends State<VerifyAccountScreen> {
  final _picker = ImagePicker();
  late String _accountType;
  late TextEditingController _infoCtrl;
  XFile? _docImage;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final u = context.read<AuthProvider>().user;
    _accountType = u?.accountType ?? 'student';
    _infoCtrl = TextEditingController(
      text: _accountType == 'general' ? (u?.area ?? '') : (u?.university ?? ''),
    );
  }

  @override
  void dispose() {
    _infoCtrl.dispose();
    super.dispose();
  }

  String get _docHint {
    switch (_accountType) {
      case 'alumni':
        return 'Ảnh thẻ SV cũ hoặc bằng tốt nghiệp';
      case 'general':
        return 'Ảnh CCCD (che các số nhạy cảm)';
      default:
        return 'Ảnh thẻ sinh viên còn hạn';
    }
  }

  Future<void> _pickDoc() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file != null) setState(() => _docImage = file);
  }

  Future<void> _submit() async {
    if (_docImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn ảnh giấy tờ xác thực.')),
      );
      return;
    }
    setState(() => _isSubmitting = true);
    final auth = context.read<AuthProvider>();
    final ok = await auth.submitVerification(
      accountType: _accountType,
      institutionOrArea: _infoCtrl.text,
      document: _docImage!,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã gửi hồ sơ xác thực! Vui lòng chờ Cộng tác viên duyệt.'),
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Gửi hồ sơ thất bại')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      appBar: AppBar(title: const Text('Xác thực danh tính (Cấp Tick)')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (user != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Text('Trạng thái hiện tại: ',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      const Spacer(),
                      AccountBadge(
                        accountType: user.accountType,
                        isVerified: user.isVerified,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Chọn đối tượng xác thực',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 10),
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
                          label: const Text('Cá nhân'),
                          selected: _accountType == 'general',
                          selectedColor: const Color(0xFFFEF3C7),
                          onSelected: (_) =>
                              setState(() => _accountType = 'general'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _infoCtrl,
                      decoration: InputDecoration(
                        labelText: _accountType == 'general'
                            ? 'Khu vực sinh sống (Quận/Huyện)'
                            : 'Tên Trường Đại học',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Tải lên: $_docHint',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    InkWell(
                      onTap: _pickDoc,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        height: 160,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppTheme.userPrimary.withValues(alpha: 0.4),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _docImage != null
                            ? FutureBuilder<Uint8List>(
                                future: _docImage!.readAsBytes(),
                                builder: (_, snap) => snap.hasData
                                    ? Image.memory(snap.data!, fit: BoxFit.cover)
                                    : const Center(
                                        child: CircularProgressIndicator()),
                              )
                            : const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.upload_file_rounded,
                                      size: 40, color: AppTheme.userPrimary),
                                  SizedBox(height: 8),
                                  Text('Bấm để chọn ảnh giấy tờ',
                                      style: TextStyle(
                                          color: AppTheme.textSecondary)),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: _isSubmitting ? null : _submit,
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Gửi hồ sơ xác thực'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
