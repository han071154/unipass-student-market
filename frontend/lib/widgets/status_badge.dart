import 'package:flutter/material.dart';
import '../config/app_theme.dart';

/// Badge trạng thái sản phẩm, đơn hàng và báo cáo theo bảng màu Mint Campus
class StatusBadge extends StatelessWidget {
  final String code;
  final bool isOrder;
  final bool isReport;
  final String? prefix;

  const StatusBadge({
    super.key,
    required this.code,
    this.isOrder = false,
    this.isReport = false,
    this.prefix,
  });

  static ({String label, Color bg, Color fg}) resolve(
    String code, {
    bool isOrder = false,
    bool isReport = false,
  }) {
    if (isReport) {
      switch (code) {
        case 'pending':
          return (
            label: 'Chờ xử lý',
            bg: AppTheme.statusWarningBg,
            fg: AppTheme.statusWarningFg,
          );
        case 'dismissed':
          return (
            label: 'Đã bỏ qua',
            bg: AppTheme.statusMutedBg,
            fg: AppTheme.statusMutedFg,
          );
        case 'removed':
          return (
            label: 'Đã gỡ bài',
            bg: AppTheme.statusDangerBg,
            fg: AppTheme.statusDangerFg,
          );
        case 'ban_recommended':
          return (
            label: 'Chờ Admin duyệt khóa',
            bg: AppTheme.statusDangerBg,
            fg: AppTheme.statusDangerFg,
          );
        case 'ban_approved':
          return (
            label: 'Đã khóa tài khoản',
            bg: AppTheme.statusDangerBg,
            fg: AppTheme.statusDangerFg,
          );
        case 'ban_rejected':
          return (
            label: 'Admin bác bỏ',
            bg: AppTheme.statusMutedBg,
            fg: AppTheme.statusMutedFg,
          );
      }
    }

    if (isOrder) {
      switch (code) {
        case 'pending_payment':
          return (
            label: 'Chờ thanh toán',
            bg: AppTheme.statusWarningBg,
            fg: AppTheme.statusWarningFg,
          );
        case 'paid_escrow':
          return (
            label: 'Sàn đang giữ hộ',
            bg: AppTheme.statusSuccessBg,
            fg: AppTheme.statusSuccessFg,
          );
        case 'waiting_payout':
          return (
            label: 'Chờ giải ngân',
            bg: AppTheme.statusWarningBg,
            fg: AppTheme.statusWarningFg,
          );
        case 'disputed':
          return (
            label: 'Đang khiếu nại',
            bg: AppTheme.statusDangerBg,
            fg: AppTheme.statusDangerFg,
          );
        case 'confirmed':
        case 'pending':
          return (
            label: 'Đang giao dịch',
            bg: AppTheme.statusWarningBg,
            fg: AppTheme.statusWarningFg,
          );
        case 'completed':
          return (
            label: 'Hoàn thành',
            bg: AppTheme.statusSuccessBg,
            fg: AppTheme.statusSuccessFg,
          );
        case 'cancelled':
          return (
            label: 'Đã hủy',
            bg: AppTheme.statusDangerBg,
            fg: AppTheme.statusDangerFg,
          );
      }
    }

    switch (code) {
      case 'pending_approval':
        return (
          label: 'Chờ kiểm duyệt',
          bg: AppTheme.statusWarningBg,
          fg: AppTheme.statusWarningFg,
        );
      case 'available':
        return (
          label: 'Đang bán',
          bg: AppTheme.statusSuccessBg,
          fg: AppTheme.statusSuccessFg,
        );
      case 'reserved':
        return (
          label: 'Đang giao dịch',
          bg: AppTheme.statusWarningBg,
          fg: AppTheme.statusWarningFg,
        );
      case 'sold':
        return (
          label: 'Đã bán',
          bg: AppTheme.statusMutedBg,
          fg: AppTheme.statusMutedFg,
        );
      case 'rejected':
        return (
          label: 'Bị từ chối',
          bg: AppTheme.statusDangerBg,
          fg: AppTheme.statusDangerFg,
        );
      case 'removed':
        return (
          label: 'Đã gỡ',
          bg: AppTheme.statusDangerBg,
          fg: AppTheme.statusDangerFg,
        );
      default:
        return (
          label: code,
          bg: AppTheme.statusMutedBg,
          fg: AppTheme.statusMutedFg,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = resolve(code, isOrder: isOrder, isReport: isReport);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: s.bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        prefix != null ? '$prefix: ${s.label}' : s.label,
        style: TextStyle(
          color: s.fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Nhãn vai trò tách riêng khỏi loại tài khoản & xác thực
class RoleBadge extends StatelessWidget {
  final String role;
  const RoleBadge({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    late String label;
    late Color bg;
    late Color fg;
    switch (role) {
      case 'admin':
        label = 'ADMIN';
        bg = AppTheme.mintLight;
        fg = AppTheme.onMint;
        break;
      case 'moderator':
        label = 'MODERATOR';
        bg = AppTheme.statusWarningBg;
        fg = AppTheme.statusWarningFg;
        break;
      default:
        label = 'THÀNH VIÊN';
        bg = AppTheme.statusMutedBg;
        fg = AppTheme.statusMutedFg;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 10.5, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Huy hiệu xác thực theo account_type — KHÔNG gắn "Sinh viên" cho Admin hoặc tài khoản chưa rõ
class AccountBadge extends StatelessWidget {
  final String accountType;
  final bool isVerified;
  final String? role;
  final bool compact;

  const AccountBadge({
    super.key,
    required this.accountType,
    required this.isVerified,
    this.role,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (role == 'admin') return const SizedBox.shrink();
    if (!isVerified && compact) return const SizedBox.shrink();

    late Color bg;
    late Color fg;
    late String label;
    IconData icon = Icons.verified_rounded;

    switch (accountType) {
      case 'alumni':
        bg = AppTheme.statusSuccessBg;
        fg = AppTheme.statusSuccessFg;
        label = isVerified ? 'Cựu SV đã XT' : 'Cựu SV';
        break;
      case 'general':
        bg = AppTheme.statusWarningBg;
        fg = AppTheme.statusWarningFg;
        label = isVerified ? 'Cá nhân xác thực' : 'Người dùng ngoài';
        break;
      default:
        bg = AppTheme.statusSuccessBg;
        fg = AppTheme.statusSuccessFg;
        label = isVerified ? 'SV đã xác thực' : 'Sinh viên';
    }

    if (!isVerified) {
      bg = AppTheme.statusMutedBg;
      fg = AppTheme.statusMutedFg;
      icon = Icons.person_outline_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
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
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
