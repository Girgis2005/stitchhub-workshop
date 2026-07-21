import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/lang_service.dart';
import '../services/notification_service.dart';
import '../config/theme.dart';
import '../services/update_service.dart';
import '../widgets/theme_picker_button.dart';
import '../widgets/offline_banner.dart';
import 'login_screen.dart';
import 'clients_screen.dart';
import 'places_screen.dart';
import 'products_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic> _stats = {};
  Map<String, dynamic> _orderStats = {};
  String _shopName = '';
  String _username = '';
  String? _shopCover;
  String? _shopLogo;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
    _checkUpdate();
    _initNotifications();
  }

  Future<void> _initNotifications() async {
    // Register FCM token with server
    await NotificationService.getFCMToken();
    // Start periodic deadline checker and run immediately
    NotificationService.startDeadlineChecker();
  }

  Future<void> _checkUpdate() async {
    final update = await UpdateService.checkForUpdate();
    if (update != null && mounted) {
      final lang = context.read<LangService>();
      UpdateService.showUpdateDialog(context, update, lang.isAr);
    }
  }

  String _getGreeting(LangService lang) {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return lang.t('صباح الخير', 'Good Morning');
    } else {
      return lang.t('مساء الخير', 'Good Evening');
    }
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        ApiService.getStats(),
        ApiService.getProfile(),
        ApiService.getOrderStats(),
      ]);
      if (!mounted) return;
      final statsData = results[0]['stats'] ?? results[0];
      setState(() {
        _stats = statsData;
        final user = results[1]['user'] ?? {};
        _shopName = user['shop_name'] ?? '';
        _username = user['username'] ?? '';
        _shopCover = user['shop_cover'];
        _shopLogo = user['shop_logo'];
        _orderStats = results[2]['stats'] ?? results[2];
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    await ApiService.removeToken();
    if (!mounted) return;
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangService>();

    return Directionality(
      textDirection: lang.isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: Stack(
          children: [
            Column(
              children: [
                OfflineBanner(onSync: _loadData),
                Expanded(
                  child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: _loadData,
                      child: ListView(
                        padding: EdgeInsets.zero,
                        children: [
                          // Cover + Welcome section
                          _buildCoverSection(lang),
                          const SizedBox(height: 30),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Shop name / username
                                Center(
                                  child: Column(
                                    children: [
                                      Text(_getGreeting(lang),
                                          style: TextStyle(
                                              color: AppTheme.textLight,
                                              fontSize: 14)),
                                      const SizedBox(height: 4),
                                      Text(
                                        _shopName.isNotEmpty ? _shopName : _username,
                                        style: TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),
                                // Stats row
                                _buildStatsRow(lang),
                                const SizedBox(height: 24),
                                // Quick Actions
                                Text(
                                  lang.t('إضافة سريعة', 'Quick Actions'),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textLight,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _buildQuickActions(lang),
                                const SizedBox(height: 24),
                                // Menu
                                Text(
                                  lang.t('القائمة', 'Menu'),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textLight,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _buildMenuList(lang),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ),
              ],
            ),
            const ThemePickerButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildCoverSection(LangService lang) {
    final cover = GestureDetector(
      onTap: () async {
        await Navigator.push(
            context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
        _loadData();
      },
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 20,
          bottom: 30,
        ),
        decoration: BoxDecoration(
          gradient: _shopCover == null
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                )
              : null,
          image: _shopCover != null
              ? DecorationImage(
                  image: MemoryImage(
                      base64Decode(_shopCover!.split(',').last)),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                      Colors.black.withValues(alpha: 0.3), BlendMode.darken),
                )
              : null,
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _shopName.isNotEmpty ? _shopName : 'StitchHub',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.language, color: Colors.white),
                        onPressed: () => lang.toggle(),
                      ),
                      IconButton(
                        icon: const Icon(Icons.person_outline,
                            color: Colors.white),
                        onPressed: () async {
                          await Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const ProfileScreen()));
                          _loadData();
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );

    // Avatar overlapping bottom-left of cover
    return Stack(
      clipBehavior: Clip.none,
      children: [
        cover,
        Positioned(
          bottom: -40,
          left: lang.isAr ? null : 20,
          right: lang.isAr ? 20 : null,
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color ?? Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: Theme.of(context).cardTheme.color ?? Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
              image: _shopLogo != null
                  ? DecorationImage(
                      image: MemoryImage(
                          base64Decode(_shopLogo!.split(',').last)),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: _shopLogo == null
                ? const Center(
                    child: Text('👋', style: TextStyle(fontSize: 34)))
                : null,
          ),
        ),
      ],
    );
  }

  Widget _buildStatsRow(LangService lang) {
    return Column(
      children: [
        Row(
          children: [
            _buildStatCard(
              lang.t('عملاء', 'Clients'),
              '${_stats['clients'] ?? 0}',
              AppTheme.primary,
            ),
            const SizedBox(width: 8),
            _buildStatCard(
              lang.t('أماكن', 'Places'),
              '${_stats['places'] ?? 0}',
              AppTheme.success,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _buildStatCard(
              lang.t('منتجات', 'Products'),
              '${_stats['products'] ?? 0}',
              AppTheme.warning,
            ),
            const SizedBox(width: 8),
            _buildStatCard(
              lang.t('طلبات', 'Orders'),
              '${_orderStats['total'] ?? 0}',
              const Color(0xFF6366f1),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    final cardColor = Theme.of(context).cardTheme.color ?? Theme.of(context).cardColor;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                    fontSize: 28, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(label,
                style:
                    TextStyle(fontSize: 11, color: AppTheme.textLight)),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(LangService lang) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _quickActionButton(
                '👤',
                lang.t('عميل جديد', 'New Client'),
                const Color(0xFF667eea),
                () async {
                  await Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const AddEditClientScreen()));
                  _loadData();
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _quickActionButton(
                '📍',
                lang.t('مكان جديد', 'New Place'),
                const Color(0xFF764ba2),
                () async {
                  await Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const PlacesScreen()));
                  _loadData();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _quickActionButton(
                '📋',
                lang.t('طلب جديد', 'New Order'),
                const Color(0xFF6366f1),
                () async {
                  await Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const AddEditOrderScreen()));
                  _loadData();
                },
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(child: SizedBox()),
          ],
        ),
      ],
    );
  }

  Widget _quickActionButton(
      String emoji, String label, Color iconBg, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color ?? Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBg.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(child: Text(emoji, style: const TextStyle(fontSize: 18))),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w500)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuList(LangService lang) {
    final overdueCount = _orderStats['overdue'] ?? 0;
    final items = [
      _MenuListItem('👥', lang.t('العملاء', 'Clients'), () async {
        await Navigator.push(context,
            MaterialPageRoute(builder: (_) => const ClientsScreen()));
        _loadData();
      }),
      _MenuListItem('📍', lang.t('الأماكن', 'Places'), () async {
        await Navigator.push(context,
            MaterialPageRoute(builder: (_) => const PlacesScreen()));
        _loadData();
      }),
      _MenuListItem('📦', lang.t('المنتجات', 'Products'), () async {
        await Navigator.push(context,
            MaterialPageRoute(builder: (_) => const ProductsScreen()));
        _loadData();
      }),
      _MenuListItem('📋', lang.t('الطلبات', 'Orders'), () async {
        await Navigator.push(context,
            MaterialPageRoute(builder: (_) => const OrdersScreen()));
        _loadData();
      }, badge: overdueCount is int && overdueCount > 0 ? overdueCount : null),
      _MenuListItem('⚙️', lang.t('الملف الشخصي', 'Profile'), () async {
        await Navigator.push(context,
            MaterialPageRoute(builder: (_) => const ProfileScreen()));
        _loadData();
      }),
    ];

    return Column(
      children: [
        ...items.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value;
          final isFirst = i == 0;
          final isLast = i == items.length - 1;

          return InkWell(
            onTap: item.onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: Theme.of(context).cardTheme.color ?? Theme.of(context).cardColor,
                border: Border(
                  bottom: isLast
                      ? BorderSide.none
                      : BorderSide(color: Theme.of(context).dividerColor),
                ),
                borderRadius: BorderRadius.vertical(
                  top: isFirst ? const Radius.circular(12) : Radius.zero,
                  bottom: isLast ? const Radius.circular(12) : Radius.zero,
                ),
              ),
              child: Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                            child: Text(item.emoji,
                                style: const TextStyle(fontSize: 18))),
                      ),
                      if (item.badge != null)
                        Positioned(
                          top: -4,
                          right: -4,
                          child: Container(
                            width: 16,
                            height: 16,
                            decoration: const BoxDecoration(
                              color: AppTheme.danger,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                '${item.badge}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(item.label,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w500)),
                  ),
                  Icon(
                    lang.isAr ? Icons.chevron_left : Icons.chevron_right,
                    color: AppTheme.textLight,
                    size: 20,
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 8),
        // Logout button
        InkWell(
          onTap: () {
            showDialog(
              context: context,
              builder: (ctx) {
                final lang = context.read<LangService>();
                return AlertDialog(
                  title: Text(lang.t('تسجيل الخروج', 'Logout')),
                  content: Text(lang.t(
                      'هل تريد تسجيل الخروج؟', 'Are you sure?')),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(lang.t('إلغاء', 'Cancel'))),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _logout();
                      },
                      child: Text(lang.t('خروج', 'Logout'),
                          style: const TextStyle(color: AppTheme.danger)),
                    ),
                  ],
                );
              },
            );
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: AppTheme.danger.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Center(
                      child: Text('🚪', style: TextStyle(fontSize: 18))),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    lang.t('تسجيل الخروج', 'Logout'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.danger,
                    ),
                  ),
                ),
                Icon(
                  lang.isAr ? Icons.chevron_left : Icons.chevron_right,
                  color: AppTheme.danger,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MenuListItem {
  final String emoji;
  final String label;
  final VoidCallback onTap;
  final int? badge;
  _MenuListItem(this.emoji, this.label, this.onTap, {this.badge});
}
