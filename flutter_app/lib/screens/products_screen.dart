import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/api_service.dart';
import '../services/lang_service.dart';
import '../config/api_config.dart';
import '../config/theme.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  List<dynamic> _categories = [];
  List<dynamic> _products = [];
  String _selectedCategory = '';
  bool _loading = true;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final catData = await ApiService.getCategories();
      _categories = catData['categories'] ?? [];

      if (_categories.isNotEmpty && _selectedCategory.isEmpty) {
        _selectedCategory = _categories[0]['name'];
      }

      await _loadProducts();
    } catch (e) {}

    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadProducts() async {
    try {
      final prodData = await ApiService.getProducts(
        category: _selectedCategory.isNotEmpty ? _selectedCategory : null,
        search: _searchQuery.isNotEmpty ? _searchQuery : null,
      );
      _products = prodData['products'] ?? [];
      if (mounted) setState(() {});
    } catch (e) {}
  }

  List<dynamic> get _filteredProducts =>
      _products.where((p) => p['category'] == _selectedCategory).toList();

  void _addCategory() {
    final lang = context.read<LangService>();
    final nameCtrl = TextEditingController();
    final iconCtrl = TextEditingController(text: '\u{1F4E6}');

    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: lang.isAr ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          title: Text(lang.t('إضافة فئة', 'Add Category')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                      labelText: lang.t('اسم الفئة', 'Category Name'))),
              const SizedBox(height: 12),
              TextField(
                  controller: iconCtrl,
                  decoration: InputDecoration(
                      labelText: lang.t('الأيقونة (إيموجي)', 'Icon (emoji)'))),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(lang.t('إلغاء', 'Cancel'))),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                await ApiService.addCategory({
                  'name': nameCtrl.text.trim(),
                  'icon': iconCtrl.text.trim(),
                });
                _selectedCategory = nameCtrl.text.trim();
                _loadData();
              },
              child: Text(lang.t('إضافة', 'Add')),
            ),
          ],
        ),
      ),
    );
  }

  void _editCategory(int id, String currentName, String currentIcon) {
    final lang = context.read<LangService>();
    final nameCtrl = TextEditingController(text: currentName);
    final iconCtrl = TextEditingController(text: currentIcon);

    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: lang.isAr ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          title: Text(lang.t('تعديل الفئة', 'Edit Category')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                      labelText: lang.t('اسم الفئة', 'Category Name'))),
              const SizedBox(height: 12),
              TextField(
                  controller: iconCtrl,
                  decoration: InputDecoration(
                      labelText: lang.t('الأيقونة (إيموجي)', 'Icon (emoji)'))),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(lang.t('إلغاء', 'Cancel'))),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                final result = await ApiService.updateCategory(id, {
                  'name': nameCtrl.text.trim(),
                  'icon': iconCtrl.text.trim(),
                });
                if (result['success'] == true) {
                  if (_selectedCategory == currentName) {
                    _selectedCategory = nameCtrl.text.trim();
                  }
                  _loadData();
                } else {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text(result['message'] ?? 'Error'),
                          backgroundColor: AppTheme.danger),
                    );
                  }
                }
              },
              child: Text(lang.t('حفظ', 'Save')),
            ),
          ],
        ),
      ),
    );
  }

  void _showCategoryOptions(int id, String name, String icon) {
    final lang = context.read<LangService>();
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: lang.isAr ? TextDirection.rtl : TextDirection.ltr,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit),
                title: Text(lang.t('تعديل', 'Edit')),
                onTap: () {
                  Navigator.pop(ctx);
                  _editCategory(id, name, icon);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete, color: AppTheme.danger),
                title: Text(lang.t('حذف', 'Delete'),
                    style: const TextStyle(color: AppTheme.danger)),
                onTap: () {
                  Navigator.pop(ctx);
                  _deleteCategory(id, name);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCategoryManagement() {
    final lang = context.read<LangService>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Directionality(
        textDirection: lang.isAr ? TextDirection.rtl : TextDirection.ltr,
        child: DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.3,
          maxChildSize: 0.85,
          expand: false,
          builder: (_, scrollCtrl) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Text(lang.t('إدارة الفئات', 'Manage Categories'),
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              Divider(color: Theme.of(context).dividerColor, height: 1),
              Expanded(
                child: _categories.isEmpty
                    ? Center(
                        child: Text(
                            lang.t('لا يوجد فئات', 'No categories'),
                            style: TextStyle(color: AppTheme.textLight)))
                    : ListView.builder(
                        controller: scrollCtrl,
                        itemCount: _categories.length,
                        itemBuilder: (_, i) {
                          final cat = _categories[i];
                          final count = _products
                              .where((p) => p['category'] == cat['name'])
                              .length;
                          return ListTile(
                            leading: Text(cat['icon'] ?? '\u{1F4E6}',
                                style: const TextStyle(fontSize: 24)),
                            title: Text(cat['name'] ?? ''),
                            subtitle: Text(
                                '$count ${lang.t('منتج', 'products')}',
                                style: TextStyle(color: AppTheme.textLight)),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined,
                                      size: 20),
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    _editCategory(
                                        cat['id'],
                                        cat['name'] ?? '',
                                        cat['icon'] ?? '\u{1F4E6}');
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      size: 20, color: AppTheme.danger),
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    _deleteCategory(
                                        cat['id'], cat['name'] ?? '');
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _addCategory();
                    },
                    icon: const Icon(Icons.add),
                    label: Text(lang.t('إضافة فئة جديدة', 'Add New Category')),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _deleteCategory(int id, String name) {
    final lang = context.read<LangService>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(lang.t('حذف الفئة', 'Delete Category')),
        content: Text(lang.t('هل تريد حذف "$name"؟', 'Delete "$name"?')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(lang.t('إلغاء', 'Cancel'))),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final result = await ApiService.deleteCategory(id);
              if (result['success'] == true) {
                _selectedCategory = '';
                _loadData();
              } else {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text(result['message'] ?? 'Error'),
                        backgroundColor: AppTheme.danger),
                  );
                }
              }
            },
            child: Text(lang.t('حذف', 'Delete'),
                style: const TextStyle(color: AppTheme.danger)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteProduct(int id) async {
    await ApiService.deleteProduct(id);
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _getFullImageUrl(String path) {
    if (path.startsWith('http')) return path;
    return '${ApiConfig.baseUrl}$path';
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangService>();
    return Directionality(
      textDirection: lang.isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(lang.t('المنتجات', 'Products')),
          actions: [
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: _showCategoryManagement,
              tooltip: lang.t('إدارة الفئات', 'Manage Categories'),
            ),
            IconButton(
              icon: const Icon(Icons.category),
              onPressed: _addCategory,
              tooltip: lang.t('إضافة فئة', 'Add Category'),
            ),
          ],
        ),
        floatingActionButton: _categories.isNotEmpty
            ? FloatingActionButton(
                onPressed: () async {
                  await Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => AddEditProductScreen(
                              category: _selectedCategory)));
                  _loadData();
                },
                child: const Icon(Icons.add),
              )
            : null,
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _categories.isEmpty
                ? Center(
                    child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.category_outlined,
                          size: 64, color: AppTheme.textLight),
                      const SizedBox(height: 16),
                      Text(lang.t('أضف فئة أولاً', 'Add a category first'),
                          style: TextStyle(
                              color: AppTheme.textLight, fontSize: 16)),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _addCategory,
                        icon: const Icon(Icons.add),
                        label: Text(lang.t('إضافة فئة', 'Add Category')),
                      ),
                    ],
                  ))
                : RefreshIndicator(
                    onRefresh: _loadData,
                    child: Column(
                      children: [
                        // Categories bar
                        SizedBox(
                          height: 100,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            itemCount: _categories.length,
                            itemBuilder: (_, i) {
                              final cat = _categories[i];
                              final isSelected =
                                  cat['name'] == _selectedCategory;
                              final count = _products
                                  .where((p) => p['category'] == cat['name'])
                                  .length;
                              return GestureDetector(
                                onTap: () {
                                  setState(
                                      () => _selectedCategory = cat['name']);
                                  _loadProducts();
                                },
                                onLongPress: () =>
                                    _showCategoryOptions(cat['id'], cat['name'], cat['icon'] ?? '\u{1F4E6}'),
                                child: Container(
                                  width: 80,
                                  margin: const EdgeInsets.only(left: 8),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppTheme.primary
                                        : Theme.of(context).cardTheme.color ?? Theme.of(context).cardColor,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                        color: isSelected
                                            ? AppTheme.primary
                                            : Theme.of(context).dividerColor),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(cat['icon'] ?? '\u{1F4E6}',
                                          style: const TextStyle(fontSize: 24)),
                                      const SizedBox(height: 4),
                                      Text(cat['name'],
                                          style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: isSelected
                                                  ? Colors.white
                                                  : AppTheme.textDark),
                                          overflow: TextOverflow.ellipsis),
                                      Text('$count',
                                          style: TextStyle(
                                              fontSize: 10,
                                              color: isSelected
                                                  ? Colors.white70
                                                  : AppTheme.textLight)),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        // Search bar
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          child: TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: lang.t(
                                  'ابحث عن منتج...', 'Search product...'),
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _searchQuery = '');
                                        _loadProducts();
                                      },
                                    )
                                  : null,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                    color: Theme.of(context).dividerColor),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                    color: Theme.of(context).dividerColor),
                              ),
                              filled: true,
                              fillColor: Theme.of(context).cardTheme.color ??
                                  Theme.of(context).cardColor,
                            ),
                            onChanged: (value) {
                              setState(() => _searchQuery = value.trim());
                              _loadProducts();
                            },
                          ),
                        ),
                        // Products grid
                        Expanded(
                          child: _filteredProducts.isEmpty
                              ? Center(
                                  child: Text(
                                      lang.t('لا يوجد منتجات', 'No products'),
                                      style: TextStyle(
                                          color: AppTheme.textLight)))
                              : GridView.builder(
                                  padding: const EdgeInsets.all(12),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 10,
                                    mainAxisSpacing: 10,
                                    childAspectRatio: 0.85,
                                  ),
                                  itemCount: _filteredProducts.length,
                                  itemBuilder: (_, i) => _buildProductCard(
                                      _filteredProducts[i], lang),
                                ),
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildProductCard(Map<String, dynamic> product, LangService lang) {
    List<String> images = [];
    try {
      final parsed = jsonDecode(product['image'] ?? '[]');
      if (parsed is List) images = parsed.cast<String>();
    } catch (_) {}

    final coverIdx = product['cover_image_index'] ?? 0;
    final coverUrl = images.isNotEmpty && coverIdx < images.length
        ? _getFullImageUrl(images[coverIdx])
        : null;

    return GestureDetector(
      onTap: () => _openGallery(product, images, lang),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: coverUrl != null
                  ? CachedNetworkImage(
                      imageUrl: coverUrl,
                      httpHeaders: const {'ngrok-skip-browser-warning': 'true'},
                      fit: BoxFit.cover,
                      placeholder: (_, __) => const Center(
                          child: CircularProgressIndicator(strokeWidth: 2)),
                      errorWidget: (_, __, ___) => Icon(
                          Icons.broken_image,
                          size: 48,
                          color: AppTheme.textLight),
                    )
                  : Center(
                      child: Icon(Icons.photo_library_outlined,
                          size: 48, color: AppTheme.textLight)),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(product['name'] ?? '',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14),
                            overflow: TextOverflow.ellipsis),
                        if (images.isNotEmpty)
                          Text('${images.length} ${lang.t('صورة', 'images')}',
                              style: TextStyle(
                                  fontSize: 11, color: AppTheme.textLight)),
                      ],
                    ),
                  ),
                  PopupMenuButton(
                    iconSize: 18,
                    itemBuilder: (_) => [
                      PopupMenuItem(
                          value: 'edit', child: Text(lang.t('تعديل', 'Edit'))),
                      PopupMenuItem(
                          value: 'delete',
                          child: Text(lang.t('حذف', 'Delete'),
                              style: const TextStyle(color: AppTheme.danger))),
                    ],
                    onSelected: (v) {
                      if (v == 'edit') {
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => AddEditProductScreen(
                                    category: _selectedCategory,
                                    product: product)));
                      } else if (v == 'delete') {
                        final lang2 = context.read<LangService>();
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text(lang2.t('حذف', 'Delete')),
                            content: Text(lang2.t('حذف "${product['name']}"؟',
                                'Delete "${product['name']}"?')),
                            actions: [
                              TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: Text(lang2.t('إلغاء', 'Cancel'))),
                              TextButton(
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  _deleteProduct(product['id']);
                                },
                                child: Text(lang2.t('حذف', 'Delete'),
                                    style: const TextStyle(
                                        color: AppTheme.danger)),
                              ),
                            ],
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openGallery(
      Map<String, dynamic> product, List<String> images, LangService lang) {
    if (images.isEmpty) return;
    Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => GalleryScreen(
            title: product['name'] ?? '',
            images: images.map((p) => _getFullImageUrl(p)).toList(),
          ),
        ));
  }
}

// Gallery viewer
class GalleryScreen extends StatelessWidget {
  final String title;
  final List<String> images;
  const GalleryScreen({super.key, required this.title, required this.images});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(title),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
                child: Text('${images.length} photos',
                    style: const TextStyle(color: Colors.white70))),
          ),
        ],
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(4),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3, crossAxisSpacing: 4, mainAxisSpacing: 4),
        itemCount: images.length,
        itemBuilder: (_, i) => GestureDetector(
          onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      FullImageViewer(images: images, initialIndex: i))),
          child: CachedNetworkImage(
            imageUrl: images[i],
            httpHeaders: const {'ngrok-skip-browser-warning': 'true'},
            fit: BoxFit.cover,
            placeholder: (_, __) => Container(color: Colors.grey[900]),
            errorWidget: (_, __, ___) => Container(
                color: Colors.grey[900],
                child: const Icon(Icons.broken_image, color: Colors.white30)),
          ),
        ),
      ),
    );
  }
}

// Full screen image viewer with swipe
class FullImageViewer extends StatefulWidget {
  final List<String> images;
  final int initialIndex;
  const FullImageViewer(
      {super.key, required this.images, required this.initialIndex});

  @override
  State<FullImageViewer> createState() => _FullImageViewerState();
}

class _FullImageViewerState extends State<FullImageViewer> {
  late PageController _controller;
  late int _currentIndex;
  final List<TransformationController> _transformControllers = [];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
    for (int i = 0; i < widget.images.length; i++) {
      _transformControllers.add(TransformationController());
    }
  }

  void _handleDoubleTap(int index) {
    final ctrl = _transformControllers[index];
    if (ctrl.value != Matrix4.identity()) {
      ctrl.value = Matrix4.identity();
    } else {
      ctrl.value = Matrix4.identity()
        ..translate(-MediaQuery.of(context).size.width / 2, -MediaQuery.of(context).size.height / 4)
        ..scale(2.5);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text('${_currentIndex + 1} / ${widget.images.length}'),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.images.length,
        onPageChanged: (i) => setState(() => _currentIndex = i),
        itemBuilder: (_, i) => GestureDetector(
          onDoubleTap: () => _handleDoubleTap(i),
          child: InteractiveViewer(
            transformationController: _transformControllers[i],
            minScale: 0.5,
            maxScale: 5.0,
            child: Center(
              child: CachedNetworkImage(
                imageUrl: widget.images[i],
                httpHeaders: const {'ngrok-skip-browser-warning': 'true'},
                fit: BoxFit.contain,
                placeholder: (_, __) =>
                    const CircularProgressIndicator(color: Colors.white),
                errorWidget: (_, __, ___) => const Icon(Icons.broken_image,
                    color: Colors.white30, size: 64),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    for (final c in _transformControllers) {
      c.dispose();
    }
    super.dispose();
  }
}

// Add/Edit Product Screen
class AddEditProductScreen extends StatefulWidget {
  final String category;
  final Map<String, dynamic>? product;
  const AddEditProductScreen({super.key, required this.category, this.product});

  @override
  State<AddEditProductScreen> createState() => _AddEditProductScreenState();
}

class _AddEditProductScreenState extends State<AddEditProductScreen> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _picker = ImagePicker();
  List<String> _existingImages = [];
  final List<File> _newImages = [];
  int _coverIndex = 0;
  bool _loading = false;

  bool get isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      _nameController.text = widget.product!['name'] ?? '';
      _descController.text = widget.product!['description'] ?? '';
      _coverIndex = widget.product!['cover_image_index'] ?? 0;
      try {
        final parsed = jsonDecode(widget.product!['image'] ?? '[]');
        if (parsed is List) _existingImages = parsed.cast<String>();
      } catch (_) {}
    }
  }

  Future<void> _pickImages() async {
    final files =
        await _picker.pickMultiImage(imageQuality: 60, maxWidth: 1280);
    if (files.isNotEmpty) {
      setState(() {
        _newImages.addAll(files.map((f) => File(f.path)));
      });
    }
  }

  int get _totalImages => _existingImages.length + _newImages.length;

  void _removeImage(int index) {
    setState(() {
      if (index < _existingImages.length) {
        _existingImages.removeAt(index);
      } else {
        _newImages.removeAt(index - _existingImages.length);
      }
      if (_coverIndex >= _totalImages) _coverIndex = 0;
    });
  }

  String _getFullUrl(String path) {
    if (path.startsWith('http')) return path;
    return '${ApiConfig.baseUrl}$path';
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    setState(() => _loading = true);

    try {
      Map<String, dynamic> result;
      if (isEditing) {
        result = await ApiService.updateProduct(
          id: widget.product!['id'],
          name: name,
          description: _descController.text.trim(),
          category: widget.category,
          coverImageIndex: _coverIndex,
          existingImages: _existingImages,
          newImages: _newImages,
        );
      } else {
        result = await ApiService.addProduct(
          name: name,
          description: _descController.text.trim(),
          category: widget.category,
          coverImageIndex: _coverIndex,
          images: _newImages,
        );
      }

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
          SnackBar(
              content: Text('Error: $e'), backgroundColor: AppTheme.danger),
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
              ? lang.t('تعديل المنتج', 'Edit Product')
              : lang.t('إضافة منتج', 'Add Product')),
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
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: lang.t('اسم المنتج *', 'Product Name *'),
                prefixIcon: const Icon(Icons.label_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: lang.t('الوصف', 'Description'),
                prefixIcon: const Icon(Icons.description_outlined),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(lang.t('الصور', 'Images'),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: _pickImages,
                  icon: const Icon(Icons.add_photo_alternate, size: 20),
                  label: Text(lang.t('إضافة صور', 'Add Images')),
                  style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_totalImages > 0)
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8),
                itemCount: _totalImages,
                itemBuilder: (_, i) {
                  final isCover = i == _coverIndex;
                  Widget imageWidget;

                  if (i < _existingImages.length) {
                    imageWidget = CachedNetworkImage(
                      imageUrl: _getFullUrl(_existingImages[i]),
                      httpHeaders: const {'ngrok-skip-browser-warning': 'true'},
                      fit: BoxFit.cover,
                    );
                  } else {
                    imageWidget = Image.file(
                        _newImages[i - _existingImages.length],
                        fit: BoxFit.cover);
                  }

                  return Stack(
                    children: [
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: imageWidget,
                        ),
                      ),
                      if (isCover)
                        Positioned(
                          top: 4,
                          left: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.primary,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(lang.t('غلاف', 'Cover'),
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 10)),
                          ),
                        ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () => _removeImage(i),
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: const BoxDecoration(
                                color: AppTheme.danger, shape: BoxShape.circle),
                            child: const Icon(Icons.close,
                                size: 14, color: Colors.white),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 4,
                        left: 4,
                        child: GestureDetector(
                          onTap: () => setState(() => _coverIndex = i),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color:
                                  isCover ? AppTheme.primary : Colors.black54,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(isCover ? '\u2605' : '\u2606',
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 14)),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              )
            else
              Container(
                height: 120,
                decoration: BoxDecoration(
                  border: Border.all(
                      color: Theme.of(context).dividerColor, style: BorderStyle.solid),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_photo_alternate_outlined,
                          size: 40, color: AppTheme.textLight),
                      const SizedBox(height: 8),
                      Text(lang.t('اضغط لإضافة صور', 'Tap to add images'),
                          style: TextStyle(color: AppTheme.textLight)),
                    ],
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
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }
}
