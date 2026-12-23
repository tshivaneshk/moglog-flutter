import 'dart:convert';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../app/ios_bottom_tab_bar.dart';
import '../../app/providers.dart';
import '../../core/design_system/components.dart';
import '../../core/design_system/icons.dart';
import '../../core/design_system/theme.dart';
import '../../core/design_system/tokens.dart';
import '../../core/network/image_cache_manager.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  final VoidCallback onNavigateToAccount;
  final VoidCallback onNavigateToWatchCircle;
  final VoidCallback onNavigateToAppearance;
  final VoidCallback onNavigateToAdvanced;
  final VoidCallback onNavigateToAbout;

  const SettingsScreen({
    super.key,
    required this.onNavigateToAccount,
    required this.onNavigateToWatchCircle,
    required this.onNavigateToAppearance,
    required this.onNavigateToAdvanced,
    required this.onNavigateToAbout,
  });

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<bool> _headerCollapsed = ValueNotifier<bool>(false);
  String _versionName = '3.2.1';
  String _cachedAvatarBase64 = '';
  MemoryImage? _cachedAvatarImage;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    PackageInfo.fromPlatform().then((info) {
      if (mounted && info.version.isNotEmpty) {
        setState(() => _versionName = info.version);
      }
    }).catchError((_) {});
  }

  void _onScroll() {
    final offset = _scrollController.offset;
    if (!_headerCollapsed.value && offset > 56) {
      _headerCollapsed.value = true;
    } else if (_headerCollapsed.value && offset < 16) {
      _headerCollapsed.value = false;
    }
  }

  @override
  void dispose() {
    _headerCollapsed.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _toggleEpisodeReminders(bool enabled) async {
    if (enabled && (Platform.isAndroid || Platform.isIOS)) {
      final status = await Permission.notification.request();
      if (!status.isGranted) {
        ref.read(toastProvider.notifier).show(
              'Notification permission is required for episode reminders.',
            );
        return;
      }
    }
    await ref.read(settingsStoreProvider).setEpisodeRemindersEnabled(enabled);
    final scheduler = ref.read(backgroundSchedulerProvider);
    if (enabled) {
      scheduler.enableEpisodeReminders(runImmediateCheck: true);
      ref
          .read(toastProvider.notifier)
          .show('Episode air-date reminders enabled');
    } else {
      scheduler.disableEpisodeReminders();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.typo;
    final settings = ref.watch(currentSettingsProvider);
    final authState = ref.watch(authControllerProvider);
    final user = authState.user;

    final displayName = settings.customDisplayName.trim().isNotEmpty
        ? settings.customDisplayName.trim()
        : (user?.displayName ?? 'Moglog Guest');
    final emailSubtitle = user != null
        ? (user.email ?? 'Signed in with Google')
        : 'Sign in for Cloud Sync & Watch Circle';

    ImageProvider? avatarImg;
    final rawBase64 = settings.customProfileImageBase64.trim();
    if (rawBase64.isNotEmpty) {
      if (rawBase64 != _cachedAvatarBase64) {
        _cachedAvatarBase64 = rawBase64;
        try {
          _cachedAvatarImage = MemoryImage(base64Decode(rawBase64));
        } catch (_) {
          _cachedAvatarImage = null;
        }
      }
      avatarImg = _cachedAvatarImage;
    } else {
      _cachedAvatarBase64 = '';
      _cachedAvatarImage = null;
      if ((user?.photoURL ?? '').isNotEmpty) {
        avatarImg = CachedNetworkImageProvider(
          user!.photoURL!,
          cacheManager: MoglogImageCacheManager.instance,
        );
      }
    }

    final shellBottomPad = MoglogLayout.shellScrollBottomPadding(context);

    return TabRetapListener(
      branchIndex: 3,
      scrollController: _scrollController,
      child: Scaffold(
        backgroundColor: c.background,
        body: Column(
          children: [
            ValueListenableBuilder<bool>(
              valueListenable: _headerCollapsed,
              builder: (context, collapsed, _) => IosLargeTitleHeader(
                title: 'Settings',
                collapsed: collapsed,
              ),
            ),
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: EdgeInsets.fromLTRB(
                  MoglogSpacing.md,
                  MoglogSpacing.sm,
                  MoglogSpacing.md,
                  shellBottomPad,
                ),
                children: [
                  // Top Hero Profile Card
                  IosCard(
                    onTap: widget.onNavigateToAccount,
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: c.tertiaryBackground,
                          backgroundImage: avatarImg,
                          child: avatarImg == null
                              ? Icon(
                                  MoglogIcons.person,
                                  size: 26,
                                  color: c.accentText,
                                )
                              : null,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                style: t.title3.copyWith(color: c.label),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                emailSubtitle,
                                style: t.footnote.copyWith(
                                  color: c.secondaryLabel,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          MoglogIcons.chevronRight,
                          size: 18,
                          color: c.tertiaryLabel,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Connected Services
                  IosGroupedSection(
                    header: 'Connected Services',
                    children: [
                      IosGroupedRow(
                        title: 'Watch Circle & Friends',
                        subtitle: user != null
                            ? '${authState.circleFriends.length} connected friend${authState.circleFriends.length == 1 ? "" : "s"}'
                            : 'Taste Blend, race & nudges',
                        icon: MoglogIcons.users,
                        iconBackground: c.accent,
                        showChevron: true,
                        showDivider: user != null,
                        onTap: widget.onNavigateToWatchCircle,
                      ),
                      if (user != null)
                        IosSwitchRow(
                          title: 'Share My Watch Activity',
                          subtitle: 'Visible to Watch Circle friends',
                          icon: MoglogIcons.sparkles,
                          iconBackground: c.statusPlanned,
                          value: settings.watchCircleSharingEnabled,
                          showDivider: false,
                          onChanged: (v) async {
                            await ref
                                .read(settingsStoreProvider)
                                .setWatchCircleSharingEnabled(v);
                            await ref
                                .read(watchCircleRepositoryProvider)
                                .publishMyActivity(
                                  ref.read(currentDramasProvider),
                                );
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Preferences
                  IosGroupedSection(
                    header: 'Preferences',
                    children: [
                      IosGroupedRow(
                        title: 'Appearance',
                        subtitle: 'Theme, poster tint & layout',
                        icon: MoglogIcons.sunMoon,
                        iconBackground: c.statusWatching,
                        showChevron: true,
                        onTap: widget.onNavigateToAppearance,
                      ),
                      IosGroupedRow(
                        title: 'Advanced & Storage',
                        subtitle: 'App lock, backups, bin & TMDB key',
                        icon: MoglogIcons.shield,
                        iconBackground: c.statusPlanned,
                        showChevron: true,
                        showDivider: false,
                        onTap: widget.onNavigateToAdvanced,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Notifications
                  IosGroupedSection(
                    header: 'Notifications',
                    footer:
                        'Checks Watching shows every 12h for today\'s episodes.',
                    children: [
                      IosSwitchRow(
                        title: 'Episode Air-Date Reminders',
                        subtitle: 'Notify when new episodes air',
                        icon: MoglogIcons.bell,
                        iconBackground: c.destructive,
                        value: settings.episodeRemindersEnabled,
                        showDivider: false,
                        onChanged: _toggleEpisodeReminders,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // About
                  IosGroupedSection(
                    header: 'About',
                    footer: 'Uses the TMDB API; not endorsed by TMDB.',
                    children: [
                      IosGroupedRow(
                        title: 'About',
                        subtitle: 'Developer, updates & legal',
                        icon: MoglogIcons.award,
                        iconBackground: c.accent,
                        showChevron: true,
                        onTap: widget.onNavigateToAbout,
                      ),
                      IosGroupedRow(
                        title: 'Version',
                        trailing: Text(
                          _versionName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.subhead.copyWith(color: c.secondaryLabel),
                        ),
                        showDivider: false,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
