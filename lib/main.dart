import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:twitch_procastinator_puncher/firebase_options.dart';
import 'package:twitch_procastinator_puncher/models/config.dart';
import 'package:twitch_procastinator_puncher/providers/app_preferences.dart';
import 'package:twitch_procastinator_puncher/providers/cloud_manager.dart';
import 'package:twitch_procastinator_puncher/providers/participants.dart';
import 'package:twitch_procastinator_puncher/providers/pomodoro_status.dart';
import 'package:twitch_procastinator_puncher/screens/main_screen.dart';
import 'package:window_manager/window_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    final window = WindowManager.instance.getCurrent()!;
    window.isFullScreen = true;
    window.center();
    window.show();
    window.focus();
  }
  if (kIsWeb) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await CloudManager.instance.initialize();
  }

  await declareAppDirectory();
  final preferences = await AppPreferences.factory();
  final participants = await Participants.factory(
      mustFollowForFaming: preferences.mustFollowForFaming.value,
      whitelist: preferences.textWhitelist.text,
      blacklist: preferences.textBlacklist.text);

  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (context) => preferences),
      ChangeNotifierProvider(create: (context) => participants),
      ChangeNotifierProvider(
          create: (context) => PomodoroStatus(
              getNbSession: () => preferences.nbSessions.value,
              getPreSessionCountdownDuration: () =>
                  preferences.usePreSessionCountdown.value
                      ? preferences.preSessionCountdownDuration.value
                      : Duration.zero,
              getActiveDuration: (int index) =>
                  preferences.sessionDurations[index].value,
              getPauseDuration: (int index) =>
                  preferences.pauseDurations[index].value,
              onSessionEnded: participants.addSessionDoneToAllConnected)),
    ],
    child: MaterialApp(
      initialRoute: MainScreen.route,
      routes: {
        MainScreen.route: (ctx) => const MainScreen(),
      },
    ),
  ));
}
