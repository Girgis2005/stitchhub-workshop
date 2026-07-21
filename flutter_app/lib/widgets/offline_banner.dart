import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/lang_service.dart';
import '../services/offline_service.dart';

class OfflineBanner extends StatefulWidget {
  final VoidCallback? onSync;

  const OfflineBanner({super.key, this.onSync});

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends State<OfflineBanner> {
  bool _isOffline = false;
  int _pendingCount = 0;
  bool _syncing = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _check();
    // Re-check connectivity every 15 seconds
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _check());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    try {
      final online = await OfflineService.isOnline();
      final pending = await OfflineService.getPendingChangesCount();
      if (mounted) {
        setState(() {
          _isOffline = !online;
          _pendingCount = pending;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isOffline = true);
    }
  }

  Future<void> _sync() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    try {
      final synced = await OfflineService.syncPendingChanges();
      if (mounted) {
        await _check();
        if (synced > 0) {
          widget.onSync?.call();
        }
      }
    } catch (_) {
      // ignore
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show nothing if online and no pending changes
    if (!_isOffline && _pendingCount == 0) return const SizedBox.shrink();

    final lang = context.watch<LangService>();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: _isOffline ? const Color(0xFFF59E0B) : const Color(0xFF3B82F6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            Icon(
              _isOffline ? Icons.cloud_off : Icons.cloud_upload,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_isOffline)
                    Text(
                      lang.t(
                        '\u0623\u0646\u062a \u063a\u064a\u0631 \u0645\u062a\u0635\u0644 \u0628\u0627\u0644\u0625\u0646\u062a\u0631\u0646\u062a',
                        'You are offline',
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  if (_pendingCount > 0)
                    Text(
                      lang.t(
                        '$_pendingCount \u062a\u0639\u062f\u064a\u0644\u0627\u062a \u0641\u064a \u0627\u0644\u0627\u0646\u062a\u0638\u0627\u0631',
                        '$_pendingCount pending changes',
                      ),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
            // Show sync button when online + pending changes exist
            if (!_isOffline && _pendingCount > 0)
              _syncing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    )
                  : InkWell(
                      onTap: _sync,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          lang.t('\u0645\u0632\u0627\u0645\u0646\u0629', 'Sync'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
          ],
        ),
      ),
    );
  }
}
