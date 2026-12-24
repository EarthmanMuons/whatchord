import 'package:flutter/foundation.dart';

// Set to true for ad-hoc demo builds (e.g. iOS device untethered from Xcode).
const bool _forceDemoSupport = false;

/// Whether the hidden title gestures that stage demos and screenshots work.
const bool demoGesturesEnabled =
    kDebugMode || kProfileMode || _forceDemoSupport;
