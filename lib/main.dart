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
      seedColor: const Color(0xFF0D9488),
      brightness: brightness,
    );
    final isDark = brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: isDark
          ? colorScheme.surface
          : colorScheme.surfaceContainerLowest,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        scrolledUnderElevation: 0,
        backgroundColor: isDark
            ? colorScheme.surface
            : colorScheme.surfaceContainerLowest,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: isDark ? colorScheme.surfaceContainerLow : colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.65),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? colorScheme.surfaceContainerHigh
            : colorScheme.surfaceContainerLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.6),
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

enum _NoteFilter { all, dirty, synced }

class MyHomePage extends ConsumerStatefulWidget {
  const MyHomePage({super.key});

  @override
  ConsumerState<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends ConsumerState<MyHomePage> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSyncing = false;
  String _searchQuery = '';
  _NoteFilter _filter = _NoteFilter.all;

  @override
  void initState() {
    super.initState();
    // Catat waktu aplikasi dibuka di SharedPreferences.
    ref.read(prefsRepositoryProvider).updateLastOpenedAt();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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

  void _toggleOfflineMode() {
    ref.read(forceOfflineProvider.notifier).toggle();
    final nowOffline = ref.read(forceOfflineProvider);
    _showSnackBar(
      nowOffline
          ? 'Simulasi Mode Offline diaktifkan.'
          : 'Koneksi kembali Online.',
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

  Future<void> _refreshNotes() async {
    ref.invalidate(noteAsyncProvider);
    await ref.read(noteAsyncProvider.future);
  }

  void _showSnackBar(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  List<Note> _applyFilters(List<Note> notes) {
    final query = _searchQuery.trim().toLowerCase();
    return notes.where((note) {
      final matchesFilter = switch (_filter) {
        _NoteFilter.all => true,
        _NoteFilter.dirty => note.dirty,
        _NoteFilter.synced => !note.dirty,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      return note.title.toLowerCase().contains(query) ||
          note.body.toLowerCase().contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final notesAsync = ref.watch(noteAsyncProvider);
    final isOffline = ref.watch(forceOfflineProvider);
    final allNotes = notesAsync.value ?? const <Note>[];
    final dirtyCount = allNotes.where((note) => note.dirty).length;
    final filteredNotes = _applyFilters(allNotes);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.edit_note_rounded, size: 26),
            SizedBox(width: 8),
            Text('Offline Notes'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: isOffline ? 'Mode Offline (Simulasi)' : 'Mode Online',
            onPressed: _toggleOfflineMode,
            icon: Icon(
              isOffline ? Icons.cloud_off_rounded : Icons.cloud_queue_rounded,
              color: isOffline ? colorScheme.error : colorScheme.primary,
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
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: _SyncOverviewCard(
              totalCount: allNotes.length,
              dirtyCount: dirtyCount,
              isOffline: isOffline,
              isSyncing: _isSyncing,
              onToggleOffline: _toggleOfflineMode,
              onSyncPressed: _handleSync,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  decoration: InputDecoration(
                    hintText: 'Cari judul atau isi catatan...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            tooltip: 'Bersihkan pencarian',
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterChipItem(
                        label: 'Semua (${allNotes.length})',
                        selected: _filter == _NoteFilter.all,
                        onSelected: () =>
                            setState(() => _filter = _NoteFilter.all),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipItem(
                        label: 'Belum tersinkron ($dirtyCount)',
                        selected: _filter == _NoteFilter.dirty,
                        onSelected: () =>
                            setState(() => _filter = _NoteFilter.dirty),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipItem(
                        label: 'Tersinkron (${allNotes.length - dirtyCount})',
                        selected: _filter == _NoteFilter.synced,
                        onSelected: () =>
                            setState(() => _filter = _NoteFilter.synced),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: notesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colorScheme.errorContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.error_outline_rounded,
                          size: 36,
                          color: colorScheme.onErrorContainer,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Gagal memuat catatan',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$error',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 16),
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
                  return _EmptyStateView(
                    icon: Icons.note_alt_outlined,
                    title: 'Belum ada catatan tersimpan',
                    subtitle:
                        'Semua catatan disimpan lokal di SQLite dan tetap bisa diakses saat offline.',
                    actionLabel: 'Buat Catatan Pertama',
                    onAction: () => _openEditor(),
                  );
                }

                if (filteredNotes.isEmpty) {
                  return _EmptyStateView(
                    icon: Icons.filter_list_off_rounded,
                    title: 'Catatan tidak ditemukan',
                    subtitle:
                        'Tidak ada catatan yang cocok dengan pencarian atau filter aktif.',
                    actionLabel: 'Reset Filter',
                    onAction: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                        _filter = _NoteFilter.all;
                      });
                    },
                  );
                }

                return RefreshIndicator(
                  onRefresh: _refreshNotes,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: filteredNotes.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final note = filteredNotes[index];
                      return Dismissible(
                        key: ValueKey('note_${note.id ?? index}'),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) => _handleDelete(note),
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            color: colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.delete_outline_rounded,
                                color: colorScheme.onErrorContainer,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Hapus',
                                style: TextStyle(
                                  color: colorScheme.onErrorContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        child: NoteTile(
                          note: note,
                          onTap: () => _openEditor(note),
                          onDelete: () => _handleDelete(note),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Catatan Baru'),
      ),
    );
  }
}

class _SyncOverviewCard extends StatelessWidget {
  final int totalCount;
  final int dirtyCount;
  final bool isOffline;
  final bool isSyncing;
  final VoidCallback onToggleOffline;
  final VoidCallback onSyncPressed;

  const _SyncOverviewCard({
    required this.totalCount,
    required this.dirtyCount,
    required this.isOffline,
    required this.isSyncing,
    required this.onToggleOffline,
    required this.onSyncPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasDirty = dirtyCount > 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colorScheme.primaryContainer.withValues(alpha: 0.72),
            colorScheme.secondaryContainer.withValues(alpha: 0.55),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colorScheme.primary.withValues(alpha: 0.18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: colorScheme.surface.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  hasDirty
                      ? Icons.cloud_upload_outlined
                      : Icons.cloud_done_outlined,
                  color: hasDirty ? Colors.amber.shade700 : colorScheme.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasDirty
                          ? '$dirtyCount catatan belum tersinkron'
                          : 'Semua catatan tersinkron',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$totalCount total catatan tersimpan lokal',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onPrimaryContainer
                            .withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
              ActionChip(
                onPressed: onToggleOffline,
                avatar: Icon(
                  isOffline ? Icons.wifi_off_rounded : Icons.wifi_rounded,
                  size: 16,
                  color: isOffline ? colorScheme.error : colorScheme.primary,
                ),
                label: Text(
                  isOffline ? 'Offline' : 'Online',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isOffline ? colorScheme.error : colorScheme.primary,
                  ),
                ),
                backgroundColor: colorScheme.surface.withValues(alpha: 0.9),
                side: BorderSide.none,
              ),
            ],
          ),
          if (hasDirty) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: isSyncing ? null : onSyncPressed,
                icon: isSyncing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync_rounded, size: 18),
                label: Text(
                  isSyncing ? 'Menyinkronkan...' : 'Sinkronkan Sekarang',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _EmptyStateView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  const _EmptyStateView({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.45),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 44,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.tonalIcon(
              onPressed: onAction,
              icon: const Icon(Icons.add_rounded),
              label: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}
