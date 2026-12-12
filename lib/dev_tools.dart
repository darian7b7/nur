// The developer tools: Diagnostics (hold today's distance) and replaying the welcome (hold "Settings").
// On in debug builds, and in a release for your own phone built with --dart-define=NUR_DEV=true:
//
//     flutter run --release --dart-define=NUR_DEV=true
//     flutter build apk --dart-define=NUR_DEV=true
//
// A Google Play build (flutter build appbundle) has them off, so the compiler leaves them out of it
// entirely; android/app/build.gradle.kts refuses an app bundle built with NUR_DEV.

import 'package:flutter/foundation.dart';

const devTools = kDebugMode || bool.fromEnvironment('NUR_DEV');
