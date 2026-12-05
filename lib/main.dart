import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/prefs.dart';
import 'data/sync.dart';
import 'model/note.dart';
import 'pages/note_editor.dart';
import 'pages/setting.dart';
import 'state/dark_mode.dart';
import 'state/note.dart';
import 'widgets/note_tile.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  ThemeData _buildTheme(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: Colors.teal,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      cardTheme: CardThemeData(
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(darkModeProvider).value ?? false;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Offline Notes - Shinta',
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: const MyHomePage(),
    );
  }
}

class MyHomePage extends ConsumerStatefulWidget {
  const MyHomePage({super.key});

  @override
  ConsumerState<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends ConsumerState<MyHomePage> {
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    // Catat waktu aplikasi dibuka di SharedPreferences.
    ref.read(prefsRepositoryProvider).updateLastOpenedAt();
  }

  Future<void> _openEditor([Note? note]) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditorPage(note: note),
      ),
    );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SettingsScreen(),
      ),
    );
  }

  Future<void> _handleSync() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);

    try {
      final result = await syncNotes(
        repository: ref.read(noteRepositoryProvider),
        forceOffline: ref.read(forceOfflineProvider),
      );

      if (result.success && result.syncedCount > 0) {
        ref.invalidate(noteAsyncProvider);
      }

      if (!mounted) return;
      _showSnackBar(result.message, isError: !result.success);
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Sinkronisasi gagal: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  Future<void> _handleDelete(Note note) async {
    final id = note.id;
    if (id == null) return;

    await ref.read(noteAsyncProvider.notifier).delete(id);
    if (!mounted) return;
    _showSnackBar('Catatan "${note.title}" dihapus.');
  }

  void _showSnackBar(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final notesAsync = ref.watch(noteAsyncProvider);
    final isOffline = ref.watch(forceOfflineProvider);
    final dirtyCount =
        notesAsync.value?.where((note) => note.dirty).length ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Offline Notes'),
        backgroundColor: colorScheme.primaryContainer,
        foregroundColor: colorScheme.onPrimaryContainer,
        actions: [
          IconButton(
            tooltip: isOffline ? 'Mode Offline (Simulasi)' : 'Mode Online',
            onPressed: () {
              ref.read(forceOfflineProvider.notifier).toggle();
              final nowOffline = ref.read(forceOfflineProvider);
              _showSnackBar(
                nowOffline
                    ? 'Simulasi Mode Offline diaktifkan.'
                    : 'Koneksi kembali Online.',
              );
            },
            icon: Icon(
              isOffline ? Icons.cloud_off_rounded : Icons.cloud_queue_rounded,
            ),
          ),
          IconButton(
            tooltip: 'Sinkronkan Catatan',
            onPressed: _isSyncing ? null : _handleSync,
            icon: _isSyncing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded),
          ),
          IconButton(
            tooltip: 'Pengaturan',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          _SyncStatusBanner(
            dirtyCount: dirtyCount,
            isOffline: isOffline,
          ),
          Expanded(
            child: notesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 52,
                        color: colorScheme.error,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Gagal memuat catatan: $error',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => ref.invalidate(noteAsyncProvider),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (notes) {
                if (notes.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.note_alt_outlined,
                          size: 64,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 12),
                        const Text('Belum ada catatan tersimpan.'),
                        const SizedBox(height: 4),
                        Text(
                          'Tekan tombol + untuk membuat catatan offline.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
                  itemCount: notes.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final note = notes[index];
                    return NoteTile(
                      note: note,
                      onTap: () => _openEditor(note),
                      onDelete: () => _handleDelete(note),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('Catatan Baru'),
      ),
    );
  }
}

class _SyncStatusBanner extends StatelessWidget {
  final int dirtyCount;
  final bool isOffline;

  const _SyncStatusBanner({
    required this.dirtyCount,
    required this.isOffline,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: colorScheme.surfaceContainerHighest,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                dirtyCount > 0
                    ? Icons.pending_actions_rounded
                    : Icons.check_circle_outline_rounded,
                size: 18,
                color: dirtyCount > 0
                    ? Colors.amber.shade800
                    : Colors.green.shade700,
              ),
              const SizedBox(width: 8),
              Text(
                dirtyCount > 0
                    ? '$dirtyCount catatan belum tersinkron'
                    : 'Semua catatan tersinkron',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          Chip(
            visualDensity: VisualDensity.compact,
            label: Text(isOffline ? 'Offline' : 'Online'),
            avatar: Icon(
              isOffline ? Icons.wifi_off_rounded : Icons.wifi_rounded,
              size: 16,
            ),
          ),
        ],
      ),
    );
  }
}
