import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/lang_service.dart';
import '../config/theme.dart';

class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key});

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  List<dynamic> _clients = [];
  bool _loading = true;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadClients();
  }

  Future<void> _loadClients({String? search}) async {
    setState(() => _loading = true);
    try {
      final data = await ApiService.getClients(search: search);
      if (mounted) {
        setState(() {
          _clients = data['clients'] ?? [];
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _deleteClient(int id) async {
    try {
      await ApiService.deleteClient(id);
      _loadClients();
    } catch (e) {
      // ignore
    }
  }

  void _confirmDelete(int id, String name) {
    final lang = context.read<LangService>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(lang.t('تأكيد الحذف', 'Confirm Delete')),
        content: Text(lang.t('هل تريد حذف "$name"؟', 'Delete "$name"?')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(lang.t('إلغاء', 'Cancel'))),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteClient(id);
            },
            child: Text(lang.t('حذف', 'Delete'),
                style: const TextStyle(color: AppTheme.danger)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangService>();
    return Directionality(
      textDirection: lang.isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(lang.t('العملاء الحاليين', 'Current Clients')),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () async {
            await Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AddEditClientScreen()));
            _loadClients();
          },
          child: const Icon(Icons.add),
        ),
        body: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  const Text('👥', style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(lang.t('العملاء الحاليين', 'Current Clients'),
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        Text(lang.t('عرض وبحث عن العملاء', 'View and search clients'),
                            style: TextStyle(color: AppTheme.textLight, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Search
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: lang.t(
                    'ابحث (الاسم، التليفون، الكنيسة، المنطقة، الرتبة)...',
                    'Search (name, phone, church, district, rank)...',
                  ),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _loadClients();
                          })
                      : null,
                ),
                onChanged: (v) => _loadClients(search: v),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _clients.isEmpty
                      ? Center(
                          child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('📋', style: TextStyle(fontSize: 48)),
                            const SizedBox(height: 16),
                            Text(lang.t('لا يوجد عملاء حتى الآن', 'No clients yet'),
                                style: TextStyle(
                                    color: AppTheme.textLight, fontSize: 16)),
                            const SizedBox(height: 8),
                            Text(lang.t('ابدأ بإضافة عميل جديد', 'Start by adding a new client'),
                                style: TextStyle(
                                    color: AppTheme.textLight, fontSize: 13)),
                          ],
                        ))
                      : RefreshIndicator(
                          onRefresh: () => _loadClients(),
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: _clients.length,
                            itemBuilder: (_, i) =>
                                _buildClientRow(_clients[i], lang, i),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClientRow(Map<String, dynamic> client, LangService lang, int index) {
    final isFirst = index == 0;
    final isLast = index == _clients.length - 1;

    return InkWell(
      onTap: () => _showClientDetails(client, lang),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color ?? Theme.of(context).cardColor,
          border: Border(
            top: isFirst ? BorderSide(color: Theme.of(context).dividerColor) : BorderSide.none,
            bottom: BorderSide(color: Theme.of(context).dividerColor),
          ),
          borderRadius: BorderRadius.vertical(
            top: isFirst ? const Radius.circular(12) : Radius.zero,
            bottom: isLast ? const Radius.circular(12) : Radius.zero,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(client['name'] ?? '',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            ),
            if (client['rank'] != null && client['rank'].toString().isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                margin: const EdgeInsets.only(left: 8, right: 8),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(client['rank'],
                    style: TextStyle(fontSize: 11, color: AppTheme.primary)),
              ),
            Icon(
              lang.isAr ? Icons.chevron_left : Icons.chevron_right,
              size: 18,
              color: AppTheme.textLight,
            ),
          ],
        ),
      ),
    );
  }

  void _showClientDetails(Map<String, dynamic> client, LangService lang) {
    Map<String, dynamic> measurements = {};
    if (client['measurements'] != null) {
      try {
        final m = client['measurements'];
        if (m is Map) {
          measurements = Map<String, dynamic>.from(m);
        } else if (m is String) {
          measurements = jsonDecode(m);
        }
      } catch (_) {}
    }

    final rank = client['rank'] ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color ?? Theme.of(context).cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Handle
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              // Close button
              Align(
                alignment: lang.isAr ? Alignment.centerLeft : Alignment.centerRight,
                child: InkWell(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 34, height: 34,
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, size: 18),
                  ),
                ),
              ),
              // Avatar
              CircleAvatar(
                radius: 30,
                backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
                child: Text(
                  (client['name'] ?? '?')[0].toUpperCase(),
                  style: TextStyle(fontSize: 24, color: AppTheme.primary, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 12),
              // Name
              Text(client['name'] ?? '',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              // Rank badge
              if (rank.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(rank,
                      style: TextStyle(fontSize: 13, color: AppTheme.primary)),
                ),
              ],
              const SizedBox(height: 20),
              // Personal Info
              _sectionTitle(lang.t('المعلومات الشخصية', 'PERSONAL INFO')),
              const SizedBox(height: 8),
              _detailRow('📱', lang.t('الهاتف', 'Phone'), client['phone'] ?? '-'),
              _detailRow('⛪', lang.t('الكنيسة', 'Church'), client['church_name'] ?? '-'),
              _detailRow('🏘️', lang.t('المنطقة', 'District'), client['district'] ?? '-'),
              // Measurements
              if (measurements.isNotEmpty) ...[
                const SizedBox(height: 20),
                _sectionTitle(lang.t('المقاسات', 'MEASUREMENTS')),
                const SizedBox(height: 12),
                _buildMeasurementsGrid(measurements, lang),
              ],
              const SizedBox(height: 20),
              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(
                          builder: (_) => AddEditClientScreen(client: client),
                        )).then((_) => _loadClients());
                      },
                      icon: const Icon(Icons.edit, size: 18),
                      label: Text(lang.t('تعديل', 'Edit')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _confirmDelete(client['id'], client['name']);
                      },
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: Text(lang.t('حذف', 'Delete')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.danger,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text(lang.t('إغلاق', 'Close')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text(title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppTheme.textLight,
            letterSpacing: 0.5,
          )),
    );
  }

  Widget _buildMeasurementsGrid(Map<String, dynamic> measurements, LangService lang) {
    // Arabic key -> English key mapping for backward compatibility
    const arabicToEnglish = {
      'الطول': 'height',
      'العرض': 'width',
      'الوسع فوق': 'chest_upper',
      'الوسع تحت': 'chest_lower',
      'طول الكم': 'sleeve',
      'دوران الرأس': 'head',
      'مقاس الطاقية': 'cap',
      'القلنسوة': 'cap',
    };

    // English key -> (Arabic label, English label)
    const labels = _AddEditClientScreenState.measurementLabels;

    final entries = measurements.entries.where((e) =>
      e.value != null && e.value.toString().isNotEmpty).toList();

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: entries.map((e) {
        // Determine the display label
        String displayLabel;
        final englishKey = arabicToEnglish[e.key] ?? e.key;
        if (labels.containsKey(englishKey)) {
          final pair = labels[englishKey]!;
          displayLabel = lang.t(pair.$1, pair.$2);
        } else if (labels.containsKey(e.key)) {
          final pair = labels[e.key]!;
          displayLabel = lang.t(pair.$1, pair.$2);
        } else {
          displayLabel = e.key;
        }

        return Container(
          width: (MediaQuery.of(context).size.width - 70) / 2,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text(displayLabel, style: TextStyle(fontSize: 12, color: AppTheme.textLight)),
              const SizedBox(height: 4),
              Text('${e.value} ${lang.t('سم', 'cm')}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _detailRow(String emoji, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 12),
          Text('$label: ', style: TextStyle(color: AppTheme.textLight, fontSize: 14)),
          Expanded(
              child: Text(value,
                  style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14))),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}

// Add/Edit Client Screen
class AddEditClientScreen extends StatefulWidget {
  final Map<String, dynamic>? client;
  const AddEditClientScreen({super.key, this.client});

  @override
  State<AddEditClientScreen> createState() => _AddEditClientScreenState();
}

class _AddEditClientScreenState extends State<AddEditClientScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _churchController = TextEditingController();
  final _districtController = TextEditingController();
  String _rank = '';
  final Map<String, TextEditingController> _measurementControllers = {};
  bool _loading = false;

  // English key -> (Arabic label, English label)
  static const measurementLabels = {
    'height': ('الطول', 'Height'),
    'width': ('العرض', 'Width'),
    'chest_upper': ('الوسع فوق', 'Upper Width'),
    'chest_lower': ('الوسع تحت', 'Lower Width'),
    'sleeve': ('طول الكم', 'Sleeve Length'),
    'head': ('دوران الرأس', 'Head Circumference'),
    'cap': ('مقاس الطاقية', 'Cap Size'),
  };

  // Arabic key -> English key (for backward compatibility)
  static const _arabicToEnglish = {
    'الطول': 'height',
    'العرض': 'width',
    'الوسع فوق': 'chest_upper',
    'الوسع تحت': 'chest_lower',
    'طول الكم': 'sleeve',
    'دوران الرأس': 'head',
    'مقاس الطاقية': 'cap',
    'القلنسوة': 'cap',
  };

  // Measurements per rank using English keys
  static const _shamasMeasurements = [
    'height', 'width', 'chest_upper', 'chest_lower', 'sleeve',
  ];
  static const _kahenMeasurements = [
    'height', 'width', 'chest_upper', 'chest_lower', 'sleeve', 'head',
  ];
  static const _osgofMeasurements = [
    'height', 'width', 'chest_upper', 'chest_lower', 'sleeve', 'cap',
  ];

  // All possible measurement keys (English)
  static const _allMeasurementKeys = [
    'height', 'width', 'chest_upper', 'chest_lower', 'sleeve', 'head', 'cap',
  ];

  // Ranks matching web version
  static const _ranks = ['شماس', 'كاهن', 'أسقف'];
  static const _ranksEn = ['Deacon', 'Priest', 'Bishop'];

  List<String> get _currentMeasurements {
    switch (_rank) {
      case 'شماس':
        return _shamasMeasurements;
      case 'كاهن':
        return _kahenMeasurements;
      case 'أسقف':
        return _osgofMeasurements;
      default:
        return [];
    }
  }

  bool get isEditing => widget.client != null;

  @override
  void initState() {
    super.initState();
    for (final label in _allMeasurementKeys) {
      _measurementControllers[label] = TextEditingController();
    }
    if (isEditing) {
      final c = widget.client!;
      _nameController.text = c['name'] ?? '';
      _phoneController.text = c['phone'] ?? '';
      _churchController.text = c['church_name'] ?? '';
      _districtController.text = c['district'] ?? '';
      _rank = c['rank'] ?? '';
      if (c['measurements'] != null) {
        try {
          Map<String, dynamic> m;
          final raw = c['measurements'];
          if (raw is Map) {
            m = Map<String, dynamic>.from(raw);
          } else {
            m = jsonDecode(raw) as Map<String, dynamic>;
          }
          m.forEach((k, v) {
            // If key is already English, use directly
            if (_measurementControllers.containsKey(k)) {
              _measurementControllers[k]!.text = v?.toString() ?? '';
            }
            // If key is Arabic, convert to English
            else if (_arabicToEnglish.containsKey(k)) {
              final englishKey = _arabicToEnglish[k]!;
              if (_measurementControllers.containsKey(englishKey)) {
                _measurementControllers[englishKey]!.text = v?.toString() ?? '';
              }
            }
          });
        } catch (_) {}
      }
    }
  }

  Future<void> _save() async {
    final lang = context.read<LangService>();
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();

    if (name.isEmpty || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                lang.t('يرجى ملء الاسم والهاتف', 'Name and phone required')),
            backgroundColor: AppTheme.danger),
      );
      return;
    }

    setState(() => _loading = true);

    final measurements = <String, String>{};
    for (final key in _currentMeasurements) {
      final ctrl = _measurementControllers[key];
      if (ctrl != null && ctrl.text.trim().isNotEmpty) {
        measurements[key] = ctrl.text.trim();
      }
    }

    final data = {
      'name': name,
      'phone': phone,
      'church_name': _churchController.text.trim(),
      'district': _districtController.text.trim(),
      'rank': _rank,
      'measurements': jsonEncode(measurements),
    };

    try {
      final result = isEditing
          ? await ApiService.updateClient(widget.client!['id'], data)
          : await ApiService.addClient(data);

      if (!mounted) return;

      if (result['success'] == true) {
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(result['message'] ?? 'Error'),
              backgroundColor: AppTheme.danger),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Connection error'),
              backgroundColor: AppTheme.danger),
        );
      }
    }

    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangService>();

    return Directionality(
      textDirection: lang.isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(isEditing
              ? lang.t('تعديل بيانات العميل', 'Edit Client')
              : lang.t('إضافة عميل جديد', 'Add New Client')),
          actions: [
            TextButton(
              onPressed: _loading ? null : _save,
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : Text(lang.t('حفظ', 'Save'),
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Header
            Row(
              children: [
                Text(isEditing ? '✏️' : '👤➕', style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEditing
                            ? lang.t('تعديل بيانات العميل', 'Edit Client')
                            : lang.t('إضافة عميل جديد', 'Add New Client'),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        lang.t('أدخل بيانات العميل والقياسات', 'Enter client information and measurements'),
                        style: TextStyle(color: AppTheme.textLight, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Name
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: lang.t('اسم العميل *', 'Client Name *'),
                prefixIcon: const Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 12),
            // Phone
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: lang.t('رقم التليفون *', 'Phone Number *'),
                prefixIcon: const Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 12),
            // Church
            TextField(
              controller: _churchController,
              decoration: InputDecoration(
                labelText: lang.t('اسم الكنيسة', 'Church Name'),
                prefixIcon: const Icon(Icons.church_outlined),
              ),
            ),
            const SizedBox(height: 12),
            // District
            TextField(
              controller: _districtController,
              decoration: InputDecoration(
                labelText: lang.t('المنطقة', 'District'),
                prefixIcon: const Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 12),
            // Rank dropdown
            DropdownButtonFormField<String>(
              value: _rank.isNotEmpty && _ranks.contains(_rank) ? _rank : null,
              decoration: InputDecoration(
                labelText: lang.t('الرتبة *', 'Rank *'),
                prefixIcon: const Icon(Icons.star_outline),
              ),
              hint: Text(lang.t('اختر الرتبة', 'Select Rank')),
              items: List.generate(_ranks.length, (i) => DropdownMenuItem(
                value: _ranks[i],
                child: Text(lang.t(_ranks[i], _ranksEn[i])),
              )),
              onChanged: (v) => setState(() => _rank = v ?? ''),
            ),
            // Conditional measurements based on rank
            if (_rank.isNotEmpty && _currentMeasurements.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  border: Border.all(color: AppTheme.primary, width: 2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      lang.t(
                        _rank == 'شماس' ? 'قياسات الشماس' :
                        _rank == 'كاهن' ? 'قياسات الكاهن' :
                        'قياسات الأسقف',
                        _rank == 'شماس' ? 'Deacon Measurements' :
                        _rank == 'كاهن' ? 'Priest Measurements' :
                        'Bishop Measurements',
                      ),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ..._currentMeasurements.map((key) {
                      final labels = measurementLabels[key];
                      final displayLabel = labels != null
                          ? lang.t(labels.$1, labels.$2)
                          : key;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TextField(
                          controller: _measurementControllers[key],
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: displayLabel,
                            suffixText: lang.t('سم', 'cm'),
                            prefixIcon: const Icon(Icons.straighten, size: 20),
                            isDense: true,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            // Save button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _loading ? null : _save,
                child: _loading
                    ? const SizedBox(width: 24, height: 24,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Text(isEditing
                        ? lang.t('حفظ التعديلات', 'Save Changes')
                        : lang.t('حفظ العميل', 'Save Client')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _churchController.dispose();
    _districtController.dispose();
    for (final c in _measurementControllers.values) {
      c.dispose();
    }
    super.dispose();
  }
}
