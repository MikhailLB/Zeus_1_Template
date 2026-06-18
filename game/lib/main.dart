import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'core/progress_state.dart';
import 'core/save_store.dart';

late final ProgressState progress;

Future<void> main() async {
  runZonedGuarded(_boot, (err, stack) {
    if (kDebugMode) debugPrint('BOOT FATAL: $err\n$stack');
  });
}

Future<void> _boot() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
  ));

  final store = await SaveStore.open();
  progress = ProgressState(store);

  runApp(const ZeusRisingApp());
}
