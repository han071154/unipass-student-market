import 'package:flutter/material.dart';

/// Badge trạng thái sản phẩm & đơn hàng — 100% tiếng Việt thống nhất
class StatusBadge extends StatelessWidget {
  final String code;
  final bool isOrder;

  const StatusBadge({
    super.key,
    required this.code,
    this.isOrder = false,
  });

  static ({String label, Color bg, Color fg}) resolve(
    String code, {
    bool isOrder = false,
  }) {
    if (isOrder) {
      switch (code) {
        case 'pending_payment':
          return (
            label: 'Chờ thanh toán',
            bg: const Color(0xFFFEF3C7),
            fg: const Color(0xFFB45309),
          );
        case 'paid_escrow':
          return (
            label: 'Sàn đang giữ hộ',
            bg: const Color(0xFFE0F2FE),
            fg: const Color(0xFF0369A1),
          );
        case 'waiting_payout':
          return (
            label: 'Chờ giải ngân',
            bg: const Color(0xFFEDE9FE),
            fg: const Color(0xFF6D28D9),
          );
        case 'confirmed':
        case 'pending':
          return (
            label: 'Đang giao dịch',
            bg: const Color(0xFFFEF3C7),
            fg: const Color(0xFFB45309),
          );
        case 'completed':
          return (
            label: 'Hoàn thành',
            bg: const Color(0xFFDCFCE7),
            fg: const Color(0xFF15803D),
          );
        case 'cancelled':
          return (
            label: 'Đã hủy',
            bg: const Color(0xFFFEE2E2),
            fg: const Color(0xFFB91C1C),
          );
      }
    }

    switch (code) {
      case 'pending_approval':
        return (
          label: 'Chờ kiểm duyệt',
          bg: const Color(0xFFE0F2FE),
          fg: const Color(0xFF0369A1),
        );
      case 'available':
        return (
          label: 'Đang bán',
          bg: const Color(0xFFDCFCE7),
          fg: const Color(0xFF15803D),
        );
      case 'reserved':
        return (
          label: 'Đang giao dịch',
          bg: const Color(0xFFFEF3C7),
          fg: const Color(0xFFB45309),
        );
      case 'sold':
        return (
          label: 'Đã bán',
          bg: const Color(0xFFF1F5F9),
          fg: const Color(0xFF475569),
        );
      case 'rejected':
        return (
          label: 'Bị từ chối',
          bg: const Color(0xFFFEE2E2),
          fg: const Color(0xFFB91C1C),
        );
      case 'removed':
        return (
          label: 'Đã gỡ',
          bg: const Color(0xFFFEE2E2),
          fg: const Color(0xFF991B1B),
        );
      default:
        return (
          label: code,
          bg: const Color(0xFFF1F5F9),
          fg: const Color(0xFF475569),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = resolve(code, isOrder: isOrder);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: s.bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        s.label,
        style: TextStyle(
          color: s.fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Huy hiệu xác thực theo account_type: student / alumni / general
class AccountBadge extends StatelessWidget {
  final String accountType;
  final bool isVerified;
  final bool compact;

  const AccountBadge({
    super.key,
    required this.accountType,
    required this.isVerified,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (!isVerified && compact) return const SizedBox.shrink();

    late Color bg;
    late Color fg;
    late String label;
    IconData icon = Icons.verified_rounded;

    switch (accountType) {
      case 'alumni':
        bg = const Color(0xFFE0F2FE);
        fg = const Color(0xFF0284C7);
        label = isVerified ? 'Cựu SV' : 'Cựu SV (chưa XT)';
        break;
      case 'general':
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        label = isVerified ? 'Cá nhân xác thực' : 'Người dùng ngoài';
        break;
      default:
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF15803D);
        label = isVerified ? 'SV Đã xác thực' : 'Sinh viên';
    }

    if (!isVerified) {
      bg = const Color(0xFFF1F5F9);
      fg = const Color(0xFF64748B);
      icon = Icons.person_outline_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          if (!compact) ...[
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: fg,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
