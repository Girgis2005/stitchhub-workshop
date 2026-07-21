import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/lang_service.dart';
import '../config/theme.dart';

class PlacesScreen extends StatefulWidget {
  const PlacesScreen({super.key});

  @override
  State<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends State<PlacesScreen> {
  List<dynamic> _places = [];
  bool _loading = true;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadPlaces();
  }

  Future<void> _loadPlaces({String? search}) async {
    setState(() => _loading = true);
    try {
      final data = await ApiService.getPlaces(search: search);
      if (mounted) setState(() { _places = data['places'] ?? []; _loading = false; });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _deletePlace(int id) async {
    try {
      await ApiService.deletePlace(id);
      _loadPlaces();
    } catch (e) {}
  }

  void _confirmDelete(int id, String name) {
    final lang = context.read<LangService>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(lang.t('تأكيد الحذف', 'Confirm Delete')),
        content: Text(lang.t('هل تريد حذف "$name"؟', 'Delete "$name"?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(lang.t('إلغاء', 'Cancel'))),
          TextButton(
            onPressed: () { Navigator.pop(ctx); _deletePlace(id); },
            child: Text(lang.t('حذف', 'Delete'), style: const TextStyle(color: AppTheme.danger)),
          ),
        ],
      ),
    );
  }

  void _openAddEditPage({Map<String, dynamic>? place}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _AddEditPlacePage(place: place),
      ),
    );
    if (result == true) {
      _loadPlaces();
    }
  }

  int _getCurtainCount(dynamic place) {
    if (place == null) return 0;
    final curtains = place['curtains'];
    if (curtains == null) return 0;
    if (curtains is List) return curtains.length;
    if (curtains is String) {
      try {
        final parsed = jsonDecode(curtains);
        if (parsed is List) return parsed.length;
      } catch (_) {}
    }
    return 0;
  }

  List<dynamic> _getCurtainsList(dynamic place) {
    if (place == null) return [];
    final curtains = place['curtains'];
    if (curtains == null) return [];
    if (curtains is List) return curtains;
    if (curtains is String) {
      try {
        final parsed = jsonDecode(curtains);
        if (parsed is List) return parsed;
      } catch (_) {}
    }
    return [];
  }

  void _showPlaceDetails(Map<String, dynamic> place) {
    final lang = context.read<LangService>();
    final curtains = _getCurtainsList(place);

    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: lang.isAr ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          title: Text(place['name'] ?? ''),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (place['district'] != null && place['district'].toString().isNotEmpty) ...[
                  Text(
                    lang.t('المنطقة', 'District'),
                    style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.getTextDark(context)),
                  ),
                  const SizedBox(height: 4),
                  Text(place['district'], style: TextStyle(color: AppTheme.getTextLight(context))),
                  const SizedBox(height: 12),
                ],
                if (curtains.isNotEmpty) ...[
                  Text(
                    lang.t('الستور (${curtains.length})', 'Curtains (${curtains.length})'),
                    style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.getTextDark(context)),
                  ),
                  const SizedBox(height: 8),
                  ...List.generate(curtains.length, (i) {
                    final c = curtains[i];
                    final width = c['width']?.toString() ?? '0';
                    final height = c['height']?.toString() ?? '0';
                    final frameWidth = c['frame_width']?.toString() ?? '0';
                    final frameHeight = c['frame_height']?.toString() ?? '0';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.curtains, size: 18, color: AppTheme.primary),
                              const SizedBox(width: 8),
                              Text(
                                lang.t('ستر ${i + 1}', 'Curtain ${i + 1}'),
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Padding(
                            padding: const EdgeInsets.only(left: 26, right: 26),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lang.t('مقاس القماش: $width × $height سم', 'Fabric: $width × $height cm'),
                                  style: TextStyle(color: AppTheme.getTextLight(context), fontSize: 13),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  lang.t('فتحة الباب: $frameWidth × $frameHeight سم', 'Door Opening: $frameWidth × $frameHeight cm'),
                                  style: TextStyle(color: AppTheme.getTextLight(context), fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                ],
                if (place['notes'] != null && place['notes'].toString().isNotEmpty) ...[
                  Text(
                    lang.t('ملاحظات', 'Notes'),
                    style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.getTextDark(context)),
                  ),
                  const SizedBox(height: 4),
                  Text(place['notes'], style: TextStyle(color: AppTheme.getTextLight(context))),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(lang.t('إغلاق', 'Close')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangService>();
    return Directionality(
      textDirection: lang.isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(title: Text(lang.t('الأماكن', 'Places'))),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _openAddEditPage(),
          child: const Icon(Icons.add),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: lang.t('ابحث عن مكان (الاسم، المنطقة)...', 'Search place (name, district)...'),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(icon: const Icon(Icons.clear),
                        onPressed: () { _searchController.clear(); _loadPlaces(); })
                    : null,
                ),
                onChanged: (v) => _loadPlaces(search: v),
              ),
            ),
            Expanded(
              child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _places.isEmpty
                  ? Center(child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.place_outlined, size: 64, color: AppTheme.textLight),
                        const SizedBox(height: 16),
                        Text(lang.t('لا يوجد أماكن', 'No places'), style: TextStyle(color: AppTheme.textLight, fontSize: 16)),
                      ],
                    ))
                  : RefreshIndicator(
                      onRefresh: () => _loadPlaces(),
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: _places.length,
                        itemBuilder: (_, i) {
                          final place = _places[i];
                          final curtainCount = _getCurtainCount(place);
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppTheme.success.withOpacity(0.1),
                                child: const Icon(Icons.place, color: AppTheme.success),
                              ),
                              title: Text(place['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(place['district'] ?? ''),
                                  if (curtainCount > 0)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Row(
                                        children: [
                                          Icon(Icons.curtains, size: 14, color: AppTheme.primary),
                                          const SizedBox(width: 4),
                                          Text(
                                            lang.t('عدد الستور: $curtainCount', 'Curtains: $curtainCount'),
                                            style: TextStyle(fontSize: 12, color: AppTheme.primary),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              trailing: PopupMenuButton(
                                itemBuilder: (_) => [
                                  PopupMenuItem(value: 'edit', child: Text(lang.t('تعديل', 'Edit'))),
                                  PopupMenuItem(value: 'delete', child: Text(lang.t('حذف', 'Delete'),
                                    style: const TextStyle(color: AppTheme.danger))),
                                ],
                                onSelected: (v) {
                                  if (v == 'edit') _openAddEditPage(place: place);
                                  if (v == 'delete') _confirmDelete(place['id'], place['name']);
                                },
                              ),
                              onTap: () => _showPlaceDetails(place),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}

// Full-screen page for adding/editing a place
class _AddEditPlacePage extends StatefulWidget {
  final Map<String, dynamic>? place;

  const _AddEditPlacePage({this.place});

  @override
  State<_AddEditPlacePage> createState() => _AddEditPlacePageState();
}

class _AddEditPlacePageState extends State<_AddEditPlacePage> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _districtCtrl;
  late final TextEditingController _notesCtrl;

  int _curtainCount = 0;
  List<TextEditingController> _widthControllers = [];
  List<TextEditingController> _heightControllers = [];
  List<TextEditingController> _frameWidthControllers = [];
  List<TextEditingController> _frameHeightControllers = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.place?['name'] ?? '');
    _districtCtrl = TextEditingController(text: widget.place?['district'] ?? '');
    _notesCtrl = TextEditingController(text: widget.place?['notes'] ?? '');

    // Parse existing curtains
    _initCurtains();
  }

  void _initCurtains() {
    final curtainsRaw = widget.place?['curtains'];
    List<dynamic> curtainsList = [];
    if (curtainsRaw != null) {
      if (curtainsRaw is List) {
        curtainsList = curtainsRaw;
      } else if (curtainsRaw is String) {
        try {
          final parsed = jsonDecode(curtainsRaw);
          if (parsed is List) curtainsList = parsed;
        } catch (_) {}
      }
    }

    _curtainCount = curtainsList.length;
    _widthControllers = List.generate(_curtainCount, (i) {
      return TextEditingController(text: curtainsList[i]['width']?.toString() ?? '');
    });
    _heightControllers = List.generate(_curtainCount, (i) {
      return TextEditingController(text: curtainsList[i]['height']?.toString() ?? '');
    });
    _frameWidthControllers = List.generate(_curtainCount, (i) {
      return TextEditingController(text: curtainsList[i]['frame_width']?.toString() ?? '');
    });
    _frameHeightControllers = List.generate(_curtainCount, (i) {
      return TextEditingController(text: curtainsList[i]['frame_height']?.toString() ?? '');
    });
  }

  void _updateCurtainCount(int newCount) {
    setState(() {
      if (newCount > _curtainCount) {
        // Add new controllers
        for (int i = _curtainCount; i < newCount; i++) {
          _widthControllers.add(TextEditingController());
          _heightControllers.add(TextEditingController());
          _frameWidthControllers.add(TextEditingController());
          _frameHeightControllers.add(TextEditingController());
        }
      } else if (newCount < _curtainCount) {
        // Remove extra controllers
        for (int i = _curtainCount - 1; i >= newCount; i--) {
          _widthControllers[i].dispose();
          _heightControllers[i].dispose();
          _frameWidthControllers[i].dispose();
          _frameHeightControllers[i].dispose();
          _widthControllers.removeAt(i);
          _heightControllers.removeAt(i);
          _frameWidthControllers.removeAt(i);
          _frameHeightControllers.removeAt(i);
        }
      }
      _curtainCount = newCount;
    });
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) return;

    setState(() => _saving = true);

    final curtains = List.generate(_curtainCount, (i) => {
      'width': _widthControllers[i].text.trim(),
      'height': _heightControllers[i].text.trim(),
      'frame_width': _frameWidthControllers[i].text.trim(),
      'frame_height': _frameHeightControllers[i].text.trim(),
    });

    final data = {
      'name': _nameCtrl.text.trim(),
      'district': _districtCtrl.text.trim(),
      'notes': _notesCtrl.text.trim(),
      'curtains': jsonEncode(curtains),
    };

    try {
      if (widget.place != null) {
        await ApiService.updatePlace(widget.place!['id'], data);
      } else {
        await ApiService.addPlace(data);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        final lang = context.read<LangService>();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(lang.t('حدث خطأ', 'An error occurred'))),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _districtCtrl.dispose();
    _notesCtrl.dispose();
    for (final c in _widthControllers) {
      c.dispose();
    }
    for (final c in _heightControllers) {
      c.dispose();
    }
    for (final c in _frameWidthControllers) {
      c.dispose();
    }
    for (final c in _frameHeightControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangService>();
    final isEditing = widget.place != null;
    final cardColor = Theme.of(context).cardTheme.color ?? Theme.of(context).cardColor;
    final dividerColor = Theme.of(context).dividerColor;

    return Directionality(
      textDirection: lang.isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(isEditing
            ? lang.t('تعديل المكان', 'Edit Place')
            : lang.t('إضافة مكان', 'Add Place')),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Name field
              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: lang.t('اسم المكان *', 'Place Name *'),
                  prefixIcon: const Icon(Icons.place_outlined),
                ),
              ),
              const SizedBox(height: 16),

              // District field
              TextField(
                controller: _districtCtrl,
                decoration: InputDecoration(
                  labelText: lang.t('المنطقة', 'District'),
                  prefixIcon: const Icon(Icons.location_city_outlined),
                ),
              ),
              const SizedBox(height: 16),

              // Curtains count dropdown
              DropdownButtonFormField<int>(
                value: _curtainCount,
                decoration: InputDecoration(
                  labelText: lang.t('عدد الستور', 'Number of Curtains'),
                  prefixIcon: const Icon(Icons.curtains_outlined),
                ),
                items: [
                  DropdownMenuItem(value: 0, child: Text(lang.t('بدون ستور', 'No Curtains'))),
                  DropdownMenuItem(value: 1, child: Text(lang.t('1 ستر', '1 Curtain'))),
                  DropdownMenuItem(value: 2, child: Text(lang.t('2 ستر', '2 Curtains'))),
                  DropdownMenuItem(value: 3, child: Text(lang.t('3 ستر', '3 Curtains'))),
                  DropdownMenuItem(value: 4, child: Text(lang.t('4 ستر', '4 Curtains'))),
                  DropdownMenuItem(value: 5, child: Text(lang.t('5 ستور', '5 Curtains'))),
                ],
                onChanged: (v) {
                  if (v != null) _updateCurtainCount(v);
                },
              ),
              const SizedBox(height: 16),

              // Dynamic curtain measurement fields
              ...List.generate(_curtainCount, (i) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  color: cardColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: dividerColor, width: 1),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.curtains, size: 20, color: AppTheme.primary),
                            const SizedBox(width: 8),
                            Text(
                              lang.t('ستر ${i + 1}', 'Curtain ${i + 1}'),
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                                color: AppTheme.getTextDark(context),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Fabric size label
                        Text(
                          lang.t('مقاس القماش', 'Fabric Size'),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: AppTheme.getTextLight(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _widthControllers[i],
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: lang.t('العرض', 'Width'),
                                  suffixText: lang.t('سم', 'cm'),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _heightControllers[i],
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: lang.t('الطول', 'Height'),
                                  suffixText: lang.t('سم', 'cm'),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // Door opening size label
                        Text(
                          lang.t('مقاس فتحة الباب', 'Door Opening Size'),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                            color: AppTheme.getTextLight(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _frameWidthControllers[i],
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: lang.t('العرض', 'Width'),
                                  suffixText: lang.t('سم', 'cm'),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _frameHeightControllers[i],
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: lang.t('الطول', 'Height'),
                                  suffixText: lang.t('سم', 'cm'),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              )),

              // Notes field
              TextField(
                controller: _notesCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: lang.t('ملاحظات', 'Notes'),
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(bottom: 48),
                    child: Icon(Icons.notes_outlined),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Save button
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                    ? const SizedBox(
                        width: 24, height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(lang.t('حفظ', 'Save')),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
