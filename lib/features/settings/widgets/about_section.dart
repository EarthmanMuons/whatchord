import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';
import 'package:whatchord_app/features/onboarding/onboarding.dart';

import '../pages/debug_log_page.dart';
import '../services/settings_reset_service.dart';

class AboutSection extends ConsumerWidget {
  const AboutSection({super.key});

  static final _appStoreReview = Uri.parse(
    'https://apps.apple.com/app/id6758409779?action=write-review',
  );
  static final _googlePlay = Uri.parse(
    'https://play.google.com/store/apps/details?id=com.earthmanmuons.whatchord',
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isIos = Theme.of(context).platform == TargetPlatform.iOS;
    final storeName = isIos ? 'the App Store' : 'Google Play';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'About'),
        Semantics(
          onLongPressHint: 'Copy app version to clipboard',
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('WhatChord'),
            subtitle: ref
                .watch(appVersionProvider)
                .when(
                  data: (v) => Text('Version $v'),
                  loading: () => const Text('Version —'),
                  error: (_, _) => const Text('Version unavailable'),
                ),
            onLongPress: () async {
              final version = ref.read(appVersionProvider).asData?.value;
              if (version == null) return;

              final messenger = Theme.of(context).platform == TargetPlatform.iOS
                  ? ScaffoldMessenger.maybeOf(context)
                  : null;

              await Clipboard.setData(
                ClipboardData(text: 'WhatChord v$version'),
              );

              messenger?.hideCurrentSnackBar();
              messenger?.showSnackBar(
                const SnackBar(
                  content: Text('Copied software version to clipboard'),
                ),
              );
            },
          ),
        ),

        Semantics(
          onTapHint: 'Open help and support',
          child: ListTile(
            leading: const Icon(Icons.support_agent_outlined),
            title: const Text('Help & Support'),
            subtitle: const Text('Instructions, reporting, and contact'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showSupportSheet(
              context,
              onReplayGuide: () {
                ref.read(firstChordGuideActiveProvider.notifier).start();
                // Settings can also open from Explore.
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
            ),
          ),
        ),

        Semantics(
          onTapHint: 'Open $storeName',
          child: ListTile(
            leading: const Icon(Icons.star_outline),
            title: const Text('Rate WhatChord'),
            subtitle: Text('Leave a review on $storeName'),
            trailing: const Icon(Icons.open_in_new),
            onTap: () => unawaited(
              openUrl(context, isIos ? _appStoreReview : _googlePlay),
            ),
          ),
        ),

        Semantics(
          onTapHint: 'Open GitHub repository in browser',
          child: ListTile(
            leading: const Icon(Icons.code),
            title: const Text('Source Code'),
            subtitle: const Text('Browse the repository on GitHub'),
            trailing: const Icon(Icons.open_in_new),
            onTap: () {
              unawaited(
                openUrl(
                  context,
                  Uri.parse('https://github.com/EarthmanMuons/whatchord'),
                ),
              );
            },
          ),
        ),

        Semantics(
          onTapHint: 'Open privacy policy in browser',
          child: ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy Policy'),
            subtitle: const Text('No data collected'),
            trailing: const Icon(Icons.open_in_new),
            onTap: () {
              unawaited(
                openUrl(
                  context,
                  Uri.parse(
                    'https://github.com/EarthmanMuons/whatchord/blob/main/PRIVACY.md',
                  ),
                ),
              );
            },
          ),
        ),

        if (!kReleaseMode)
          Semantics(
            onTapHint: 'Open console logs',
            child: ListTile(
              leading: const Icon(Icons.terminal),
              title: const Text('Console Logs'),
              subtitle: const Text('Captured debug output'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                unawaited(
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DebugLogPage(),
                    ),
                  ),
                );
              },
            ),
          ),

        ListTile(
          leading: const Icon(Icons.restart_alt),
          title: const Text('Reset to Defaults'),
          subtitle: const Text(
            'Clear all saved preferences and disconnect MIDI',
          ),
          onTap: () => unawaited(_confirmReset(context, ref)),
        ),
      ],
    );
  }

  Future<void> _confirmReset(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset to defaults?'),
        content: const Text(
          'This will reset your preferences and forget any saved MIDI devices.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await ref.read(settingsResetProvider).resetAllToDefaults();

    if (context.mounted) {
      await HapticFeedback.lightImpact();
      if (!context.mounted) return;

      ref.read(firstChordGuideActiveProvider.notifier).start();
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }
}
