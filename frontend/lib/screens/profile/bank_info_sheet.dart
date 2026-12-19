import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../providers/auth_provider.dart';

/// Modal Bottom Sheet chuẩn Fresh Campus — bo góc 24px, Dropdown ngân hàng, 2 nút ngang hàng
Future<void> showBankInfoSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).brightness == Brightness.dark
        ? AppTheme.surfaceDark
        : Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _BankInfoSheetContent(),
  );
}

class _BankInfoSheetContent extends StatefulWidget {
  const _BankInfoSheetContent();

  @override
  State<_BankInfoSheetContent> createState() => _BankInfoSheetContentState();
}

class _BankInfoSheetContentState extends State<_BankInfoSheetContent> {
  final _formKey = GlobalKey<FormState>();
  late String _selectedBank;
  late TextEditingController _accNumCtrl;
  late TextEditingController _accNameCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    final currentBank = user?.bankName ?? '';
    _selectedBank = AppTheme.banks.contains(currentBank)
        ? currentBank
        : AppTheme.banks.first;
    _accNumCtrl = TextEditingController(text: user?.bankAccountNumber ?? '');
    _accNameCtrl = TextEditingController(text: user?.bankAccountName ?? '');
  }

  @override
  void dispose() {
    _accNumCtrl.dispose();
    _accNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final auth = context.read<AuthProvider>();
    final ok = await auth.updateBankInfo(
      bankName: _selectedBank,
      accountNumber: _accNumCtrl.text,
      accountName: _accNameCtrl.text,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã lưu tài khoản nhận tiền!')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.error ?? 'Lỗi lưu STK')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Tài khoản ngân hàng nhận tiền',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            const Text(
              'Admin sẽ chuyển khoản 95% giá trị đơn PayOS về tài khoản này sau khi người mua xác nhận nhận hàng.',
              style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _selectedBank,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Ngân hàng / Ví',
                prefixIcon: Icon(Icons.account_balance_rounded),
              ),
              items: AppTheme.banks
                  .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedBank = v);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _accNumCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Số tài khoản *',
                prefixIcon: Icon(Icons.credit_card_rounded),
              ),
              validator: (v) =>
                  (v == null || v.trim().length < 6) ? 'Số tài khoản không hợp lệ' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _accNameCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Tên chủ tài khoản (không dấu) *',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Vui lòng nhập tên chủ TK' : null,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isSaving ? null : () => Navigator.pop(context),
                    child: const Text('Hủy'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.userPrimary,
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Lưu STK'),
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
