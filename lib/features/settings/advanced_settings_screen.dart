import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/design_system/components.dart';
import '../../core/design_system/icons.dart';
import '../../core/design_system/shapes.dart';
import '../../core/design_system/theme.dart';
import '../../core/design_system/tokens.dart';
import '../../core/security/backup_crypto_envelope.dart';

class AdvancedSettingsScreen extends ConsumerStatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onNavigateToRecycleBin;

  const AdvancedSettingsScreen({
    super.key,
    required this.onBack,
    required this.onNavigateToRecycleBin,
  });

  @override
  ConsumerState<AdvancedSettingsScreen> createState() =>
      _AdvancedSettingsScreenState();
}

class _AdvancedSettingsScreenState
    extends ConsumerState<AdvancedSettingsScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _headerCollapsed = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final offset = _scrollController.offset;
    if (!_headerCollapsed && offset > 48) {
      setState(() => _headerCollapsed = true);
    } else if (_headerCollapsed && offset < 14) {
      setState(() => _headerCollapsed = false);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  String _timeoutLabel(int seconds) => switch (seconds) {
        0 => 'Immediately',
        300 => 'After 5 minutes',
        _ => 'After 1 minute',
      };

  void _showTimeoutSheet(int currentSeconds) {
    showIosActionSheet(
      context: context,
      title: 'Lock Timeout',
      message: 'Choose when Moglog requires re-authentication after leaving.',
      actions: [
        for (final pair in const [
          (0, 'Immediately'),
          (60, 'After 1 minute'),
          (300, 'After 5 minutes'),
        ])
          ActionSheetItem(
            label: pair.$2,
            isSelected: currentSeconds == pair.$1,
            onTap: () => ref
                .read(settingsStoreProvider)
                .setAppLockTimeoutSeconds(pair.$1),
          ),
      ],
    );
  }

  void _showExportModeSheet() {
    showIosActionSheet(
      context: context,
      title: 'Export Library Backup',
      message: 'Choose a backup format.',
      actions: [
        ActionSheetItem(
          label: 'Encrypted Backup (.moglog)',
          icon: MoglogIcons.lock,
          infoDescription:
              'Password-protected portable backup encrypted on your device.',
          onTap: _promptExportPassphrase,
        ),
        ActionSheetItem(
          label: 'CSV Spreadsheet (.csv)',
          icon: MoglogIcons.upload,
          onTap: () => _performExport(passphrase: null),
        ),
      ],
    );
  }

  void _promptExportPassphrase() {
    final ctrl = TextEditingController(
      text: ref.read(secureStoreProvider).getBackupPassphrase(),
    );
    var obscure = true;
    String? error;

    showIosBottomSheet<void>(
      disposeAfter: [ctrl],
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final c = ctx.colors;
          final t = ctx.typo;
          return SingleChildScrollView(
            padding: MoglogSpacing.sheetPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Encrypt .moglog Export',
                        style: t.title3.copyWith(color: c.label),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const IosInfoButton(
                      title: 'Backup Encryption',
                      description:
                          'Protected with your backup password for safe cross-device restore.',
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Enter a passphrase to protect this portable backup.',
                  style: t.caption.copyWith(color: c.secondaryLabel),
                ),
                const SizedBox(height: 14),
                Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.only(left: 14, right: 4),
                  decoration: ShapeDecoration(
                    color: c.tertiaryBackground,
                    shape: MoglogShapes.smooth(
                      MoglogShapes.controlRadius,
                      side: BorderSide(
                        color: error != null ? c.destructive : c.glassBorder,
                        width: error != null ? 1.2 : c.hairlineWidth,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: ctrl,
                          obscureText: obscure,
                          cursorColor: c.accent,
                          style: t.body.copyWith(color: c.label),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: 'Passphrase (min 6 chars)',
                            hintStyle:
                                t.subhead.copyWith(color: c.tertiaryLabel),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: obscure ? 'Show passphrase' : 'Hide passphrase',
                        icon: Icon(
                          obscure ? MoglogIcons.eye : MoglogIcons.eyeOff,
                          size: 19,
                          color: c.secondaryLabel,
                        ),
                        onPressed: () =>
                            setSheetState(() => obscure = !obscure),
                      ),
                    ],
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    error!,
                    style: t.footnote.copyWith(color: c.destructive),
                  ),
                ],
                const SizedBox(height: 16),
                IosPrimaryButton(
                  text: 'Export Encrypted .moglog',
                  onTap: () {
                    final pass = ctrl.text.trim();
                    if (pass.length < 6) {
                      setSheetState(
                        () =>
                            error = 'Passphrase must be at least 6 characters.',
                      );
                      return;
                    }
                    Navigator.of(ctx).pop();
                    _performExport(passphrase: pass);
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _performExport({String? passphrase}) async {
    final toastNotifier = ref.read(toastProvider.notifier);
    final dramaCtrl = ref.read(dramaControllerProvider);
    final count =
        ref.read(currentDramasProvider).where((d) => !d.isDeleted).length;
    final isEnc = passphrase != null && passphrase.isNotEmpty;

    BuildContext? dialogCtx;
    var dialogClosed = false;
    void closeLoadingDialog() {
      dialogClosed = true;
      if (dialogCtx != null && dialogCtx!.mounted) {
        Navigator.of(dialogCtx!, rootNavigator: true).pop();
        dialogCtx = null;
      }
    }

    if (mounted) {
      unawaited(
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          useRootNavigator: true,
          builder: (ctx) {
            dialogCtx = ctx;
            if (dialogClosed) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (ctx.mounted) {
                  Navigator.of(ctx, rootNavigator: true).pop();
                }
              });
            }
            final c = ctx.colors;
            final t = ctx.typo;
            return AlertDialog(
              backgroundColor: c.elevatedSurface,
              shape: MoglogShapes.smooth(
                MoglogShapes.cardRadius,
                side: BorderSide(color: c.glassBorder, width: c.hairlineWidth),
              ),
              content: Row(
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: c.accent,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      isEnc ? 'Encrypting backup…' : 'Preparing CSV export…',
                      style: t.subhead.copyWith(color: c.label),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    }

    try {
      final bytes = await dramaCtrl.buildExportBytes(passphrase: passphrase);
      closeLoadingDialog();

      final ts = DateTime.now().millisecondsSinceEpoch;
      final fileName =
          isEnc ? 'moglog_backup_$ts.moglog' : 'moglog_library_$ts.csv';

      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Save Moglog Backup',
        fileName: fileName,
        mimeType: isEnc ? 'application/octet-stream' : 'text/csv',
        bytes: bytes,
      );
      if (savedUri != null) {
        if (!Platform.isAndroid &&
            !Platform.isIOS &&
            savedUri.scheme == 'file') {
          try {
            final f = File(savedUri.toFilePath());
            if (!await f.exists() || await f.length() == 0) {
              await f.writeAsBytes(bytes);
            }
          } catch (_) {}
        }
        toastNotifier.show(
          'Exported $count show${count == 1 ? "" : "s"} (${isEnc ? ".moglog backup" : "CSV file"})',
          duration: const Duration(seconds: 4),
        );
      }
    } catch (e) {
      closeLoadingDialog();
      toastNotifier.show('Export failed: $e');
    }
  }

  void _showImportModeSheet() {
    showIosActionSheet(
      context: context,
      title: 'Import Library Backup',
      message: 'Restore from .moglog, CSV, TV Time, or Trakt.',
      actions: [
        ActionSheetItem(
          label: 'Select .moglog or .csv File',
          icon: MoglogIcons.download,
          onTap: _pickAndImportFile,
        ),
      ],
    );
  }

  Future<void> _pickAndImportFile() async {
    try {
      const maxBytes = 10 * 1024 * 1024;
      final file = await FilePicker.pickFile(type: FileType.any);
      if (file == null) return;
      final knownLen = file.lengthSync() ?? await file.length();
      if (knownLen != null && knownLen > maxBytes) {
        ref
            .read(toastProvider.notifier)
            .show('Backup file exceeds 10 MB limit.');
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;

      final preview =
          utf8.decode(bytes.take(2048).toList(), allowMalformed: true);
      final isEncrypted = preview.contains(BackupEnvelopePayload.formatMagic);
      if (isEncrypted) {
        _promptImportPassphrase(bytes);
      } else {
        await _executeImport(bytes);
      }
    } catch (e) {
      ref.read(toastProvider.notifier).show('Unable to read file: $e');
    }
  }

  void _promptImportPassphrase(Uint8List bytes) {
    final ctrl = TextEditingController(
      text: ref.read(secureStoreProvider).getBackupPassphrase(),
    );
    var obscure = true;

    showIosBottomSheet<void>(
      disposeAfter: [ctrl],
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final c = ctx.colors;
          final t = ctx.typo;
          return SingleChildScrollView(
            padding: MoglogSpacing.sheetPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Unlock Encrypted Backup',
                  style: t.title3.copyWith(color: c.label),
                ),
                const SizedBox(height: 6),
                Text(
                  'Enter the passphrase used when exporting this .moglog file.',
                  style: t.footnote.copyWith(color: c.secondaryLabel),
                ),
                const SizedBox(height: 14),
                Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.only(left: 14, right: 4),
                  decoration: ShapeDecoration(
                    color: c.tertiaryBackground,
                    shape: MoglogShapes.smooth(
                      MoglogShapes.controlRadius,
                      side: BorderSide(
                        color: c.glassBorder,
                        width: c.hairlineWidth,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: ctrl,
                          obscureText: obscure,
                          autofocus: true,
                          cursorColor: c.accent,
                          style: t.body.copyWith(color: c.label),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: 'Backup passphrase',
                            hintStyle:
                                t.subhead.copyWith(color: c.tertiaryLabel),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: obscure ? 'Show passphrase' : 'Hide passphrase',
                        icon: Icon(
                          obscure ? MoglogIcons.eye : MoglogIcons.eyeOff,
                          size: 19,
                          color: c.secondaryLabel,
                        ),
                        onPressed: () =>
                            setSheetState(() => obscure = !obscure),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                IosPrimaryButton(
                  text: 'Decrypt & Import',
                  onTap: () {
                    final pass = ctrl.text.trim();
                    Navigator.of(ctx).pop();
                    _executeImport(bytes, passphrase: pass);
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _executeImport(Uint8List bytes, {String? passphrase}) async {
    final toastNotifier = ref.read(toastProvider.notifier);
    final dramaCtrl = ref.read(dramaControllerProvider);
    final progress = ValueNotifier<({String stage, int done, int total})>(
      (stage: 'Reading backup…', done: 0, total: 0),
    );

    BuildContext? dialogCtx;
    var dialogClosed = false;
    void closeLoadingDialog() {
      dialogClosed = true;
      if (dialogCtx != null && dialogCtx!.mounted) {
        Navigator.of(dialogCtx!, rootNavigator: true).pop();
        dialogCtx = null;
      }
    }

    if (mounted) {
      unawaited(
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          useRootNavigator: true,
          builder: (ctx) {
            dialogCtx = ctx;
            if (dialogClosed) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (ctx.mounted) {
                  Navigator.of(ctx, rootNavigator: true).pop();
                }
              });
            }
            final c = ctx.colors;
            final t = ctx.typo;
            return AlertDialog(
              backgroundColor: c.elevatedSurface,
              shape: MoglogShapes.smooth(
                MoglogShapes.cardRadius,
                side: BorderSide(color: c.glassBorder, width: c.hairlineWidth),
              ),
              content: ValueListenableBuilder<
                  ({String stage, int done, int total})>(
                valueListenable: progress,
                builder: (_, state, __) {
                  final fraction = state.total > 0
                      ? (state.done / state.total).clamp(0.0, 1.0)
                      : null;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: c.accent,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              'Importing Library',
                              style: t.headline.copyWith(color: c.label),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        state.total > 0
                            ? '${state.stage} (${state.done} / ${state.total})'
                            : state.stage,
                        style: t.caption.copyWith(color: c.secondaryLabel),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: MoglogShapes.pill,
                        child: LinearProgressIndicator(
                          value: fraction,
                          minHeight: 5,
                          backgroundColor: c.tertiaryBackground,
                          color: c.accent,
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        ),
      );
    }

    try {
      final summary = await dramaCtrl.importBackupBytes(
        bytes,
        passphrase: passphrase,
        onProgress: (stage, done, total) {
          progress.value = (stage: stage, done: done, total: total);
        },
      );
      closeLoadingDialog();

      if (summary.errorMessage != null) {
        toastNotifier.show(summary.errorMessage!);
      } else {
        final totalLoaded = summary.added + summary.updated;
        if (totalLoaded > 0) {
          toastNotifier.show(
            '$totalLoaded show${totalLoaded == 1 ? "" : "s"} loaded into library',
            duration: const Duration(seconds: 4),
          );
        } else {
          toastNotifier.show(
            'All ${summary.skipped} shows already up to date in library',
            duration: const Duration(seconds: 4),
          );
        }
      }
    } catch (e) {
      closeLoadingDialog();
      toastNotifier.show('Import failed: $e');
    } finally {
      progress.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final settings = ref.watch(currentSettingsProvider);
    final deletedCount =
        ref.watch(currentDramasProvider).where((d) => d.isDeleted).length;
    final store = ref.read(settingsStoreProvider);

    return Scaffold(
      backgroundColor: c.background,
      body: Column(
        children: [
          IosLargeTitleHeader(
            title: 'Advanced & Storage',
            collapsed: _headerCollapsed,
            leadingActions: IosCircleIconButton(
              icon: MoglogIcons.chevronLeft,
              tooltip: 'Back',
              onTap: widget.onBack,
            ),
          ),
          Expanded(
            child: ListView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(
                MoglogSpacing.md,
                MoglogSpacing.sm,
                MoglogSpacing.md,
                56,
              ),
              children: [
                // App Security
                IosGroupedSection(
                  header: 'App Security',
                  children: [
                    IosSwitchRow(
                      title: 'Biometric / Device PIN Lock',
                      subtitle: 'Require fingerprint, face, or PIN',
                      icon: MoglogIcons.lock,
                      iconBackground: c.accent,
                      value: settings.appLockEnabled,
                      onChanged: (v) async {
                        await store.setAppLockEnabled(v);
                      },
                    ),
                    IosGroupedRow(
                      title: 'Lock Timeout',
                      subtitle: _timeoutLabel(settings.appLockTimeoutSeconds),
                      icon: MoglogIcons.clock,
                      iconBackground: c.statusWatching,
                      showChevron: true,
                      showDivider: false,
                      onTap: () =>
                          _showTimeoutSheet(settings.appLockTimeoutSeconds),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Data & Storage
                IosGroupedSection(
                  header: 'Data & Storage',
                  children: [
                    IosGroupedRow(
                      title: 'Export Library Backup',
                      subtitle: 'Encrypted .moglog or CSV file',
                      icon: MoglogIcons.upload,
                      iconBackground: c.accent,
                      showChevron: true,
                      onTap: _showExportModeSheet,
                    ),
                    IosGroupedRow(
                      title: 'Import Library Backup',
                      subtitle: '.moglog, CSV, TV Time & Trakt',
                      icon: MoglogIcons.download,
                      iconBackground: c.statusPlanned,
                      showChevron: true,
                      onTap: _showImportModeSheet,
                    ),
                    IosGroupedRow(
                      title: 'Recycle Bin',
                      subtitle: deletedCount > 0
                          ? '$deletedCount show${deletedCount == 1 ? "" : "s"} · Auto-purged after 30 days'
                          : 'Empty · Deleted shows kept 30 days',
                      icon: MoglogIcons.trash,
                      iconBackground: c.destructive,
                      showChevron: true,
                      onTap: widget.onNavigateToRecycleBin,
                    ),
                    IosGroupedRow(
                      title: 'Clear Show Cache',
                      subtitle: 'Refresh posters & episode details',
                      icon: MoglogIcons.refresh,
                      iconBackground: c.statusWatching,
                      showDivider: false,
                      onTap: () {
                        ref.read(dramaControllerProvider).clearMetadataCache();
                        ref
                            .read(toastProvider.notifier)
                            .show('Show cache cleared');
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
