import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/theme_service.dart';

class ThemePickerButton extends StatelessWidget {
  const ThemePickerButton({super.key});

  @override
  Widget build(BuildContext context) {
    final themeSvc = context.watch<ThemeService>();

    return Positioned(
      top: MediaQuery.of(context).padding.top + 8,
      left: 12,
      child: GestureDetector(
        onTap: () => _showPicker(context, themeSvc),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: themeSvc.primaryColor,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: const Center(
            child: Text('🎨', style: TextStyle(fontSize: 22)),
          ),
        ),
      ),
    );
  }

  void _showPicker(BuildContext context, ThemeService themeSvc) {
    showDialog(
      context: context,
      barrierColor: Colors.black26,
      builder: (_) => ChangeNotifierProvider.value(
        value: themeSvc,
        child: const _ThemePickerOverlay(),
      ),
    );
  }
}

class _ThemePickerOverlay extends StatelessWidget {
  const _ThemePickerOverlay();

  @override
  Widget build(BuildContext context) {
    final themeSvc = context.watch<ThemeService>();
    final isDark = themeSvc.themeMode == ThemeMode.dark;
    final isSystem = themeSvc.themeMode == ThemeMode.system;

    return Align(
      alignment: AlignmentDirectional.topStart,
      child: Padding(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + 64,
          left: 12,
          right: 12,
        ),
        child: Material(
          borderRadius: BorderRadius.circular(16),
          elevation: 8,
          child: Container(
            padding: const EdgeInsets.all(16),
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width - 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Dark/Light/System toggle
                Row(
                  children: [
                    _modeButton(context, themeSvc, Icons.light_mode, 'Light', ThemeMode.light,
                        !isDark && !isSystem),
                    const SizedBox(width: 8),
                    _modeButton(context, themeSvc, Icons.dark_mode, 'Dark', ThemeMode.dark,
                        isDark),
                    const SizedBox(width: 8),
                    _modeButton(context, themeSvc, Icons.phone_android, 'Auto', ThemeMode.system,
                        isSystem),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 16),
                // Colors grid
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: ThemeService.themeColors.map((tc) {
                    final isSelected = themeSvc.currentName == tc.name;
                    return GestureDetector(
                      onTap: () {
                        themeSvc.setTheme(tc.name);
                        Navigator.pop(context);
                      },
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: tc.color,
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(color: Colors.white, width: 3)
                              : Border.all(color: Colors.grey.shade300, width: 1),
                          boxShadow: isSelected
                              ? [BoxShadow(color: tc.color.withValues(alpha: 0.5), blurRadius: 8)]
                              : null,
                        ),
                        child: isSelected
                            ? const Icon(Icons.check, color: Colors.white, size: 22)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeButton(BuildContext context, ThemeService themeSvc,
      IconData icon, String label, ThemeMode mode, bool active) {
    return Expanded(
      child: GestureDetector(
        onTap: () => themeSvc.setThemeMode(mode),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? themeSvc.primaryColor : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              Icon(icon, size: 20, color: active ? Colors.white : Colors.grey.shade600),
              const SizedBox(height: 4),
              Text(label, style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: active ? Colors.white : Colors.grey.shade600,
              )),
            ],
          ),
        ),
      ),
    );
  }
}
