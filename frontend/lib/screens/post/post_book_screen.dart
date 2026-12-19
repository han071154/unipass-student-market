import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/textbook_provider.dart';
import '../../services/textbook_service.dart';

class PostBookScreen extends StatefulWidget {
  const PostBookScreen({super.key});

  @override
  State<PostBookScreen> createState() => _PostBookScreenState();
}

class _PostBookScreenState extends State<PostBookScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = TextbookService();
  final _picker = ImagePicker();

  final _titleCtrl = TextEditingController();
  final _subjectCtrl = TextEditingController();
  final _facultyCtrl = TextEditingController();
  final _universityCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _origPriceCtrl = TextEditingController();
  final _exchangeTargetCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();

  String _category = 'textbook';
  String _listingType = 'sell'; // 'sell' | 'exchange'
  int _conditionPercent = 85;
  final List<XFile> _images = [];
  bool _isSubmitting = false;
  bool _isLoadingAi = false;

  @override
  void initState() {
    super.initState();
    final userUni = context.read<AuthProvider>().user?.university;
    if (userUni != null && userUni.isNotEmpty) {
      _universityCtrl.text = userUni;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subjectCtrl.dispose();
    _facultyCtrl.dispose();
    _universityCtrl.dispose();
    _priceCtrl.dispose();
    _origPriceCtrl.dispose();
    _exchangeTargetCtrl.dispose();
    _descCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFromGallery() async {
    if (_images.length >= 4) return;
    final picked = await _picker.pickMultiImage(imageQuality: 80);
    if (picked.isNotEmpty) {
      setState(() {
        final remaining = 4 - _images.length;
        _images.addAll(picked.take(remaining));
      });
    }
  }

  Future<void> _pickFromCamera() async {
    if (_images.length >= 4) return;
    final photo = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
    );
    if (photo != null) {
      setState(() => _images.add(photo));
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Chọn từ thư viện (tối đa 4 ảnh)'),
              onTap: () {
                Navigator.pop(ctx);
                _pickFromGallery();
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Chụp ảnh trực tiếp'),
              onTap: () {
                Navigator.pop(ctx);
                _pickFromCamera();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _askAiSuggestion() async {
    if (_titleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hãy nhập tiêu đề trước khi nhờ AI gợi ý.')),
      );
      return;
    }

    setState(() => _isLoadingAi = true);
    try {
      final res = await _service.getAiSuggestion(
        title: _titleCtrl.text.trim(),
        subject: _subjectCtrl.text.trim(),
        originalPrice: int.tryParse(_origPriceCtrl.text),
        conditionPercent: _conditionPercent,
        category: _category,
      );
      if (_listingType == 'sell' && res['suggested_price'] != null) {
        _priceCtrl.text = res['suggested_price'].toString();
      }
      if (res['suggested_description'] != null) {
        _descCtrl.text = res['suggested_description'].toString();
      }
      if (mounted && res['tips'] != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Mẹo AI: ${res['tips']}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('AI gợi ý thất bại: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingAi = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    try {
      await _service.createTextbook(
        title: _titleCtrl.text.trim(),
        subject: _subjectCtrl.text.trim(),
        faculty: _facultyCtrl.text.trim(),
        university: _universityCtrl.text.trim(),
        category: _category,
        listingType: _listingType,
        exchangeTarget: _listingType == 'exchange'
            ? _exchangeTargetCtrl.text.trim()
            : null,
        conditionPercent: _conditionPercent,
        conditionLabel: _conditionPercent >= 90 ? 'Như mới' : 'Khá tốt',
        price: _listingType == 'exchange'
            ? 0
            : int.parse(_priceCtrl.text.trim()),
        originalPrice: int.tryParse(_origPriceCtrl.text.trim()),
        description: _descCtrl.text.trim(),
        campusLocation: _locationCtrl.text.trim(),
        images: _images,
      );

      if (!mounted) return;
      context.read<TextbookProvider>().loadTextbooks();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đăng bài lên chợ thành công!')),
      );
      _formKey.currentState!.reset();
      _titleCtrl.clear();
      _priceCtrl.clear();
      _exchangeTargetCtrl.clear();
      _descCtrl.clear();
      setState(() => _images.clear());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi đăng bài: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Đăng bán / Trao đổi')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Khung chọn tối đa 4 ảnh
              SizedBox(
                height: 92,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    if (_images.length < 4)
                      InkWell(
                        onTap: _showImageSourceSheet,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: 92,
                          margin: const EdgeInsets.only(right: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF2FF),
                            border: Border.all(
                              color: const Color(0xFF6366F1),
                              width: 1.5,
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.add_a_photo_rounded,
                                color: Color(0xFF4F46E5),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_images.length}/4 ảnh',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF4F46E5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ..._images.asMap().entries.map((entry) {
                      return Stack(
                        children: [
                          Container(
                            width: 90,
                            height: 90,
                            margin: const EdgeInsets.only(right: 10),
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: Colors.grey.shade200,
                            ),
                            child: FutureBuilder<Uint8List>(
                              future: entry.value.readAsBytes(),
                              builder: (_, snap) => snap.hasData
                                  ? Image.memory(snap.data!, fit: BoxFit.cover)
                                  : const SizedBox(),
                            ),
                          ),
                          Positioned(
                            top: 2,
                            right: 12,
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _images.removeAt(entry.key)),
                              child: const CircleAvatar(
                                radius: 11,
                                backgroundColor: Colors.black54,
                                child: Icon(Icons.close,
                                    size: 14, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _titleCtrl,
                decoration:
                    const InputDecoration(labelText: 'Tiêu đề sản phẩm *'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tiêu đề' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Danh mục'),
                items: const [
                  DropdownMenuItem(value: 'textbook', child: Text('Giáo trình')),
                  DropdownMenuItem(value: 'dorm', child: Text('Đồ trọ')),
                  DropdownMenuItem(value: 'electronics', child: Text('Điện tử')),
                  DropdownMenuItem(
                      value: 'stationery', child: Text('Dụng cụ học tập')),
                  DropdownMenuItem(value: 'other', child: Text('Khác')),
                ],
                onChanged: (v) => setState(() => _category = v ?? 'textbook'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _universityCtrl,
                      decoration: const InputDecoration(labelText: 'Trường'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _facultyCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Khoa / Môn'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Text('Tình trạng: '),
                  Expanded(
                    child: Slider(
                      value: _conditionPercent.toDouble(),
                      min: 50,
                      max: 100,
                      divisions: 10,
                      label: '$_conditionPercent%',
                      onChanged: (v) =>
                          setState(() => _conditionPercent = v.round()),
                    ),
                  ),
                  Text('$_conditionPercent%'),
                ],
              ),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'sell', label: Text('Bán (Nhập giá)')),
                  ButtonSegment(
                      value: 'exchange', label: Text('Trao đổi (Đổi đồ)')),
                ],
                selected: {_listingType},
                onSelectionChanged: (s) =>
                    setState(() => _listingType = s.first),
              ),
              const SizedBox(height: 12),
              if (_listingType == 'sell')
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _origPriceCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Giá bìa (tuỳ chọn)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Giá bán (VNĐ) *'),
                        validator: (v) => (_listingType == 'sell' &&
                                int.tryParse(v ?? '') == null)
                            ? 'Nhập giá hợp lệ'
                            : null,
                      ),
                    ),
                  ],
                )
              else
                TextFormField(
                  controller: _exchangeTargetCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Món bạn muốn đổi lấy *',
                    hintText: 'VD: Giáo trình Xác suất thống kê, đèn bàn...',
                  ),
                  validator: (v) => (_listingType == 'exchange' &&
                          (v == null || v.trim().isEmpty))
                      ? 'Nhập món muốn trao đổi'
                      : null,
                ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _isLoadingAi ? null : _askAiSuggestion,
                icon: const Icon(Icons.auto_awesome),
                label: Text(
                  _isLoadingAi
                      ? 'Đang hỏi Gemini AI...'
                      : 'AI Gợi ý giá & mô tả',
                ),
              ),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Mô tả chi tiết'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _locationCtrl,
                decoration: const InputDecoration(
                  labelText: 'Địa điểm hẹn gặp (VD: Thư viện, Cổng B)',
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                child: _isSubmitting
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Đăng bài ngay'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
