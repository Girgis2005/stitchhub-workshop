import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../services/lang_service.dart';
import '../services/theme_service.dart';
import '../config/theme.dart';
import '../services/update_service.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic> _user = {};
  Map<String, dynamic> _stats = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        ApiService.getProfile(),
        ApiService.getStats(),
      ]);
      if (mounted) {
        setState(() {
          _user = results[0]['user'] ?? {};
          _stats = results[1]['stats'] ?? results[1];
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _editShopName() {
    final lang = context.read<LangService>();
    final controller = TextEditingController(text: _user['shop_name'] ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(lang.t('تعديل اسم المكان', 'Edit Shop Name'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: lang.t('أدخل اسم المكان', 'Enter shop name'),
            prefixIcon: const Icon(Icons.store_outlined),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(lang.t('إلغاء', 'Cancel'),
                style: TextStyle(color: AppTheme.textLight)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ApiService.updateProfile({
                  'shop_name': controller.text.trim(),
                });
                _loadProfile();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text(lang.t('تم الحفظ', 'Saved')),
                        backgroundColor: AppTheme.success),
                  );
                }
              } catch (_) {}
            },
            child: Text(lang.t('حفظ', 'Save')),
          ),
        ],
      ),
    );
  }

  Future<void> _uploadCover() async {
    final lang = context.read<LangService>();
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 70);
    if (image == null) return;

    final bytes = await File(image.path).readAsBytes();
    final base64 = 'data:image/jpeg;base64,${base64Encode(bytes)}';

    try {
      await ApiService.updateProfile({'shop_cover': base64});
      _loadProfile();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(lang.t('تم تحديث الغلاف', 'Cover updated')),
              backgroundColor: AppTheme.success),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(lang.t('خطأ في الحفظ', 'Error saving')),
              backgroundColor: AppTheme.danger),
        );
      }
    }
  }

  Future<void> _uploadLogo() async {
    final lang = context.read<LangService>();
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery, maxWidth: 400, imageQuality: 80);
    if (image == null) return;

    final bytes = await File(image.path).readAsBytes();
    final base64 = 'data:image/jpeg;base64,${base64Encode(bytes)}';

    try {
      await ApiService.updateProfile({'shop_logo': base64});
      _loadProfile();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(lang.t('تم تحديث الصورة', 'Logo updated')),
              backgroundColor: AppTheme.success),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(lang.t('خطأ في الحفظ', 'Error saving')),
              backgroundColor: AppTheme.danger),
        );
      }
    }
  }

  void _showThemePicker() {
    final lang = context.read<LangService>();
    final themeSvc = context.read<ThemeService>();

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Directionality(
        textDirection: lang.isAr ? TextDirection.rtl : TextDirection.ltr,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(lang.t('اختر لون التطبيق', 'Choose App Color'),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: ThemeService.themeColors.map((tc) {
                  final isSelected = themeSvc.currentName == tc.name;
                  return GestureDetector(
                    onTap: () {
                      themeSvc.setTheme(tc.name);
                      Navigator.pop(context);
                    },
                    child: Container(
                      width: 42, height: 42,
                      decoration: BoxDecoration(
                        color: tc.color,
                        shape: BoxShape.circle,
                        border: isSelected
                            ? Border.all(color: Colors.white, width: 3)
                            : null,
                        boxShadow: isSelected
                            ? [BoxShadow(color: tc.color.withValues(alpha: 0.5), blurRadius: 8)]
                            : null,
                      ),
                      child: isSelected
                          ? const Icon(Icons.check, color: Colors.white, size: 20)
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _logout() async {
    await ApiService.removeToken();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false);
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '-';
    try {
      final date = DateTime.parse(dateStr);
      return '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
    } catch (_) {
      return dateStr;
    }
  }

  String _formatDateTime(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '-';
    try {
      final date = DateTime.parse(dateStr);
      return '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangService>();
    final themeSvc = context.watch<ThemeService>();
    final pColor = themeSvc.primaryColor;

    return Directionality(
      textDirection: lang.isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                child: Column(
                  children: [
                    // Cover
                    GestureDetector(
                      onTap: _uploadCover,
                      child: Container(
                        width: double.infinity,
                        height: 160 + MediaQuery.of(context).padding.top,
                        padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
                        decoration: BoxDecoration(
                          gradient: _user['shop_cover'] == null
                              ? const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                                )
                              : null,
                          image: _user['shop_cover'] != null
                              ? DecorationImage(
                                  image: MemoryImage(base64Decode(
                                      _user['shop_cover'].toString().split(',').last)),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: Stack(
                          children: [
                            // Back button - fixed with proper size
                            Positioned(
                              top: 8,
                              left: 8,
                              right: 8,
                              child: Row(
                                children: [
                                  Material(
                                    color: Colors.black26,
                                    shape: const CircleBorder(),
                                    child: InkWell(
                                      onTap: () => Navigator.pop(context),
                                      customBorder: const CircleBorder(),
                                      child: const Padding(
                                        padding: EdgeInsets.all(8),
                                        child: Icon(Icons.arrow_back, color: Colors.white, size: 24),
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    lang.t('الملف الشخصي', 'Profile'),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const Spacer(),
                                  const SizedBox(width: 40),
                                ],
                              ),
                            ),
                            // Change cover hint
                            Positioned(
                              bottom: 8,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black38,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    lang.t('تغيير الغلاف', 'Change Cover'),
                                    style: const TextStyle(color: Colors.white, fontSize: 12),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Avatar + Info (overlapping cover from bottom-right)
                    Transform.translate(
                      offset: const Offset(0, -50),
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                // Avatar on the side
                                GestureDetector(
                                  onTap: _uploadLogo,
                                  child: Stack(
                                    children: [
                                      Container(
                                        width: 100,
                                        height: 100,
                                        decoration: BoxDecoration(
                                          color: Theme.of(context).cardTheme.color ?? Theme.of(context).cardColor,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: Theme.of(context).cardTheme.color ?? Theme.of(context).cardColor, width: 4),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.1),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                          image: _user['shop_logo'] != null
                                              ? DecorationImage(
                                                  image: MemoryImage(base64Decode(
                                                      _user['shop_logo'].toString().split(',').last)),
                                                  fit: BoxFit.cover,
                                                )
                                              : null,
                                        ),
                                        child: _user['shop_logo'] == null
                                            ? Center(
                                                child: CircleAvatar(
                                                  radius: 46,
                                                  backgroundColor: pColor.withValues(alpha: 0.1),
                                                  child: const Text('👤', style: TextStyle(fontSize: 32)),
                                                ),
                                              )
                                            : null,
                                      ),
                                      // Camera icon
                                      Positioned(
                                        bottom: 2,
                                        right: 2,
                                        child: Container(
                                          width: 28, height: 28,
                                          decoration: BoxDecoration(
                                            color: pColor,
                                            shape: BoxShape.circle,
                                            border: Border.all(color: Colors.white, width: 2),
                                          ),
                                          child: const Icon(Icons.camera_alt, color: Colors.white, size: 14),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 16),
                                // Name & info next to avatar
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(_user['username'] ?? '',
                                            style: const TextStyle(
                                                fontSize: 20, fontWeight: FontWeight.bold)),
                                        if (_user['shop_name'] != null &&
                                            _user['shop_name'].toString().isNotEmpty) ...[
                                          const SizedBox(height: 2),
                                          Text(_user['shop_name'],
                                              style: TextStyle(fontSize: 14, color: pColor)),
                                        ],
                                        const SizedBox(height: 2),
                                        Text(_user['email_or_phone'] ?? '',
                                            style: TextStyle(
                                                fontSize: 12, color: AppTheme.textLight),
                                            overflow: TextOverflow.ellipsis),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),
                          // Stats grid
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: [
                                _buildStatCard(
                                    '${_stats['clients'] ?? 0}',
                                    lang.t('عملاء', 'Clients'),
                                    pColor),
                                const SizedBox(width: 8),
                                _buildStatCard(
                                    '${_stats['places'] ?? 0}',
                                    lang.t('أماكن', 'Places'),
                                    AppTheme.success),
                                const SizedBox(width: 8),
                                _buildStatCard(
                                    '${_stats['products'] ?? 0}',
                                    lang.t('منتجات', 'Products'),
                                    AppTheme.warning),
                              ],
                            ),
                          ),

                          const SizedBox(height: 24),
                          // Account Info
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lang.t('معلومات الحساب', 'Account Info'),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textLight,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _infoRow('👤', lang.t('اسم المستخدم', 'Username'),
                                    _user['username'] ?? '-'),
                                _infoRow('📧', lang.t('البريد', 'Email'),
                                    _user['email_or_phone'] ?? '-'),
                                if (_user['phone'] != null &&
                                    _user['phone'].toString().isNotEmpty)
                                  _infoRow('📱', lang.t('الهاتف', 'Phone'),
                                      _user['phone']),
                                _infoRowWithAction(
                                  '🏪',
                                  lang.t('اسم المكان', 'Shop Name'),
                                  _user['shop_name']?.toString().isNotEmpty == true
                                      ? _user['shop_name']
                                      : lang.t('لم يتم التعيين', 'Not set'),
                                  onEdit: _editShopName,
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 24),
                          // Activity section
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lang.t('النشاط', 'Activity'),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textLight,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _infoRow('📅', lang.t('تاريخ الانضمام', 'Member Since'),
                                    _formatDate(_user['created_at']?.toString())),
                                _infoRow('🕐', lang.t('آخر تسجيل دخول', 'Last Login'),
                                    _formatDateTime(_user['last_login']?.toString())),
                              ],
                            ),
                          ),

                          const SizedBox(height: 24),
                          // Theme color picker
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Card(
                              child: ListTile(
                                leading: Container(
                                  width: 32, height: 32,
                                  decoration: BoxDecoration(
                                    color: pColor,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.palette, color: Colors.white, size: 18),
                                ),
                                title: Text(lang.t('لون التطبيق', 'App Color')),
                                subtitle: Text(themeSvc.currentName),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: _showThemePicker,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          // Language
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Card(
                              child: ListTile(
                                leading: Icon(Icons.language, color: pColor),
                                title: Text(lang.t('اللغة', 'Language')),
                                subtitle: Text(lang.isAr ? 'العربية' : 'English'),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => lang.toggle(),
                              ),
                            ),
                          ),

                          const SizedBox(height: 16),
                          // Logout
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: SizedBox(
                              width: double.infinity,
                              child: InkWell(
                                onTap: () {
                                  showDialog(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: Text(lang.t('تسجيل الخروج', 'Logout')),
                                      content: Text(lang.t('هل تريد تسجيل الخروج؟', 'Are you sure?')),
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
                                    ),
                                  );
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppTheme.danger.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Center(
                                    child: Text(
                                      lang.t('تسجيل الخروج', 'Logout'),
                                      style: const TextStyle(
                                        color: AppTheme.danger,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Back link
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                              lang.t('العودة للوحة التحكم', 'Back to Dashboard'),
                              style: TextStyle(color: pColor),
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Version info
                          Text(
                            '${lang.t('الإصدار', 'Version')} ${UpdateService.currentVersion} (${lang.t('بناء', 'Build')} ${UpdateService.currentBuild})',
                            style: TextStyle(
                              color: AppTheme.textLight,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildStatCard(String value, String label, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(value,
                style: TextStyle(
                    fontSize: 24, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(fontSize: 11, color: AppTheme.textLight)),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String emoji, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(color: AppTheme.textLight, fontSize: 14)),
          const Spacer(),
          Flexible(
            child: Text(value,
                style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  Widget _infoRowWithAction(String emoji, String label, String value,
      {VoidCallback? onEdit}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(color: AppTheme.textLight, fontSize: 14)),
          const Spacer(),
          Flexible(
            child: Text(value,
                style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                overflow: TextOverflow.ellipsis),
          ),
          if (onEdit != null) ...[
            const SizedBox(width: 8),
            InkWell(
              onTap: onEdit,
              child: const Text('✏️', style: TextStyle(fontSize: 16)),
            ),
          ],
        ],
      ),
    );
  }
}
