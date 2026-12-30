import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:material_ui/material_ui.dart';

import 'package:whatchord_app/core/core.dart';

import '../widgets/about_section.dart';
import '../widgets/appearance_section.dart';
import '../widgets/chord_display_section.dart';
import '../widgets/input_section.dart';
import '../widgets/key_detection_section.dart';
import '../widgets/playing_mode_section.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, this.scrollToPlayingMode = false});

  /// Scrolls to and reveals the Playing Mode section on open; the tonality
  /// bar's ensemble badge deep-links here.
  final bool scrollToPlayingMode;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _scrollController = ScrollController();
  final _playingModeSectionKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.scrollToPlayingMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_revealPlayingMode());
      });
    }
  }

  /// Scrolls until the Playing Mode section is built (the ListView is lazy,
  /// so its context may not exist until the viewport reaches it), then aligns
  /// it near the top.
  Future<void> _revealPlayingMode() async {
    for (var attempt = 0; attempt < 20; attempt++) {
      if (!mounted) return;
      final sectionContext = _playingModeSectionKey.currentContext;
      if (sectionContext != null && sectionContext.mounted) {
        await Scrollable.ensureVisible(
          sectionContext,
          duration: Motion.of(context)
              .travel(const Duration(milliseconds: 250)),
          curve: Curves.easeInOut,
          alignment: 0,
        );
        return;
      }
      if (!_scrollController.hasClients) return;
      final position = _scrollController.position;
      if (position.pixels >= position.maxScrollExtent) return;
      _scrollController.jumpTo(
        (position.pixels + position.viewportDimension).clamp(
          0,
          position.maxScrollExtent,
        ),
      );
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final toolbarHeight =
        isLandscape && defaultTargetPlatform == TargetPlatform.android
        ? kAndroidLandscapeToolbarHeight
        : kToolbarHeight;

    return Scaffold(
      appBar: AppBar(
        title: Semantics(
          header: true,
          namesRoute: true,
          child: const Text('Settings'),
        ),
        backgroundColor: cs.surfaceContainerLow,
        foregroundColor: cs.onSurface,
        scrolledUnderElevation: 0,
        toolbarHeight: toolbarHeight,
      ),
      body: SafeArea(
        top: false,
        child: Scrollbar(
          controller: _scrollController,
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: [
              const InputSection(),
              const SizedBox(height: 16),
              const ChordDisplaySection(),
              const SizedBox(height: 16),
              const KeyDetectionSection(),
              const SizedBox(height: 16),
              PlayingModeSection(key: _playingModeSectionKey),
              const SizedBox(height: 16),
              const AppearanceSection(),
              const SizedBox(height: 16),
              const AboutSection(),
            ],
          ),
        ),
      ),
    );
  }
}
