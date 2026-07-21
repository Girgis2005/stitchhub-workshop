import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/lang_service.dart';
import '../config/theme.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  List<dynamic> _orders = [];
  Map<String, dynamic> _stats = {};
  bool _loading = true;
  final _searchController = TextEditingController();
  String? _statusFilter;
  String? _priorityFilter;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        ApiService.getOrders(
          search: _searchController.text.isNotEmpty ? _searchController.text : null,
          status: _statusFilter,
          priority: _priorityFilter,
        ),
        ApiService.getOrderStats(),
      ]);
      if (mounted) {
        setState(() {
          _orders = results[0]['orders'] ?? [];
          _stats = results[1]['stats'] ?? results[1];
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadOrders() async {
    setState(() => _loading = true);
    try {
      final data = await ApiService.getOrders(
        search: _searchController.text.isNotEmpty ? _searchController.text : null,
        status: _statusFilter,
        priority: _priorityFilter,
      );
      if (mounted) {
        setState(() {
          _orders = data['orders'] ?? [];
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _deleteOrder(int id) async {
    try {
      await ApiService.deleteOrder(id);
      _loadData();
    } catch (e) {
      // ignore
    }
  }

  void _confirmDelete(int id, String description) {
    final lang = context.read<LangService>();
    final label = description.length > 30 ? '${description.substring(0, 30)}...' : description;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(lang.t('تأكيد الحذف', 'Confirm Delete')),
        content: Text(lang.t('هل تريد حذف "$label"؟', 'Delete "$label"?')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(lang.t('إلغاء', 'Cancel')),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteOrder(id);
            },
            child: Text(lang.t('حذف', 'Delete'),
                style: const TextStyle(color: AppTheme.danger)),
          ),
        ],
      ),
    );
  }

  Future<void> _changeStatus(int id, String newStatus) async {
    try {
      await ApiService.updateOrder(id, {'status': newStatus});
      _loadData();
    } catch (e) {
      // ignore
    }
  }

  void _showChangeStatusSheet(int id) {
    final lang = context.read<LangService>();
    final statuses = [
      {'value': 'new', 'label_ar': 'جديد', 'label_en': 'New', 'color': Colors.orange},
      {'value': 'in_progress', 'label_ar': 'قيد التنفيذ', 'label_en': 'In Progress', 'color': Colors.indigo},
      {'value': 'ready', 'label_ar': 'جاهز', 'label_en': 'Ready', 'color': Colors.green},
      {'value': 'delivered', 'label_ar': 'تم التسليم', 'label_en': 'Delivered', 'color': Colors.teal},
      {'value': 'cancelled', 'label_ar': 'ملغي', 'label_en': 'Cancelled', 'color': Colors.grey},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Directionality(
        textDirection: lang.isAr ? TextDirection.rtl : TextDirection.ltr,
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color ?? Theme.of(context).cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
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
              Text(lang.t('تعديل الحالة', 'Change Status'),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              ...statuses.map((s) => ListTile(
                leading: CircleAvatar(
                  radius: 16,
                  backgroundColor: (s['color'] as Color).withValues(alpha: 0.15),
                  child: Icon(Icons.circle, size: 12, color: s['color'] as Color),
                ),
                title: Text(lang.t(s['label_ar'] as String, s['label_en'] as String)),
                onTap: () {
                  Navigator.pop(context);
                  _changeStatus(id, s['value'] as String);
                },
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              )),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(String? status) {
    switch (status) {
      case 'new': return Colors.orange;
      case 'in_progress': return Colors.indigo;
      case 'ready': return Colors.green;
      case 'delivered': return Colors.teal;
      case 'cancelled': return Colors.grey;
      default: return Colors.orange;
    }
  }

  String _getStatusLabel(String? status, LangService lang) {
    switch (status) {
      case 'new': return lang.t('جديد', 'New');
      case 'in_progress': return lang.t('قيد التنفيذ', 'In Progress');
      case 'ready': return lang.t('جاهز', 'Ready');
      case 'delivered': return lang.t('تم التسليم', 'Delivered');
      case 'cancelled': return lang.t('ملغي', 'Cancelled');
      default: return lang.t('جديد', 'New');
    }
  }

  Color _getPriorityColor(String? priority) {
    switch (priority) {
      case 'low': return Colors.grey;
      case 'normal': return Colors.blue;
      case 'high': return Colors.orange;
      case 'urgent': return Colors.red;
      default: return Colors.blue;
    }
  }

  Widget _buildDeadlineWidget(String? deadline, LangService lang) {
    if (deadline == null || deadline.isEmpty) {
      return Text(lang.t('بدون موعد', 'No deadline'),
          style: TextStyle(fontSize: 12, color: AppTheme.textLight));
    }

    try {
      final deadlineDate = DateTime.parse(deadline);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final deadDay = DateTime(deadlineDate.year, deadlineDate.month, deadlineDate.day);
      final diff = deadDay.difference(today).inDays;

      if (diff < 0) {
        return Text(
          lang.t('متأخر ${-diff} يوم', 'Overdue ${-diff} days'),
          style: const TextStyle(fontSize: 12, color: AppTheme.danger, fontWeight: FontWeight.bold),
        );
      } else if (diff == 0) {
        return Text(
          lang.t('اليوم!', 'Today!'),
          style: const TextStyle(fontSize: 12, color: AppTheme.danger, fontWeight: FontWeight.bold),
        );
      } else if (diff <= 3) {
        return Text(
          lang.t('فاضل $diff يوم', '$diff days left'),
          style: const TextStyle(fontSize: 12, color: AppTheme.danger),
        );
      } else if (diff <= 7) {
        return Text(
          lang.t('فاضل $diff يوم', '$diff days left'),
          style: const TextStyle(fontSize: 12, color: AppTheme.warning),
        );
      } else {
        return Text(
          lang.t('فاضل $diff يوم', '$diff days left'),
          style: const TextStyle(fontSize: 12, color: AppTheme.success),
        );
      }
    } catch (_) {
      return Text(deadline, style: TextStyle(fontSize: 12, color: AppTheme.textLight));
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LangService>();
    return Directionality(
      textDirection: lang.isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(lang.t('الطلبات', 'Orders')),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () async {
            await Navigator.push(context,
                MaterialPageRoute(builder: (_) => const AddEditOrderScreen()));
            _loadData();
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
                  const Text('📋', style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(lang.t('الطلبات', 'Orders'),
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        Text(lang.t('إدارة ومتابعة الطلبات', 'Manage and track orders'),
                            style: TextStyle(color: AppTheme.textLight, fontSize: 13)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Stats bar
            _buildStatsBar(lang),
            // Search + Filter
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: lang.t('ابحث عن طلب...', 'Search orders...'),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _loadOrders();
                          })
                      : null,
                ),
                onChanged: (v) => _loadOrders(),
              ),
            ),
            // Priority filter chips
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildPriorityChip(null, lang.t('الكل', 'All'), Colors.blue, lang),
                    const SizedBox(width: 6),
                    _buildPriorityChip('normal', lang.t('عادي', 'Normal'), Colors.blue, lang),
                    const SizedBox(width: 6),
                    _buildPriorityChip('high', lang.t('مهم', 'High'), Colors.orange, lang),
                    const SizedBox(width: 6),
                    _buildPriorityChip('urgent', lang.t('عاجل', 'Urgent'), Colors.red, lang),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Orders list
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _orders.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('📋', style: TextStyle(fontSize: 48)),
                              const SizedBox(height: 16),
                              Text(lang.t('لا يوجد طلبات حتى الآن', 'No orders yet'),
                                  style: TextStyle(color: AppTheme.textLight, fontSize: 16)),
                              const SizedBox(height: 8),
                              Text(lang.t('ابدأ بإضافة طلب جديد', 'Start by adding a new order'),
                                  style: TextStyle(color: AppTheme.textLight, fontSize: 13)),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => _loadData(),
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            itemCount: _orders.length,
                            itemBuilder: (_, i) => _buildOrderCard(_orders[i], lang),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsBar(LangService lang) {
    final allCount = _stats['total'] ?? 0;
    final newCount = _stats['new'] ?? 0;
    final inProgressCount = _stats['in_progress'] ?? 0;
    final readyCount = _stats['ready'] ?? 0;
    final deliveredCount = _stats['delivered'] ?? 0;
    final overdueCount = _stats['overdue'] ?? 0;

    final items = [
      _StatItem(lang.t('الكل', 'All'), allCount, Colors.blue, null),
      _StatItem(lang.t('جديد', 'New'), newCount, Colors.orange, 'new'),
      _StatItem(lang.t('قيد التنفيذ', 'In Progress'), inProgressCount, Colors.indigo, 'in_progress'),
      _StatItem(lang.t('جاهز', 'Ready'), readyCount, Colors.green, 'ready'),
      _StatItem(lang.t('تم التسليم', 'Delivered'), deliveredCount, Colors.teal, 'delivered'),
      _StatItem(lang.t('متأخر', 'Overdue'), overdueCount, Colors.red, 'overdue'),
    ];

    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        itemCount: items.length,
        itemBuilder: (_, i) {
          final item = items[i];
          final isSelected = (item.filterValue == null && _statusFilter == null) ||
              (_statusFilter == item.filterValue);
          return GestureDetector(
            onTap: () {
              setState(() {
                if (item.filterValue == null) {
                  _statusFilter = null;
                } else if (item.filterValue == 'overdue') {
                  _statusFilter = null;
                } else {
                  _statusFilter = _statusFilter == item.filterValue ? null : item.filterValue;
                }
              });
              _loadOrders();
            },
            child: Container(
              width: 90,
              margin: EdgeInsets.only(right: i < items.length - 1 ? 8 : 0),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected
                    ? item.color.withValues(alpha: 0.15)
                    : (Theme.of(context).cardTheme.color ?? Theme.of(context).cardColor),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? item.color : Theme.of(context).dividerColor,
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('${item.count}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: item.color,
                      )),
                  const SizedBox(height: 2),
                  Text(item.label,
                      style: TextStyle(fontSize: 10, color: AppTheme.textLight),
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPriorityChip(String? value, String label, Color color, LangService lang) {
    final isSelected = _priorityFilter == value;
    return FilterChip(
      label: Text(label, style: TextStyle(
        fontSize: 12,
        color: isSelected ? Colors.white : color,
      )),
      selected: isSelected,
      onSelected: (_) {
        setState(() => _priorityFilter = isSelected ? null : value);
        _loadOrders();
      },
      selectedColor: color,
      backgroundColor: color.withValues(alpha: 0.1),
      checkmarkColor: Colors.white,
      side: BorderSide(color: color.withValues(alpha: 0.3)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order, LangService lang) {
    final status = order['status']?.toString() ?? 'new';
    final priority = order['priority']?.toString() ?? 'normal';
    final description = order['description']?.toString() ?? '';
    final clientName = order['client_name']?.toString() ?? '';
    final placeName = order['place_name']?.toString() ?? '';
    final deadline = order['deadline']?.toString();
    final price = order['price'];
    final paid = order['paid'];
    final priceNum = (price is num) ? price.toDouble() : double.tryParse(price?.toString() ?? '') ?? 0.0;
    final paidNum = (paid is num) ? paid.toDouble() : double.tryParse(paid?.toString() ?? '') ?? 0.0;
    final remaining = priceNum - paidNum;

    return GestureDetector(
      onTap: () => _showOrderDetails(order, lang),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color ?? Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: status badge + priority dot
            Row(
              children: [
                // Priority dot
                Container(
                  width: 10, height: 10,
                  decoration: BoxDecoration(
                    color: _getPriorityColor(priority),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: _getStatusColor(status).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _getStatusLabel(status, lang),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _getStatusColor(status),
                    ),
                  ),
                ),
                const Spacer(),
                // Deadline
                _buildDeadlineWidget(deadline, lang),
              ],
            ),
            const SizedBox(height: 10),
            // Description
            if (description.isNotEmpty)
              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
            const SizedBox(height: 8),
            // Client + Place row
            if (clientName.isNotEmpty || placeName.isNotEmpty)
              Row(
                children: [
                  if (clientName.isNotEmpty) ...[
                    Icon(Icons.person_outline, size: 14, color: AppTheme.textLight),
                    const SizedBox(width: 4),
                    Text(clientName,
                        style: TextStyle(fontSize: 12, color: AppTheme.textLight)),
                    const SizedBox(width: 12),
                  ],
                  if (placeName.isNotEmpty) ...[
                    Icon(Icons.place_outlined, size: 14, color: AppTheme.textLight),
                    const SizedBox(width: 4),
                    Text(placeName,
                        style: TextStyle(fontSize: 12, color: AppTheme.textLight)),
                  ],
                ],
              ),
            // Price info
            if (priceNum > 0) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      lang.t(
                        'المبلغ: ${priceNum.toStringAsFixed(0)} | المدفوع: ${paidNum.toStringAsFixed(0)} | الباقي: ${remaining.toStringAsFixed(0)}',
                        'Total: ${priceNum.toStringAsFixed(0)} | Paid: ${paidNum.toStringAsFixed(0)} | Due: ${remaining.toStringAsFixed(0)}',
                      ),
                      style: TextStyle(fontSize: 11, color: AppTheme.textLight),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showOrderDetails(Map<String, dynamic> order, LangService lang) {
    final status = order['status']?.toString() ?? 'new';
    final priority = order['priority']?.toString() ?? 'normal';
    final description = order['description']?.toString() ?? '';
    final clientName = order['client_name']?.toString() ?? '';
    final placeName = order['place_name']?.toString() ?? '';
    final deadline = order['deadline']?.toString();
    final notes = order['notes']?.toString() ?? '';
    final price = order['price'];
    final paid = order['paid'];
    final priceNum = (price is num) ? price.toDouble() : double.tryParse(price?.toString() ?? '') ?? 0.0;
    final paidNum = (paid is num) ? paid.toDouble() : double.tryParse(paid?.toString() ?? '') ?? 0.0;
    final remaining = priceNum - paidNum;

    String priorityLabel;
    switch (priority) {
      case 'low': priorityLabel = lang.t('منخفض', 'Low'); break;
      case 'normal': priorityLabel = lang.t('عادي', 'Normal'); break;
      case 'high': priorityLabel = lang.t('مهم', 'High'); break;
      case 'urgent': priorityLabel = lang.t('عاجل', 'Urgent'); break;
      default: priorityLabel = lang.t('عادي', 'Normal');
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Directionality(
        textDirection: lang.isAr ? TextDirection.rtl : TextDirection.ltr,
        child: Container(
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle
                Center(
                  child: Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Status + Priority row
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: _getStatusColor(status).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _getStatusLabel(status, lang),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _getStatusColor(status),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: _getPriorityColor(priority).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8, height: 8,
                            decoration: BoxDecoration(
                              color: _getPriorityColor(priority),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(priorityLabel,
                              style: TextStyle(fontSize: 12, color: _getPriorityColor(priority))),
                        ],
                      ),
                    ),
                    const Spacer(),
                    // Close button
                    InkWell(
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
                  ],
                ),
                const SizedBox(height: 20),
                // Description
                if (description.isNotEmpty) ...[
                  Text(lang.t('الوصف', 'Description'),
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textLight)),
                  const SizedBox(height: 6),
                  Text(description, style: const TextStyle(fontSize: 15)),
                  const SizedBox(height: 16),
                ],
                // Client
                if (clientName.isNotEmpty)
                  _detailRow('👤', lang.t('العميل', 'Client'), clientName),
                // Place
                if (placeName.isNotEmpty)
                  _detailRow('📍', lang.t('المكان', 'Place'), placeName),
                // Deadline
                if (deadline != null && deadline.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        const Text('📅', style: TextStyle(fontSize: 18)),
                        const SizedBox(width: 12),
                        Text('${lang.t('الموعد', 'Deadline')}: ',
                            style: TextStyle(color: AppTheme.textLight, fontSize: 14)),
                        Text(deadline.split('T').first,
                            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                        const SizedBox(width: 8),
                        _buildDeadlineWidget(deadline, lang),
                      ],
                    ),
                  ),
                // Price info
                if (priceNum > 0) ...[
                  const SizedBox(height: 12),
                  Text(lang.t('المعلومات المالية', 'FINANCIAL INFO'),
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textLight, letterSpacing: 0.5)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(child: _priceColumn(lang.t('المبلغ', 'Total'), priceNum, AppTheme.primary)),
                        Expanded(child: _priceColumn(lang.t('المدفوع', 'Paid'), paidNum, AppTheme.success)),
                        Expanded(child: _priceColumn(lang.t('الباقي', 'Due'), remaining, remaining > 0 ? AppTheme.danger : AppTheme.success)),
                      ],
                    ),
                  ),
                ],
                // Notes
                if (notes.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(lang.t('ملاحظات', 'Notes'),
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textLight)),
                  const SizedBox(height: 6),
                  Text(notes, style: const TextStyle(fontSize: 14)),
                ],
                const SizedBox(height: 24),
                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _showChangeStatusSheet(order['id']);
                        },
                        icon: const Icon(Icons.swap_horiz, size: 18),
                        label: Text(lang.t('تعديل حالة', 'Status'), style: const TextStyle(fontSize: 12)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          Navigator.push(context, MaterialPageRoute(
                            builder: (_) => AddEditOrderScreen(order: order),
                          )).then((_) => _loadData());
                        },
                        icon: const Icon(Icons.edit, size: 18),
                        label: Text(lang.t('تعديل', 'Edit'), style: const TextStyle(fontSize: 12)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.warning,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _confirmDelete(order['id'], description);
                        },
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: Text(lang.t('حذف', 'Delete'), style: const TextStyle(fontSize: 12)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.danger,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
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
          ),
        ),
      ),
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
                style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
          ),
        ],
      ),
    );
  }

  Widget _priceColumn(String label, double value, Color color) {
    return Column(
      children: [
        Text(value.toStringAsFixed(0),
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 11, color: AppTheme.textLight)),
      ],
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}

class _StatItem {
  final String label;
  final dynamic count;
  final Color color;
  final String? filterValue;
  _StatItem(this.label, this.count, this.color, this.filterValue);
}

// ====== Add/Edit Order Screen ======
class AddEditOrderScreen extends StatefulWidget {
  final Map<String, dynamic>? order;
  const AddEditOrderScreen({super.key, this.order});

  @override
  State<AddEditOrderScreen> createState() => _AddEditOrderScreenState();
}

class _AddEditOrderScreenState extends State<AddEditOrderScreen> {
  final _descController = TextEditingController();
  final _priceController = TextEditingController();
  final _paidController = TextEditingController();
  final _notesController = TextEditingController();
  bool _loading = false;

  int? _selectedClientId;
  int? _selectedPlaceId;
  String _priority = 'normal';
  DateTime? _deadline;

  List<dynamic> _clients = [];
  List<dynamic> _places = [];
  bool _loadingDropdowns = true;

  bool get isEditing => widget.order != null;

  @override
  void initState() {
    super.initState();
    _loadDropdowns();
    if (isEditing) {
      final o = widget.order!;
      _descController.text = o['description']?.toString() ?? '';
      _priceController.text = (o['price'] != null && o['price'] != 0) ? o['price'].toString() : '';
      _paidController.text = (o['paid'] != null && o['paid'] != 0) ? o['paid'].toString() : '';
      _notesController.text = o['notes']?.toString() ?? '';
      _selectedClientId = o['client_id'];
      _selectedPlaceId = o['place_id'];
      _priority = o['priority']?.toString() ?? 'normal';
      if (o['deadline'] != null && o['deadline'].toString().isNotEmpty) {
        try {
          _deadline = DateTime.parse(o['deadline'].toString());
        } catch (_) {}
      }
    }
  }

  Future<void> _loadDropdowns() async {
    try {
      final results = await Future.wait([
        ApiService.getClients(),
        ApiService.getPlaces(),
      ]);
      if (mounted) {
        setState(() {
          _clients = results[0]['clients'] ?? [];
          _places = results[1]['places'] ?? [];
          _loadingDropdowns = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loadingDropdowns = false);
    }
  }

  Future<void> _pickDate() async {
    final lang = context.read<LangService>();
    final picked = await showDatePicker(
      context: context,
      initialDate: _deadline ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
      locale: lang.isAr ? const Locale('ar') : const Locale('en'),
    );
    if (picked != null && mounted) {
      setState(() => _deadline = picked);
    }
  }

  Future<void> _save() async {
    final lang = context.read<LangService>();
    final desc = _descController.text.trim();

    if (desc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(lang.t('يرجى إدخال وصف الطلب', 'Order description is required')),
          backgroundColor: AppTheme.danger,
        ),
      );
      return;
    }

    setState(() => _loading = true);

    final data = <String, dynamic>{
      'description': desc,
      'priority': _priority,
    };

    if (_selectedClientId != null) data['client_id'] = _selectedClientId;
    if (_selectedPlaceId != null) data['place_id'] = _selectedPlaceId;

    final priceText = _priceController.text.trim();
    if (priceText.isNotEmpty) data['price'] = double.tryParse(priceText) ?? 0;

    final paidText = _paidController.text.trim();
    if (paidText.isNotEmpty) data['paid'] = double.tryParse(paidText) ?? 0;

    if (_deadline != null) {
      data['deadline'] = _deadline!.toIso8601String().split('T').first;
    }

    final notesText = _notesController.text.trim();
    if (notesText.isNotEmpty) data['notes'] = notesText;

    try {
      final result = isEditing
          ? await ApiService.updateOrder(widget.order!['id'], data)
          : await ApiService.addOrder(data);

      if (!mounted) return;

      if (result['success'] == true || result['order'] != null) {
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message']?.toString() ?? 'Error'),
            backgroundColor: AppTheme.danger,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Connection error'),
            backgroundColor: AppTheme.danger,
          ),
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
              ? lang.t('تعديل الطلب', 'Edit Order')
              : lang.t('طلب جديد', 'New Order')),
          actions: [
            TextButton(
              onPressed: _loading ? null : _save,
              child: _loading
                  ? const SizedBox(
                      width: 20, height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text(lang.t('حفظ', 'Save'),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        body: _loadingDropdowns
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Header
                  Row(
                    children: [
                      Text(isEditing ? '✏️' : '📋', style: const TextStyle(fontSize: 24)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isEditing
                                  ? lang.t('تعديل الطلب', 'Edit Order')
                                  : lang.t('طلب جديد', 'New Order'),
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              lang.t('أدخل تفاصيل الطلب', 'Enter order details'),
                              style: TextStyle(color: AppTheme.textLight, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Description
                  TextField(
                    controller: _descController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: lang.t('وصف الطلب *', 'Order Description *'),
                      prefixIcon: const Padding(
                        padding: EdgeInsets.only(bottom: 48),
                        child: Icon(Icons.description_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Client dropdown
                  DropdownButtonFormField<int>(
                    value: _selectedClientId != null &&
                            _clients.any((c) => c['id'] == _selectedClientId)
                        ? _selectedClientId
                        : null,
                    decoration: InputDecoration(
                      labelText: lang.t('اختيار العميل', 'Select Client'),
                      prefixIcon: const Icon(Icons.person_outline),
                    ),
                    hint: Text(lang.t('بدون عميل', 'No client')),
                    isExpanded: true,
                    items: [
                      DropdownMenuItem<int>(
                        value: null,
                        child: Text(lang.t('بدون عميل', 'No client')),
                      ),
                      ..._clients.map((c) => DropdownMenuItem<int>(
                            value: c['id'] as int,
                            child: Text(c['name']?.toString() ?? ''),
                          )),
                    ],
                    onChanged: (v) => setState(() => _selectedClientId = v),
                  ),
                  const SizedBox(height: 12),
                  // Place dropdown
                  DropdownButtonFormField<int>(
                    value: _selectedPlaceId != null &&
                            _places.any((p) => p['id'] == _selectedPlaceId)
                        ? _selectedPlaceId
                        : null,
                    decoration: InputDecoration(
                      labelText: lang.t('اختيار المكان', 'Select Place'),
                      prefixIcon: const Icon(Icons.place_outlined),
                    ),
                    hint: Text(lang.t('بدون مكان', 'No place')),
                    isExpanded: true,
                    items: [
                      DropdownMenuItem<int>(
                        value: null,
                        child: Text(lang.t('بدون مكان', 'No place')),
                      ),
                      ..._places.map((p) => DropdownMenuItem<int>(
                            value: p['id'] as int,
                            child: Text(p['name']?.toString() ?? ''),
                          )),
                    ],
                    onChanged: (v) => setState(() => _selectedPlaceId = v),
                  ),
                  const SizedBox(height: 12),
                  // Price + Paid row
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _priceController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: lang.t('السعر', 'Price'),
                            prefixIcon: const Icon(Icons.attach_money),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _paidController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: lang.t('المدفوع', 'Paid'),
                            prefixIcon: const Icon(Icons.payment),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Priority dropdown
                  DropdownButtonFormField<String>(
                    value: _priority,
                    decoration: InputDecoration(
                      labelText: lang.t('الأولوية', 'Priority'),
                      prefixIcon: const Icon(Icons.flag_outlined),
                    ),
                    items: [
                      DropdownMenuItem(value: 'normal', child: Text(lang.t('عادي', 'Normal'))),
                      DropdownMenuItem(value: 'high', child: Text(lang.t('مهم', 'High'))),
                      DropdownMenuItem(value: 'urgent', child: Text(lang.t('عاجل', 'Urgent'))),
                    ],
                    onChanged: (v) => setState(() => _priority = v ?? 'normal'),
                  ),
                  const SizedBox(height: 12),
                  // Deadline
                  InkWell(
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: lang.t('الموعد النهائي', 'Deadline'),
                        prefixIcon: const Icon(Icons.calendar_today_outlined),
                        suffixIcon: _deadline != null
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () => setState(() => _deadline = null),
                              )
                            : null,
                      ),
                      child: Text(
                        _deadline != null
                            ? '${_deadline!.year}-${_deadline!.month.toString().padLeft(2, '0')}-${_deadline!.day.toString().padLeft(2, '0')}'
                            : lang.t('اختر تاريخ', 'Select date'),
                        style: TextStyle(
                          color: _deadline != null ? null : AppTheme.textLight,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Notes
                  TextField(
                    controller: _notesController,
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
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _save,
                      child: _loading
                          ? const SizedBox(
                              width: 24, height: 24,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text(isEditing
                              ? lang.t('حفظ التعديلات', 'Save Changes')
                              : lang.t('حفظ الطلب', 'Save Order')),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  @override
  void dispose() {
    _descController.dispose();
    _priceController.dispose();
    _paidController.dispose();
    _notesController.dispose();
    super.dispose();
  }
}
