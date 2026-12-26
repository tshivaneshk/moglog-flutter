import 'package:flutter/material.dart';

import '../../core/design_system/components.dart';
import '../../core/design_system/icons.dart';
import '../../core/design_system/shapes.dart';
import '../../core/design_system/theme.dart';
import '../../core/design_system/tokens.dart';

class PrivacyScreen extends StatefulWidget {
  final VoidCallback onBack;

  const PrivacyScreen({super.key, required this.onBack});

  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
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

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.typo;

    return Scaffold(
      backgroundColor: c.background,
      body: Column(
        children: [
          IosLargeTitleHeader(
            title: 'Privacy & Security',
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
                64,
              ),
              children: [
                IosCard(
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: c.accentSubtle,
                          borderRadius: MoglogShapes.control,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          MoglogIcons.shield,
                          size: 22,
                          color: c.accentText,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Built for Local-First Privacy',
                              style: t.headline.copyWith(color: c.label),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Your library and watch progress stay encrypted on your device.',
                              style:
                                  t.footnote.copyWith(color: c.secondaryLabel),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const IosGroupedSection(
                  header: 'On-Device Protection',
                  children: [
                    IosGroupedRow(
                      title: 'Private Local Library',
                      subtitle: 'Watchlist & ratings stay protected on device',
                      infoDescription:
                          'Everything you track is saved privately inside the app with strong on-device protection.',
                    ),
                    IosGroupedRow(
                      title: 'Built-In Safe Connection',
                      subtitle: 'No personal API key needed',
                      infoDescription:
                          'Show details and posters load over a secure connection through Moglog\'s service. You never need to create or share an API key.',
                    ),
                    IosGroupedRow(
                      title: 'Excluded from Auto-Backup',
                      subtitle: 'App data stays off automatic device transfers',
                      infoDescription:
                          'Your private library is excluded from automatic system backups so it only moves when you choose to back it up.',
                      showDivider: false,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const IosGroupedSection(
                  header: 'Optional Cloud Sync',
                  children: [
                    IosGroupedRow(
                      title: 'Password Cloud Lock',
                      subtitle: 'Locked on your device before syncing',
                      infoDescription:
                          'When you set a cloud backup password, your library is locked on your phone before anything is uploaded.',
                    ),
                    IosGroupedRow(
                      title: 'Full Account Control',
                      subtitle: 'Export backups or delete cloud data anytime',
                      infoDescription:
                          'You can export a portable backup or permanently delete your cloud data and account anytime from Settings.',
                      showDivider: false,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const IosGroupedSection(
                  header: 'Third-Party Services',
                  footer: 'Uses the TMDB API; not endorsed by TMDB.',
                  children: [
                    IosGroupedRow(
                      title: 'The Movie Database (TMDB)',
                      subtitle: 'Fetches posters, episodes & watch links',
                      infoDescription:
                          'Provides show info, posters, episode lists, and streaming links through Moglog\'s secure service.',
                    ),
                    IosGroupedRow(
                      title: 'Google Firebase (Optional)',
                      subtitle: 'Used only when signed in for sync & circle',
                      infoDescription:
                          'Used only if you sign in for optional cloud backup and Watch Circle friends.',
                      showDivider: false,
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
