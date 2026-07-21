import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import '../config/api_config.dart';

class UpdateService {
  static const String currentVersion = '2.1.3';
  static const int currentBuild = 11;

  static Future<Map<String, dynamic>?> checkForUpdate() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/app-version'),
        headers: {'ngrok-skip-browser-warning': 'true'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final serverBuild = data['build'] ?? 1;
        if (serverBuild > currentBuild) {
          return data;
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<void> downloadAndInstall(
    BuildContext context,
    String downloadUrl,
    String version, {
    Function(double)? onProgress,
  }) async {
    try {
      final fullUrl = downloadUrl.startsWith('http')
          ? downloadUrl
          : '${ApiConfig.baseUrl}$downloadUrl';

      final request = http.Request('GET', Uri.parse(fullUrl));
      request.headers['ngrok-skip-browser-warning'] = 'true';
      final response = await http.Client().send(request);

      final contentLength = response.contentLength ?? 0;
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/stitchhub_$version.apk');

      final sink = file.openWrite();
      int received = 0;

      await response.stream.forEach((chunk) {
        sink.add(chunk);
        received += chunk.length;
        if (contentLength > 0 && onProgress != null) {
          onProgress(received / contentLength);
        }
      });

      await sink.close();

      // Open APK for installation
      await OpenFilex.open(file.path);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  static void showUpdateDialog(BuildContext context, Map<String, dynamic> updateInfo, bool isArabic) {
    final version = updateInfo['version'] ?? '';
    final forceUpdate = updateInfo['forceUpdate'] ?? false;
    final changelog = isArabic
        ? (updateInfo['changelog_ar'] ?? '')
        : (updateInfo['changelog_en'] ?? '');
    final downloadUrl = updateInfo['downloadUrl'] ?? '';

    showDialog(
      context: context,
      barrierDismissible: !forceUpdate,
      builder: (ctx) => _UpdateDialog(
        version: version,
        changelog: changelog,
        downloadUrl: downloadUrl,
        forceUpdate: forceUpdate,
        isArabic: isArabic,
      ),
    );
  }
}

class _UpdateDialog extends StatefulWidget {
  final String version;
  final String changelog;
  final String downloadUrl;
  final bool forceUpdate;
  final bool isArabic;

  const _UpdateDialog({
    required this.version,
    required this.changelog,
    required this.downloadUrl,
    required this.forceUpdate,
    required this.isArabic,
  });

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  bool _downloading = false;
  double _progress = 0;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          const Icon(Icons.system_update, color: Colors.blue),
          const SizedBox(width: 8),
          Text(widget.isArabic ? 'تحديث جديد' : 'New Update',
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.isArabic
                ? 'الإصدار ${widget.version} متاح'
                : 'Version ${widget.version} available',
            style: const TextStyle(fontSize: 16),
          ),
          if (widget.changelog.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(widget.changelog,
                style: TextStyle(color: Colors.grey[600], fontSize: 14)),
          ],
          if (_downloading) ...[
            const SizedBox(height: 16),
            LinearProgressIndicator(value: _progress),
            const SizedBox(height: 8),
            Text('${(_progress * 100).toInt()}%',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ],
      ),
      actions: _downloading
          ? null
          : [
              if (!widget.forceUpdate)
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(widget.isArabic ? 'لاحقاً' : 'Later'),
                ),
              ElevatedButton(
                onPressed: () async {
                  setState(() => _downloading = true);
                  await UpdateService.downloadAndInstall(
                    context,
                    widget.downloadUrl,
                    widget.version,
                    onProgress: (p) {
                      if (mounted) setState(() => _progress = p);
                    },
                  );
                  if (mounted) Navigator.pop(context);
                },
                child: Text(widget.isArabic ? 'تحديث الآن' : 'Update Now'),
              ),
            ],
    );
  }
}
