import 'package:flutter/material.dart';

import '../model/note.dart';

class NoteTile extends StatelessWidget {
  final Note note;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const NoteTile({
    super.key,
    required this.note,
    this.onTap,
    this.onDelete,
  });

  String _formatDateTime(DateTime dt) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return '${twoDigits(dt.day)}/${twoDigits(dt.month)}/${dt.year} '
        '${twoDigits(dt.hour)}:${twoDigits(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isDirty = note.dirty;

    final accentColor = isDirty
        ? (isDark ? Colors.amber.shade400 : Colors.amber.shade700)
        : (isDark ? Colors.teal.shade300 : Colors.teal.shade600);
    final badgeBg = isDirty
        ? (isDark
            ? Colors.amber.shade900.withValues(alpha: 0.45)
            : Colors.amber.shade100)
        : (isDark
            ? Colors.teal.shade900.withValues(alpha: 0.45)
            : Colors.teal.shade50);
    final badgeFg = isDirty
        ? (isDark ? Colors.amber.shade200 : Colors.amber.shade900)
        : (isDark ? Colors.teal.shade200 : Colors.teal.shade900);
    final statusLabel = isDirty ? 'Belum tersinkron' : 'Tersinkron';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 5,
                color: accentColor,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              note.title.trim().isNotEmpty
                                  ? note.title
                                  : 'Tanpa Judul',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.1,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isDirty
                                      ? Icons.cloud_upload_outlined
                                      : Icons.cloud_done_outlined,
                                  size: 13,
                                  color: badgeFg,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  statusLabel,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: badgeFg,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        note.body.trim().isNotEmpty
                            ? note.body
                            : 'Tidak ada isi.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.4,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'Diperbarui ${_formatDateTime(note.updatedAt)}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          if (onDelete != null)
                            IconButton(
                              tooltip: 'Hapus catatan',
                              visualDensity: VisualDensity.compact,
                              onPressed: onDelete,
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: colorScheme.error,
                                size: 20,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
