import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'core/progress_state.dart';
import 'core/save_store.dart';
import 'relay/device_agent.dart';
import 'relay/link_probe.dart';
import 'relay/signal_hub.dart';
import 'relay/source_resolver.dart';
import 'relay/vault.dart';
import 'relay/verdict_gateway.dart';

/// White-part game progress, shared by the native game screens.
late final ProgressState progress;

Future<void> main() async {
  runZonedGuarded(_boot, (err, stack) {
    if (kDebugMode) debugPrint('BOOT FATAL: $err\n$stack');
  });
}

Future<void> _boot() async {
  WidgetsFlutterBinding.ensureInitialized();

  // All orientations during resolution: the shell may run landscape, the
  // native game re-locks to portrait once it takes over.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
  ));

  await _bringUpFirebase();
  await deviceAgent.warmUp();

  final vault = Vault();
  await vault.open();

  final linkProbe = LinkProbe();
  final resolver = SourceResolver();
  final gateway = VerdictGateway(vault);
  final signalHub = SignalHub(vault);
  await signalHub.ignite();

  // Native game save data (offline route).
  final store = await SaveStore.open();
  progress = ProgressState(store);

  runApp(
    ZeusRoot(
      vault: vault,
      linkProbe: linkProbe,
      resolver: resolver,
      gateway: gateway,
      signalHub: signalHub,
    ),
  );
}

Future<void> _bringUpFirebase() async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
    );
  } catch (e) {
    if (kDebugMode) debugPrint('Firebase unavailable, continuing: $e');
  }
}
