import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../l10n/app_localizations.dart';
import '../state/app_controller.dart';

class HistorySyncScreen extends ConsumerStatefulWidget {
  const HistorySyncScreen({super.key});

  @override
  ConsumerState<HistorySyncScreen> createState() => _HistorySyncScreenState();
}

class _HistorySyncScreenState extends ConsumerState<HistorySyncScreen> {
  final _urlCtrl = TextEditingController();
  final _tokenCtrl = TextEditingController();
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final state = ref.read(appControllerProvider);
      _urlCtrl.text = state.serverUrl;
      _tokenCtrl.text = state.apiToken;
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _tokenCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleExportBackup(AppLocalizations l10n) async {
    try {
      final controller = ref.read(appControllerProvider.notifier);
      final result = await controller.exportLocalBackupFile();
      await Clipboard.setData(ClipboardData(text: result.json));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.backupExportedMsg(p.basename(result.file.path)),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _openImportBackupSheet(AppLocalizations l10n) async {
    final controller = ref.read(appControllerProvider.notifier);
    final savedFiles = await controller.listSavedBackupFiles();
    if (!mounted) return;

    final pasteCtrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
        return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.importJsonBtn,
                  style: Theme.of(ctx)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.importPasteHint,
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: pasteCtrl,
                  minLines: 3,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    hintText: '{ "app": "smart_plate", ... }',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        final clip = await Clipboard.getData('text/plain');
                        if (clip?.text != null) {
                          pasteCtrl.text = clip!.text!;
                        }
                      },
                      icon: const Icon(Icons.content_paste, size: 18),
                      label: Text(l10n.pasteFromClipboardBtn),
                    ),
                    FilledButton.icon(
                      onPressed: () async {
                        final raw = pasteCtrl.text.trim();
                        if (raw.isEmpty) return;
                        try {
                          await controller.importLocalBackupJson(raw);
                          if (ctx.mounted) Navigator.of(ctx).pop();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l10n.backupImportedMsg)),
                            );
                          }
                        } catch (e) {
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(content: Text(e.toString())),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.restore, size: 18),
                      label: Text(l10n.applyImportBtn),
                    ),
                  ],
                ),
                if (savedFiles.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  for (final File f in savedFiles.take(5))
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.description_outlined),
                      title: Text(p.basename(f.path)),
                      trailing: const Icon(Icons.download_done_outlined),
                      onTap: () async {
                        try {
                          final raw = await f.readAsString();
                          await controller.importLocalBackupJson(raw);
                          if (ctx.mounted) Navigator.of(ctx).pop();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l10n.backupImportedMsg)),
                            );
                          }
                        } catch (e) {
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(content: Text(e.toString())),
                            );
                          }
                        }
                      },
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(appControllerProvider);
    final controller = ref.read(appControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navHistorySync),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // 1. Offline-first Sync & Local AI MCP Server section
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.sync,
                          color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.syncSectionTitle,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.syncOfflineDesc,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest
                          .withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      state.pendingSyncCount > 0
                          ? l10n.syncStatusPending(state.pendingSyncCount)
                          : l10n.syncStatusSynced,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _urlCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.serverUrlLabel,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) => controller.saveSyncSettings(
                      serverUrl: v,
                      apiToken: _tokenCtrl.text,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _tokenCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: l10n.apiTokenLabel,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (v) => controller.saveSyncSettings(
                      serverUrl: _urlCtrl.text,
                      apiToken: v,
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(l10n.autoSyncToggle),
                    value: state.autoSyncEnabled,
                    onChanged: controller.setAutoSyncEnabled,
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: state.isSyncing
                          ? null
                          : () async {
                              await controller.saveSyncSettings(
                                serverUrl: _urlCtrl.text,
                                apiToken: _tokenCtrl.text,
                              );
                              try {
                                await controller.performSync();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text(l10n.syncSuccessMsg)),
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content:
                                          Text(l10n.syncErrorMsg(e.toString())),
                                    ),
                                  );
                                }
                              }
                            },
                      icon: state.isSyncing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.cloud_sync_outlined),
                      label: Text(l10n.syncNowBtn),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 2. Local JSON Backup (Export / Import without server)
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.save_alt,
                          color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.backupSectionTitle,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.backupSectionDesc,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () => _handleExportBackup(l10n),
                          icon: const Icon(Icons.upload_file_outlined, size: 18),
                          label: Text(l10n.exportJsonBtn),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _openImportBackupSheet(l10n),
                          icon: const Icon(Icons.download_outlined, size: 18),
                          label: Text(l10n.importJsonBtn),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // 3. 7 / 30-day history & averages
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Text(
                l10n.historyTitle,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              SegmentedButton<int>(
                segments: [
                  ButtonSegment(value: 7, label: Text(l10n.days7)),
                  ButtonSegment(value: 30, label: Text(l10n.days30)),
                ],
                selected: {state.historyDaysLimit},
                onSelectionChanged: (s) =>
                    controller.setHistoryDaysLimit(s.first),
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (state.activeHistoryDaysCount > 0) ...[
            Card(
              elevation: 0,
              color: Theme.of(context)
                  .colorScheme
                  .primaryContainer
                  .withValues(alpha: 0.35),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.periodAveragesTitle(state.activeHistoryDaysCount),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${state.historyAverage.kcal.round()} ${l10n.kcalUnit} • '
                      '${l10n.proteinShort} ${state.historyAverage.proteinG.round()}${l10n.gramsShort} • '
                      '${l10n.fatShort} ${state.historyAverage.fatG.round()}${l10n.gramsShort} • '
                      '${l10n.carbsShort} ${state.historyAverage.carbsG.round()}${l10n.gramsShort} • '
                      '${l10n.sugarLabel} ${state.historyAverage.sugarG.toStringAsFixed(1)}${l10n.gramsShort} • '
                      '${l10n.saltLabel} ${state.historyAverage.saltG.toStringAsFixed(1)}${l10n.gramsShort}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],

          for (final item in state.recentHistory)
            Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              child: ListTile(
                title: Text(
                  item.plan.date,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${l10n.plannedLabel}: ${item.summary.planned.kcal.round()} / ${item.plan.targetKcal} ${l10n.kcalUnit} • '
                  '${l10n.sugarLabel} ${item.summary.planned.sugarG.toStringAsFixed(1)}${l10n.gramsShort} • '
                  '${l10n.saltLabel} ${item.summary.planned.saltG.toStringAsFixed(1)}${l10n.gramsShort}',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: Text(
                  '${item.summary.eaten.kcal.round()} ${l10n.kcalUnit}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
