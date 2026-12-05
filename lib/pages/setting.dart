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
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: const Text('Mode Gelap'),
                  subtitle: const Text('Simpan tema aplikasi secara lokal'),
                  value: darkModeAsync.value ?? false,
                  onChanged: darkModeAsync.isLoading
                      ? null
                      : (_) => ref.read(darkModeProvider.notifier).toggle(),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.cloud_off_outlined),
                  title: const Text('Simulasi Mode Offline'),
                  subtitle: const Text(
                    'Aktifkan untuk menguji sinkronisasi saat offline',
                  ),
                  value: isOffline,
                  onChanged: (value) {
                    ref.read(forceOfflineProvider.notifier).setOffline(value);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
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
                  leading: const Icon(Icons.history_rounded),
                  title: const Text('Terakhir Dibuka'),
                  subtitle: Text(subtitle),
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          Card(
            color: colorScheme.primaryContainer.withValues(alpha: 0.45),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.badge_outlined,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Identitas Mahasiswa',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text('Nama: Shinta Nur Widya Wati'),
                  const SizedBox(height: 4),
                  const Text('NIM: 24.52.0001'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
