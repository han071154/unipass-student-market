import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/app_theme.dart';
import 'config/supabase_config.dart';
import 'providers/auth_provider.dart';
import 'providers/textbook_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/admin/admin_dashboard_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/chat/chat_list_screen.dart';
import 'screens/market/market_home_screen.dart';
import 'screens/moderator/moderator_dashboard_screen.dart';
import 'screens/post/post_book_screen.dart';
import 'screens/profile/bank_info_sheet.dart';
import 'screens/profile/edit_profile_screen.dart';
import 'screens/profile/favorites_screen.dart';
import 'screens/profile/my_books_screen.dart';
import 'screens/profile/my_orders_screen.dart';
import 'screens/profile/user_rating_screen.dart';
import 'screens/profile/verify_account_screen.dart';
import 'widgets/status_badge.dart';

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
        ChangeNotifierProvider(create: (_) => ThemeProvider()..load()),
        ChangeNotifierProvider(create: (_) => AuthProvider()..tryAutoLogin()),
        ChangeNotifierProvider(create: (_) => TextbookProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProv, _) {
          return MaterialApp(
            title: 'UniPass Market',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.buildTheme(
              seed: AppTheme.userPrimary,
              brightness: Brightness.light,
            ),
            darkTheme: AppTheme.buildTheme(
              seed: AppTheme.userPrimary,
              brightness: Brightness.dark,
            ),
            themeMode: themeProv.themeMode,
            home: const _RootRouter(),
          );
        },
      ),
    );
  }
}

class _RootRouter extends StatelessWidget {
  const _RootRouter();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.isAuthenticated) {
      final role = auth.user?.role;
      if (role == 'admin') return const AdminDashboardScreen();
      if (role == 'moderator') return const ModeratorDashboardScreen();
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
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: AppTheme.userSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 46, color: AppTheme.userPrimary),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(color: AppTheme.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 20),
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
                  'Vui lòng đăng nhập để đăng bán đồ cũ hoặc trao đổi giáo trình.',
            ),
      isAuthenticated
          ? ChatListScreen(
              onGoMarket: () => setState(() => _currentIndex = 0),
            )
          : const _LoginRequiredPrompt(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'Tin nhắn',
              subtitle:
                  'Vui lòng đăng nhập để nhắn tin trực tiếp và hẹn gặp giao dịch.',
            ),
      const _ProfileMenuScreen(),
    ];

    return Scaffold(
      body: pages[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.borderDark
                  : AppTheme.borderLight,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (i) => setState(() => _currentIndex = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront_rounded),
              label: 'Chợ',
            ),
            NavigationDestination(
              icon: Icon(Icons.add_box_outlined),
              selectedIcon: Icon(Icons.add_box_rounded),
              label: 'Đăng bài',
            ),
            NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline_rounded),
              selectedIcon: Icon(Icons.chat_bubble_rounded),
              label: 'Chat',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Cá nhân',
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileMenuScreen extends StatelessWidget {
  const _ProfileMenuScreen();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final themeProv = context.watch<ThemeProvider>();
    final user = auth.user;

    return Scaffold(
      appBar: AppBar(title: const Text('Cá nhân')),
      body: !auth.isAuthenticated
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircleAvatar(
                      radius: 36,
                      backgroundColor: Color(0xFFD1FAE5),
                      child: Icon(Icons.person_rounded,
                          size: 38, color: Color(0xFF065F46)),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Bạn đang duyệt chợ với tư cách Khách',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Đăng nhập để đăng bài, chat, quản lý đơn hàng và xác thực tài khoản.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.login_rounded),
                      label: const Text('Đăng nhập / Đăng ký'),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const LoginScreen()),
                        );
                      },
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Profile Card đồng bộ tông Emerald
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: const Color(0xFFD1FAE5),
                          backgroundImage: (user?.avatarUrl != null &&
                                  user!.avatarUrl!.isNotEmpty)
                              ? NetworkImage(user.avatarUrl!)
                              : null,
                          child: (user?.avatarUrl == null ||
                                  user!.avatarUrl!.isEmpty)
                              ? Text(
                                  (user?.fullName.isNotEmpty == true)
                                      ? user!.fullName[0].toUpperCase()
                                      : 'U',
                                  style: const TextStyle(
                                    color: Color(0xFF065F46),
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.fullName ?? 'Thành viên',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user?.displayLocation ?? '',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              if (user != null)
                                AccountBadge(
                                  accountType: user.accountType,
                                  isVerified: user.isVerified,
                                  role: user.role,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Khối 1: Hoạt động mua bán
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.menu_book_outlined,
                            color: AppTheme.userPrimary),
                        title: const Text('Tin tôi đăng'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const MyBooksScreen()),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.receipt_long_outlined,
                            color: AppTheme.modPrimary),
                        title: const Text('Đơn hàng của tôi'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const MyOrdersScreen()),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.favorite_border_rounded,
                            color: AppTheme.accentRose),
                        title: const Text('Tin đã lưu'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const FavoritesScreen()),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.account_balance_outlined,
                            color: AppTheme.userPrimary),
                        title: const Text('Tài khoản ngân hàng nhận tiền'),
                        subtitle: Text(
                          user?.hasBankInfo == true
                              ? '${user!.bankName} • ${user.bankAccountNumber}'
                              : 'Chưa cập nhật (Cần khi bán PayOS)',
                          style: TextStyle(
                            fontSize: 12,
                            color: user?.hasBankInfo == true
                                ? AppTheme.textSecondary
                                : AppTheme.accentRose,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => showBankInfoSheet(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Khối 2: Tài khoản & Cài đặt
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.edit_outlined),
                        title: const Text('Chỉnh sửa hồ sơ'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const EditProfileScreen()),
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.verified_user_outlined,
                            color: AppTheme.userPrimary),
                        title: const Text('Xác thực danh tính (Cấp Tick)'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const VerifyAccountScreen()),
                        ),
                      ),
                      if (user != null) ...[
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.star_outline_rounded,
                              color: AppTheme.accentAmber),
                          title: const Text('Độ uy tín & đánh giá'),
                          subtitle: Text(
                            '${user.ratingAvg.toStringAsFixed(1)}/5 sao (${user.ratingCount} đánh giá)',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => UserRatingScreen(userId: user.id),
                            ),
                          ),
                        ),
                      ],
                      const Divider(height: 1),
                      SwitchListTile(
                        secondary: const Icon(Icons.dark_mode_outlined),
                        title: const Text('Chế độ tối (Dark Mode)'),
                        value: themeProv.isDark,
                        activeThumbColor: AppTheme.userPrimary,
                        onChanged: (_) => themeProv.toggle(),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.logout_rounded,
                            color: AppTheme.accentRose),
                        title: const Text(
                          'Đăng xuất',
                          style: TextStyle(
                            color: AppTheme.accentRose,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onTap: () => auth.logout(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
