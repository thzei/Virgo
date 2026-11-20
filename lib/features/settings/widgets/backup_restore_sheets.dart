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
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final bottomInset = MediaQuery.of(ctx).viewPadding.bottom;
          return SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Row(
                    children: [
                      Icon(
                        Icons.check_circle,
                        color: Color(0xFF4ADE80),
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
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest
                          .withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(12),
                    ),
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
                      const SizedBox(width: 12),
                      Expanded(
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
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final bottomInset = MediaQuery.of(ctx).viewPadding.bottom;
      return SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + bottomInset + 16,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.75,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Theme.of(ctx).colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Restore Virgo Data',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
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
                  Card(
                    elevation: 0,
                    color: Theme.of(ctx)
                        .colorScheme
                        .primaryContainer
                        .withValues(alpha: 0.20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: Theme.of(ctx)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.39),
                      ),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            Theme.of(ctx).colorScheme.primaryContainer,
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
                      final name =
                          file.path.split(Platform.pathSeparator).last;
                      final modDate = file.lastModifiedSync();
                      final dateStr =
                          DateFormat('yyyy-MM-dd HH:mm').format(modDate);
                      final sizeKb =
                          (file.lengthSync() / 1024).toStringAsFixed(1);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 6),
                        elevation: 0.5,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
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
                      );
                    }),
                    const SizedBox(height: 12),
                  ],

                  // Option 3: Manual JSON Text Paste
                  Theme(
                    data: Theme.of(ctx)
                        .copyWith(dividerColor: Colors.transparent),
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
                            hintText:
                                'Paste valid Virgo backup JSON here...',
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
        ),
      );
    },
  );
  textController.dispose();
}
