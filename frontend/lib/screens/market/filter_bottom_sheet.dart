import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/textbook_provider.dart';

class FilterBottomSheet extends StatefulWidget {
  const FilterBottomSheet({super.key});

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  String? _category;
  String _sort = 'newest';
  int _minCondition = 50;
  final _universityCtrl = TextEditingController();
  final _minPriceCtrl = TextEditingController();
  final _maxPriceCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final p = context.read<TextbookProvider>();
    _category = p.category;
    _sort = p.sort;
    _minCondition = p.minCondition ?? 50;
    _universityCtrl.text = p.university ?? '';
    _minPriceCtrl.text = p.minPrice?.toString() ?? '';
    _maxPriceCtrl.text = p.maxPrice?.toString() ?? '';
  }

  @override
  void dispose() {
    _universityCtrl.dispose();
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
      'stationery': 'Dụng cụ học tập',
      'other': 'Khác',
    };

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Bộ lọc sản phẩm',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: categories.entries.map((entry) {
                return ChoiceChip(
                  label: Text(entry.value),
                  selected: _category == entry.key,
                  onSelected: (_) => setState(() => _category = entry.key),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _universityCtrl,
              decoration: const InputDecoration(
                labelText: 'Trường Đại học',
                hintText: 'VD: ĐH Bách Khoa, UEH...',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minPriceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Giá từ (VNĐ)'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _maxPriceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Đến (VNĐ)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Text('Tình trạng tối thiểu: '),
                Expanded(
                  child: Slider(
                    value: _minCondition.toDouble(),
                    min: 50,
                    max: 100,
                    divisions: 10,
                    label: '$_minCondition%',
                    onChanged: (v) => setState(() => _minCondition = v.round()),
                  ),
                ),
                Text('$_minCondition%'),
              ],
            ),
            const SizedBox(height: 8),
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
            const SizedBox(height: 20),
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
                            university: _universityCtrl.text.trim().isEmpty
                                ? null
                                : _universityCtrl.text.trim(),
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
