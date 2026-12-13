/// Role in Architecture: Presentation UI — Backup Export & Restore Modals
///
/// What it does: Displays bottom sheets for choosing a backup destination folder,
/// sharing exported JSON files, or picking/pasting a backup file to restore.
library;

import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/utils/backup_service.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/matte_press_scale.dart';

/// Opens the post-export modal sheet allowing SAF folder saving or sharing.
void showExportSuccessModal({
  required BuildContext context,
  required File file,
  required bool Function() isMounted,
}) {
  final fileName = file.path.split(Platform.pathSeparator).last;
  final fileSizeKb = (file.lengthSync() / 1024).toStringAsFixed(1);
  String savedDisplayPath = BackupService.formatDisplayPath(file.path, fileName);

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          return MatteFrostedSheet(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.check_circle,
                        color: Color(0xFF34D399),
                        size: 28,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Backup Saved Successfully',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GlassCard(
                    padding: const EdgeInsets.all(12),
                    borderRadius: BorderRadius.circular(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fileName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Size: $fileSizeKb KB',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Saved to:\n$savedDisplayPath',
                          style: TextStyle(
                            fontSize: 11,
                            fontFamily: 'monospace',
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: MattePressScale(
                          child: FilledButton.icon(
                            icon: const Icon(
                              Icons.folder_open_rounded,
                              size: 16,
                            ),
                            label: const Text('Choose Folder / Save'),
                            onPressed: () async {
                              final jsonStr = await file.readAsString();
                              final chosenPath =
                                  await BackupService.saveToUserChosenFolder(
                                fileName: fileName,
                                jsonString: jsonStr,
                              );
                              setModalState(() {
                                savedDisplayPath = chosenPath;
                              });
                              if (isMounted() && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Backup saved to $chosenPath',
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: MattePressScale(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.share, size: 16),
                            label: const Text('Share / Send File'),
                            onPressed: () async {
                              Navigator.of(ctx).pop();
                              await SharePlus.instance.share(
                                ShareParams(
                                  files: [
                                    XFile(
                                      file.path,
                                      mimeType: 'application/json',
                                    ),
                                  ],
                                  subject: 'Virgo Fitness Backup ($fileName)',
                                  text:
                                      'Virgo Fitness and Diet Tracker offline backup JSON.',
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

/// Scans app-private backups and opens the restore sheet (FilePicker, recent
/// local files, or pasted JSON).
Future<void> showRestoreBackupModal({
  required BuildContext context,
  required bool Function() isMounted,
  required Future<void> Function(String jsonContent) onRestoreJson,
}) async {
  List<File> localBackups = [];
  try {
    final dir = await getApplicationDocumentsDirectory();
    localBackups = dir
        .listSync()
        .whereType<File>()
        .where((f) {
          final name = f.path.split(Platform.pathSeparator).last;
          return name.startsWith('virgo_backup_') && name.endsWith('.json');
        })
        .toList()
      ..sort(
        (a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()),
      );
  } catch (_) {}

  if (!isMounted() || !context.mounted) return;

  final textController = TextEditingController();

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: MatteFrostedSheet(
          maxHeightFraction: 0.80,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Restore Virgo Data',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const SizedBox(height: 4),
                Text(
                  'Restore from a file on your device or a previously saved backup.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),

                // Option 1: Pick external .json file via FilePicker
                MattePressScale(
                  child: GlassCard(
                    padding: EdgeInsets.zero,
                    borderRadius: BorderRadius.circular(16),
                    borderColor: Theme.of(ctx).colorScheme.primary,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Theme.of(ctx)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.16),
                        child: Icon(
                          Icons.folder_open,
                          color: Theme.of(ctx).colorScheme.primary,
                        ),
                      ),
                      title: const Text(
                        'Pick .json File from Device',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: const Text(
                        'Select backup from Downloads or internal storage',
                        style: TextStyle(fontSize: 11),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        Navigator.of(ctx).pop();
                        try {
                          final pickedFiles = await FilePicker.pickFiles(
                            type: FileType.custom,
                            allowedExtensions: ['json'],
                          );
                          if (pickedFiles.isNotEmpty &&
                              pickedFiles.first.path != null) {
                            final file = File(pickedFiles.first.path!);
                            final content = await file.readAsString();
                            await onRestoreJson(content);
                          }
                        } catch (e) {
                          if (isMounted() && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('File pick failed: $e'),
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Option 2: Locally Saved Backups
                if (localBackups.isNotEmpty) ...[
                  Row(
                    children: [
                      const Icon(Icons.history, size: 16),
                      const SizedBox(width: 6),
                      Text(
                        'Locally Saved Backups (${localBackups.length})',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...localBackups.take(5).map((file) {
                    final name = file.path.split(Platform.pathSeparator).last;
                    final modDate = file.lastModifiedSync();
                    final dateStr =
                        DateFormat('yyyy-MM-dd HH:mm').format(modDate);
                    final sizeKb =
                        (file.lengthSync() / 1024).toStringAsFixed(1);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GlassCard(
                        padding: EdgeInsets.zero,
                        borderRadius: BorderRadius.circular(14),
                        child: ListTile(
                          dense: true,
                          title: Text(
                            name,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '$dateStr • $sizeKb KB',
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: FilledButton.tonal(
                            style: FilledButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                            ),
                            child: const Text(
                              'Restore',
                              style: TextStyle(fontSize: 11),
                            ),
                            onPressed: () async {
                              Navigator.of(ctx).pop();
                              final content = await file.readAsString();
                              await onRestoreJson(content);
                            },
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                ],

                // Option 3: Manual JSON Text Paste
                Theme(
                  data: Theme.of(ctx).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: const Text(
                      'Or paste JSON string manually',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    children: [
                      TextField(
                        controller: textController,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          hintText: 'Paste valid Virgo backup JSON here...',
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.tonal(
                          onPressed: () async {
                            final text = textController.text.trim();
                            if (text.isEmpty) return;
                            Navigator.of(ctx).pop();
                            await onRestoreJson(text);
                          },
                          child: const Text('Restore from Paste'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  textController.dispose();
}
