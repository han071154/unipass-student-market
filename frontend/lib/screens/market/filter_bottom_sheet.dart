import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../providers/textbook_provider.dart';

class FilterBottomSheet extends StatefulWidget {
  const FilterBottomSheet({super.key});

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  String? _category;
  String? _accountType;
  bool _verifiedOnly = false;
  String _sort = 'newest';
  int _minCondition = 50;
  final _universityCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _minPriceCtrl = TextEditingController();
  final _maxPriceCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final p = context.read<TextbookProvider>();
    _category = p.category;
    _accountType = p.accountType;
    _verifiedOnly = p.verifiedOnly;
    _sort = p.sort;
    _minCondition = p.minCondition ?? 50;
    _universityCtrl.text = p.university ?? '';
    _areaCtrl.text = p.area ?? '';
    _minPriceCtrl.text = p.minPrice?.toString() ?? '';
    _maxPriceCtrl.text = p.maxPrice?.toString() ?? '';
  }

  @override
  void dispose() {
    _universityCtrl.dispose();
    _areaCtrl.dispose();
    _minPriceCtrl.dispose();
    _maxPriceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = {
      null: 'Tất cả',
      'textbook': 'Giáo trình',
      'dorm': 'Đồ trọ',
      'electronics': 'Điện tử',
      'stationery': 'Dụng cụ',
      'other': 'Khác',
    };

    final accountTypes = {
      null: 'Tất cả người bán',
      'student': 'Sinh viên',
      'alumni': 'Cựu SV',
      'general': 'Người dùng ngoài',
    };

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Bộ lọc nâng cao',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            const Text('Danh mục',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: categories.entries.map((e) {
                return ChoiceChip(
                  label: Text(e.value),
                  selected: _category == e.key,
                  selectedColor: AppTheme.userSoft,
                  onSelected: (_) => setState(() => _category = e.key),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            const Text('Đối tượng người bán',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: accountTypes.entries.map((e) {
                return ChoiceChip(
                  label: Text(e.value),
                  selected: _accountType == e.key,
                  selectedColor: AppTheme.userSoft,
                  onSelected: (_) => setState(() => _accountType = e.key),
                );
              }).toList(),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Chỉ xem tài khoản đã xác thực',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              value: _verifiedOnly,
              activeThumbColor: AppTheme.userPrimary,
              onChanged: (v) => setState(() => _verifiedOnly = v),
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _universityCtrl,
                    decoration: const InputDecoration(labelText: 'Trường ĐH'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _areaCtrl,
                    decoration: const InputDecoration(labelText: 'Quận / Khu vực'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minPriceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Giá từ (đ)'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _maxPriceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Đến (đ)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text('Độ mới tối thiểu:',
                    style: TextStyle(fontSize: 13.5)),
                Expanded(
                  child: Slider(
                    value: _minCondition.toDouble(),
                    min: 50,
                    max: 100,
                    divisions: 10,
                    activeColor: AppTheme.userPrimary,
                    label: '$_minCondition%',
                    onChanged: (v) => setState(() => _minCondition = v.round()),
                  ),
                ),
                Text('$_minCondition%',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
            DropdownButtonFormField<String>(
              initialValue: _sort,
              decoration: const InputDecoration(labelText: 'Sắp xếp theo'),
              items: const [
                DropdownMenuItem(value: 'newest', child: Text('Mới nhất')),
                DropdownMenuItem(value: 'price_asc', child: Text('Giá thấp nhất')),
                DropdownMenuItem(value: 'price_desc', child: Text('Giá cao nhất')),
              ],
              onChanged: (v) => setState(() => _sort = v ?? 'newest'),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      context.read<TextbookProvider>().clearFilters();
                      Navigator.pop(context);
                    },
                    child: const Text('Đặt lại'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      context.read<TextbookProvider>().applyFilters(
                            category: _category,
                            accountType: _accountType,
                            verifiedOnly: _verifiedOnly,
                            university: _universityCtrl.text.trim().isEmpty
                                ? null
                                : _universityCtrl.text.trim(),
                            area: _areaCtrl.text.trim().isEmpty
                                ? null
                                : _areaCtrl.text.trim(),
                            minPrice: int.tryParse(_minPriceCtrl.text),
                            maxPrice: int.tryParse(_maxPriceCtrl.text),
                            minCondition:
                                _minCondition > 50 ? _minCondition : null,
                            sort: _sort,
                          );
                      Navigator.pop(context);
                    },
                    child: const Text('Áp dụng'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
