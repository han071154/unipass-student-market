import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/app_theme.dart';
import 'config/supabase_config.dart';
import 'providers/auth_provider.dart';
import 'providers/textbook_provider.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/chat/chat_list_screen.dart';
import 'screens/market/market_home_screen.dart';
import 'screens/post/post_book_screen.dart';
import 'screens/profile/my_books_screen.dart';
import 'screens/profile/my_orders_screen.dart';
import 'screens/profile/user_rating_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.supabaseUrl,
      publishableKey: SupabaseConfig.supabaseAnonKey,
    );
  }

  runApp(const UniPassApp());
}

class UniPassApp extends StatelessWidget {
  const UniPassApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..tryAutoLogin()),
        ChangeNotifierProvider(create: (_) => TextbookProvider()),
      ],
      child: MaterialApp(
        title: 'UniPass Market',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const _RootRouter(),
      ),
    );
  }
}

class _RootRouter extends StatelessWidget {
  const _RootRouter();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.isAuthenticated && auth.user?.role == 'admin') {
      return const AdminDashboardScreen();
    }
    return const _MainShell();
  }
}

class _LoginRequiredPrompt extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _LoginRequiredPrompt({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: const BoxDecoration(
                  color: Color(0xFFEEF2FF),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 52, color: AppTheme.primaryColor),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600, height: 1.4),
              ),
              const SizedBox(height: 22),
              ElevatedButton.icon(
                icon: const Icon(Icons.login_rounded),
                label: const Text('Đăng nhập / Đăng ký ngay'),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MainShell extends StatefulWidget {
  const _MainShell();

  @override
  State<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<_MainShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = context.watch<AuthProvider>().isAuthenticated;

    final pages = [
      const MarketHomeScreen(),
      isAuthenticated
          ? const PostBookScreen()
          : const _LoginRequiredPrompt(
              icon: Icons.add_photo_alternate_rounded,
              title: 'Đăng bán / Trao đổi',
              subtitle:
                  'Vui lòng đăng nhập tài khoản sinh viên để đăng bài bán hoặc trao đổi giáo trình.',
            ),
      isAuthenticated
          ? const ChatListScreen()
          : const _LoginRequiredPrompt(
              icon: Icons.chat_bubble_rounded,
              title: 'Tin nhắn',
              subtitle:
                  'Vui lòng đăng nhập để nhắn tin trực tiếp với người bán và hẹn gặp giao dịch.',
            ),
      const _ProfileMenuScreen(),
    ];

    return Scaffold(
      body: pages[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'Chợ',
          ),
          NavigationDestination(
            icon: Icon(Icons.add_box_outlined),
            selectedIcon: Icon(Icons.add_box),
            label: 'Đăng bài',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Chat',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Cá nhân',
          ),
        ],
      ),
    );
  }
}

class _ProfileMenuScreen extends StatelessWidget {
  const _ProfileMenuScreen();

  Future<void> _showBankInfoDialog(BuildContext context, AuthProvider auth) async {
    final user = auth.user;
    final bankCtrl = TextEditingController(text: user?.bankName ?? '');
    final accNumCtrl =
        TextEditingController(text: user?.bankAccountNumber ?? '');
    final accNameCtrl =
        TextEditingController(text: user?.bankAccountName ?? '');

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tài khoản nhận tiền (PayOS)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Admin sẽ chuyển khoản 95% giá trị đơn hàng (sau 5% phí sàn) vào STK này khi người mua xác nhận đã nhận sách.',
                style: TextStyle(fontSize: 12.5, color: Colors.black54),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bankCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tên ngân hàng (VD: MB, VCB, BIDV)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: accNumCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Số tài khoản'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: accNameCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration:
                    const InputDecoration(labelText: 'Tên chủ tài khoản'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đóng'),
          ),
          ElevatedButton(
            onPressed: () async {
              final ok = await auth.updateBankInfo(
                bankName: bankCtrl.text,
                bankAccountNumber: accNumCtrl.text,
                bankAccountName: accNameCtrl.text,
              );
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? 'Đã lưu thông tin ngân hàng!'
                          : (auth.error ?? 'Lưu thất bại'),
                    ),
                  ),
                );
              }
            },
            child: const Text('Lưu STK'),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.of(context).padding.top + 20,
              20,
              24,
            ),
            decoration: const BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(28),
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: Colors.white.withValues(alpha: 0.25),
                  backgroundImage: (user?.avatarUrl != null &&
                          user!.avatarUrl!.isNotEmpty)
                      ? NetworkImage(user.avatarUrl!)
                      : null,
                  child: (user?.avatarUrl == null ||
                          user!.avatarUrl!.isEmpty)
                      ? const Icon(
                          Icons.person_rounded,
                          size: 34,
                          color: Colors.white,
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.fullName ?? 'Sinh viên',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        user?.email ?? '',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 13,
                        ),
                      ),
                      if (user?.university != null &&
                          user!.university!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            user.university!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: !auth.isAuthenticated
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Bạn đang duyệt chợ với tư cách Khách',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Đăng nhập để đăng bài, nhắn tin, theo dõi đơn hàng và xem đánh giá uy tín.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey.shade600),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.login_rounded),
                          label: const Text('Đăng nhập / Đăng ký'),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const LoginScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildMenuTile(
                        icon: Icons.menu_book_rounded,
                        color: AppTheme.primaryColor,
                        title: 'Bài đăng của tôi',
                        subtitle: 'Quản lý tin đang bán và đã bán',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const MyBooksScreen()),
                        ),
                      ),
                      _buildMenuTile(
                        icon: Icons.receipt_long_rounded,
                        color: AppTheme.secondaryColor,
                        title: 'Đơn hàng của tôi',
                        subtitle: 'Theo dõi đơn mua, QR PayOS & xác nhận',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const MyOrdersScreen()),
                        ),
                      ),
                      _buildMenuTile(
                        icon: Icons.account_balance_rounded,
                        color: Colors.indigo,
                        title: 'Tài khoản ngân hàng nhận tiền',
                        subtitle: (user != null && user.hasBankInfo)
                            ? '${user.bankName} • ${user.bankAccountNumber}'
                            : 'Thêm STK để Admin giải ngân đơn PayOS',
                        onTap: () => _showBankInfoDialog(context, auth),
                      ),
                      if (user != null)
                        _buildMenuTile(
                          icon: Icons.star_rounded,
                          color: AppTheme.accentAmber,
                          title: 'Độ uy tín & đánh giá',
                          subtitle:
                              '${user.ratingAvg.toStringAsFixed(1)}/5 sao (${user.ratingCount} đánh giá)',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => UserRatingScreen(userId: user.id),
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Card(
                        child: ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color:
                                  AppTheme.accentRose.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.logout_rounded,
                              color: AppTheme.accentRose,
                            ),
                          ),
                          title: const Text(
                            'Đăng xuất',
                            style: TextStyle(
                              color: AppTheme.accentRose,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onTap: () => auth.logout(),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
