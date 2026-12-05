import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/prefs.dart';
import '../data/sync.dart';
import '../state/dark_mode.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late Future<DateTime?> _lastOpenedFuture;

  @override
  void initState() {
    super.initState();
    _lastOpenedFuture = ref.read(prefsRepositoryProvider).getLastOpenedAt();
  }

  String _formatDateTime(DateTime dt) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return '${twoDigits(dt.day)}/${twoDigits(dt.month)}/${dt.year} '
        '${twoDigits(dt.hour)}:${twoDigits(dt.minute)}:${twoDigits(dt.second)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final darkModeAsync = ref.watch(darkModeProvider);
    final isOffline = ref.watch(forceOfflineProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SectionLabel(label: 'Tampilan & Koneksi'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: _LeadingIconBadge(
                    icon: Icons.dark_mode_outlined,
                    backgroundColor: colorScheme.primaryContainer,
                    iconColor: colorScheme.onPrimaryContainer,
                  ),
                  title: const Text('Mode Gelap'),
                  subtitle: const Text('Simpan preferensi tema secara lokal'),
                  value: darkModeAsync.value ?? false,
                  onChanged: darkModeAsync.isLoading
                      ? null
                      : (_) => ref.read(darkModeProvider.notifier).toggle(),
                ),
                Divider(
                  height: 1,
                  indent: 68,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
                SwitchListTile(
                  secondary: _LeadingIconBadge(
                    icon: Icons.cloud_off_outlined,
                    backgroundColor: colorScheme.tertiaryContainer,
                    iconColor: colorScheme.onTertiaryContainer,
                  ),
                  title: const Text('Simulasi Mode Offline'),
                  subtitle: const Text(
                    'Aktifkan untuk menguji penundaan sinkronisasi saat offline',
                  ),
                  value: isOffline,
                  onChanged: (value) {
                    ref.read(forceOfflineProvider.notifier).setOffline(value);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const _SectionLabel(label: 'Aktivitas Lokal'),
          const SizedBox(height: 8),
          Card(
            child: FutureBuilder<DateTime?>(
              future: _lastOpenedFuture,
              builder: (context, snapshot) {
                final lastOpened = snapshot.data;
                final subtitle = switch (snapshot.connectionState) {
                  ConnectionState.waiting => 'Memuat...',
                  _ => lastOpened != null
                      ? _formatDateTime(lastOpened)
                      : 'Belum ada catatan waktu buka',
                };

                return ListTile(
                  leading: _LeadingIconBadge(
                    icon: Icons.history_rounded,
                    backgroundColor: colorScheme.secondaryContainer,
                    iconColor: colorScheme.onSecondaryContainer,
                  ),
                  title: const Text('Terakhir Dibuka'),
                  subtitle: Text(subtitle),
                );
              },
            ),
          ),
          const SizedBox(height: 22),
          const _SectionLabel(label: 'Identitas Mahasiswa'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  colorScheme.primaryContainer.withValues(alpha: 0.7),
                  colorScheme.secondaryContainer.withValues(alpha: 0.55),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  child: const Text(
                    'SN',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nama: Shinta Nur Widya Wati',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'NIM: 24.52.0001',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surface.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Praktikum PML · Pertemuan 11',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;

  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

class _LeadingIconBadge extends StatelessWidget {
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;

  const _LeadingIconBadge({
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: iconColor, size: 20),
    );
  }
}
