import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twitch_procastinator_puncher/helpers/file_picker_interface.dart';
import 'package:twitch_procastinator_puncher/models/app_fonts.dart';
import 'package:twitch_procastinator_puncher/models/config.dart';
import 'package:twitch_procastinator_puncher/models/preferenced_element.dart';
import 'package:twitch_procastinator_puncher/models/preferenced_language.dart';
import 'package:twitch_procastinator_puncher/providers/cloud_manager.dart';

export 'package:twitch_procastinator_puncher/models/app_fonts.dart';

String get rootPath => Platform.isWindows ? r'C:\' : '/';

const Map<String, dynamic> _defaultValues = {
  'texts': 0,
  'nbSessions': 4,
  'nextTimeAskingForACoffee': 0,
  'usePreSessionCountdown': false,
  'preSessionCountdownDuration': 0,
  'managerSessionIndividually': false,
  'sessionDuration': 50 * 60,
  'pauseDuration': 10 * 60,
  'countdownBackgroundImage': null,
  'activeBackgroundImage': null,
  'pauseBackgroundImage': null,
  'endBackgroundImage': null,
  'endCountdownSound': null,
  'endActiveSessionSound': null,
  'endPauseSessionSound': null,
  'endWorkingSound': null,
  'backgroundColor': 0x00FFFFFF,
  'backgroundColorHallOfFame': 0xFF2D4AA8,
  'fontPomodoro': 1,
  'textColorHallOfFame': 0xFFFFFFFF,
  'textDuringInitialization': 'Welcome!',
  'textDuringPreSessionCountdown': r'Countdown\n{timer}!',
  'textDuringActiveSession': r'Session {session}/{nbSessions}\n{timer}!',
  'textDuringPauseSession': r'Pause\n{timer}!',
  'textDuringPause': r'Pause!',
  'textDone': r'Congratulation!',
  'saveToTextFile': false,
  'useHallOfFame': true,
  'mustFollowForFaming': true,
  'hallOfFameScrollVelocity': 2000,
  'textTimerHasStarted': r'The session has started! Have a good work!',
  'textTimerPreSessionCountdownHasEnded':
      'The pre-session countdown is done! Let\'s start the session!',
  'textTimerActiveSessionHasEnded':
      r'The session {session} is done! Well done :)',
  'textTimerPauseHasEnded':
      'A new session has started, let\'s get back to work!',
  'textTimerWorkingHasEnded':
      r'We are done! Good job everyone, we have done {doneToday} sessions today, for a grand total of {done}!',
  'textNewcomersGreetings':
      r'Welcome to {username} who has joined for the first time!',
  'textUserHasConnectedGreetings':
      r'Welcome back to {username} who has joined us!',
  'textWhitelist': null,
  'textBlacklist': null,
  'fontHallOfFame': 1,
  'textHallOfFameTitle': 'Hall of fame',
  'textHallOfFameName': 'Name of the viewers',
  'textHallOfFameToday': 'Today',
  'textHallOfFameAlltime': 'All time',
  'textHallOfFameTotal': 'Total',
};

class AppPreferences with ChangeNotifier {
  static String get _savepath => '${appDirectory.path}/$preferencesFilename';
  DateTime? _savedAt;
  DateTime? get savedAt => _savedAt;

  bool forceUpdateFields = false;

  CloudManager get cloud => CloudManager.instance;

  // Everything related to the language
  PreferencedLanguage texts;

  // If the current AppPreferences is connected to the server (only relevent for
  // the web client side)
  bool isConnectedToServer = false;

  // Last visited directory when selecting a file
  Directory _lastVisitedDirectory = Directory('');
  Directory get lastVisitedDirectory => _lastVisitedDirectory;

  // Number of total session
  PreferencedInt nbSessions;

  final PreferencedInt _nextTimeAskingForACoffee;

  // Countdown before the session starts
  PreferencedBool usePreSessionCountdown;
  PreferencedDuration preSessionCountdownDuration;

  // Session time
  PreferencedBool managerSessionIndividually;
  List<PreferencedDuration> sessionDurations;
  List<PreferencedDuration> pauseDurations;

  // Background image during the countdowns
  PreferencedImageFile countdownBackgroundImage;
  PreferencedImageFile activeBackgroundImage;
  PreferencedImageFile pauseBackgroundImage;
  PreferencedImageFile endBackgroundImage;

  // Sound during count downd
  PreferencedSoundFile endCountdownSound;
  PreferencedSoundFile endActiveSessionSound;
  PreferencedSoundFile endPauseSessionSound;
  PreferencedSoundFile endWorkingSound;

  // Colors of the app
  PreferencedColor backgroundColor;
  PreferencedColor backgroundColorHallOfFame;

  // Foreground texts
  TextOnTimer textDuringInitialization;
  TextOnTimer textDuringPreSessionCountdown;
  TextOnTimer textDuringActiveSession;
  TextOnTimer textDuringPauseSession;
  TextOnTimer textDuringPause;
  TextOnTimer textDone;

  AppFonts get fontPomodoro => textDuringInitialization.font;
  set fontPomodoro(AppFonts value) {
    textDuringInitialization.font = value;
    textDuringPreSessionCountdown.font = value;
    textDuringActiveSession.font = value;
    textDuringPauseSession.font = value;
    textDuringPause.font = value;
    textDone.font = value;
  }

  // Some options for the reward redemption
  List<AutomaticReponsePreferenced> automaticResponses;
  void newAutomaticResponse() {
    automaticResponses.add(AutomaticReponsePreferenced(
        command: '', answer: UnformattedPreferencedText('')));
    automaticResponses.last.onChanged = _markAsReadyToSave;
    _markAsReadyToSave();
  }

  void removeAutomaticResponseAt(int index) {
    automaticResponses.removeAt(index);
    _markAsReadyToSave();
  }

  // Some options for the reward redemption
  List<RewardRedemptionPreferenced> rewardRedemptions;
  void newRewardRedemption() {
    rewardRedemptions.add(RewardRedemptionPreferenced());
    rewardRedemptions.last.onChanged = _markAsReadyToSave;
    _markAsReadyToSave();
  }

  void removeRewardRedemptionAt(int index) {
    rewardRedemptions.removeAt(index);
    _markAsReadyToSave();
  }

  // Some options for the hall of fame
  PreferencedBool saveToTextFile;
  PreferencedBool useHallOfFame;
  PreferencedBool mustFollowForFaming;

  PreferencedInt hallOfFameScrollVelocity;

  UnformattedPreferencedText textTimerHasStarted;
  UnformattedPreferencedText textTimerPreSessionCountdownHasEnded;
  UnformattedPreferencedText textTimerActiveSessionHasEnded;
  UnformattedPreferencedText textTimerPauseHasEnded;
  UnformattedPreferencedText textTimerWorkingHasEnded;
  UnformattedPreferencedText textNewcomersGreetings;
  UnformattedPreferencedText textUserHasConnectedGreetings;

  PreferencedText textWhitelist;
  PreferencedText textBlacklist;
  PreferencedText textHallOfFameTitle;
  PreferencedText textHallOfFameName;
  PreferencedText textHallOfFameToday;
  PreferencedText textHallOfFameAlltime;
  PreferencedText textHallOfFameTotal;

  AppFonts get fontHallOfFame => textHallOfFameTitle.font;
  set fontHallOfFame(AppFonts value) {
    textHallOfFameTitle.font = value;
    textHallOfFameName.font = value;
    textHallOfFameToday.font = value;
    textHallOfFameAlltime.font = value;
    textHallOfFameTotal.font = value;
  }

  Color get textColorHallOfFame => textHallOfFameTitle.color;
  set textColorHallOfFame(Color value) {
    textHallOfFameTitle.color = value;
    textHallOfFameName.color = value;
    textHallOfFameToday.color = value;
    textHallOfFameAlltime.color = value;
    textHallOfFameTotal.color = value;
  }

  ///
  /// Returns true if the app should ask to buy me a coffee
  bool get shouldAskToBuyMeACoffee {
    if (_nextTimeAskingForACoffee.value == 0) setNextTimeAskingForACoffee();

    final isDue = DateTime.now().compareTo(DateTime.fromMillisecondsSinceEpoch(
            _nextTimeAskingForACoffee.value)) >
        0;

    if (isDue) {
      setNextTimeAskingForACoffee();
      return true;
    }

    return false;
  }

  ///
  /// Set the next time to ask for a coffee to my next birthday
  void setNextTimeAskingForACoffee() {
    _nextTimeAskingForACoffee.value =
        DateTime(DateTime.now().year + 1, 10, 17).millisecondsSinceEpoch;
  }

  ///
  /// Mark the current internal state as having modifications
  void _markAsReadyToSave() async {
    _isReadyToSave = true;
    notifyListeners();
  }

  bool _isReadyToSave = false;
  bool get isReadyToSave => _isReadyToSave;

  ///
  /// Save the current preferences to a file
  void save({bool forceSave = false}) async {
    if (!_isReadyToSave && !forceSave) return;

    _isReadyToSave = false;
    _savedAt = DateTime.now();

    final serialized = serialize();
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      prefs.setString(preferencesFilename, jsonEncode(serialized));
    } else {
      final file = File(_savepath);
      const encoder = JsonEncoder.withIndent('\t');
      await file.writeAsString(encoder.convert(serialized));
    }

    if (cloud.isConnected) {
      await cloud.savePreferences(serialized);
    }

    notifyListeners();
  }

  Future<void> exportWeb(BuildContext context) async {
    if (!kIsWeb) throw 'exportWeb only works on web-based interface';

    const encoder = JsonEncoder.withIndent('\t');
    final text = encoder.convert(serialize(skipBinaryFiles: true));

    FilePickerInterface.instance
        .saveFile(context, data: text, filename: preferencesFilename);
  }

  Future<void> importWeb(BuildContext context) async {
    if (!kIsWeb) throw 'importWeb only works on web-based interface';

    final result = await FilePickerInterface.instance.pickFile(context);
    if (result == null) return;

    final loadedPreferences = json.decode(utf8.decode(result));

    updateFromSerialized(loadedPreferences);
    _markAsReadyToSave();
  }

  // CONSTRUCTOR AND ACCESSORS

  ///
  /// Main accessor of the AppPreference
  static AppPreferences of(BuildContext context, {listen = true}) =>
      Provider.of<AppPreferences>(context, listen: listen);

  ///
  /// Main constructor of the AppPreferences. If [reload] is false, then the
  /// previously saved folder is ignored
  static Future<AppPreferences> factory({bool reload = true}) async {
    Future<String?> readPreferencesFromDisk() async {
      // Read the previously saved preference file if it exists
      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance();
        return prefs.getString(preferencesFilename);
      } else {
        final preferencesFile = File(_savepath);
        if (!(await preferencesFile.exists())) return null;
        return await preferencesFile.readAsString();
      }
    }

    Map<String, dynamic>? previousPreferences;
    if (CloudManager.instance.isConnected) {
      return (await CloudManager.instance.fetchPreferences()) ??
          await fromSerialized(null);
    } else {
      final preferencesAsString = await readPreferencesFromDisk();
      if (reload && preferencesAsString != null) {
        try {
          previousPreferences = jsonDecode(preferencesAsString);
        } catch (_) {
          previousPreferences = null;
        }
      }
      return fromSerialized(previousPreferences);
    }
  }

  static Future<AppPreferences> fromSerialized(
      Map<String, dynamic>? previousPreferences) async {
    // Call the real constructor
    final nbSessions = await PreferencedInt.deserialize(
        previousPreferences?['nbSessions'], _defaultValues['nbSessions']);
    return AppPreferences._(
        savedAt: previousPreferences?['savedAt'] == null
            ? null
            : DateTime.parse(previousPreferences!['savedAt']),
        nextTimeAskingForACoffee: await PreferencedInt.deserialize(
            previousPreferences?['nextTimeAskingForACoffee'],
            _defaultValues['nextTimeAskingForACoffee']),
        lastVisitedDirectory:
            Directory(previousPreferences?['lastVisitedDirectory'] ?? ''),
        texts: await PreferencedLanguage.deserialize(
            previousPreferences?['texts'], _defaultValues['texts']),
        nbSessions: nbSessions,
        usePreSessionCountdown: await PreferencedBool.deserialize(
            previousPreferences?['usePreSessionCountdown'],
            _defaultValues['usePreSessionCountdown']),
        preSessionCountdownDuration: PreferencedDuration.deserializeSync(
            previousPreferences?['preSessionCountdownDuration'],
            _defaultValues['preSessionCountdownDuration']),
        managerSessionIndividually: await PreferencedBool.deserialize(
            previousPreferences?['managerSessionIndividually'],
            _defaultValues['managerSessionIndividually']),
        sessionDurations: (previousPreferences?['sessionDurations'] as List?)
                ?.map((e) => PreferencedDuration.deserializeSync(
                    e, _defaultValues['sessionDuration']))
                .toList() ??
            [
              for (int i = 0; i < nbSessions.value; i++)
                PreferencedDuration.deserializeSync(
                    null, _defaultValues['sessionDuration'])
            ],
        pauseDurations: (previousPreferences?['pauseDurations'] as List?)
                ?.map((e) => PreferencedDuration.deserializeSync(
                    e, _defaultValues['pauseDuration']))
                .toList() ??
            [
              for (int i = 0; i < nbSessions.value; i++)
                PreferencedDuration.deserializeSync(
                    null, _defaultValues['pauseDuration'])
            ],
        countdownBackgroundImage: await PreferencedImageFile.deserialize(
            previousPreferences?['countdownBackgroundImage']),
        activeBackgroundImage: await PreferencedImageFile.deserialize(
            previousPreferences?['activeBackgroundImage']),
        pauseBackgroundImage: await PreferencedImageFile.deserialize(
            previousPreferences?['pauseBackgroundImage']),
        endBackgroundImage: await PreferencedImageFile.deserialize(
            previousPreferences?['endBackgroundImage']),
        endCountdownSound: await PreferencedSoundFile.deserialize(
            previousPreferences?['endCountdownSound']),
        endActiveSessionSound: await PreferencedSoundFile.deserialize(previousPreferences?['endActiveSessionSound']),
        endPauseSessionSound: await PreferencedSoundFile.deserialize(previousPreferences?['endPauseSessionSound']),
        endWorkingSound: await PreferencedSoundFile.deserialize(previousPreferences?['endWorkingSound']),
        backgroundColor: await PreferencedColor.deserialize(previousPreferences?['backgroundColor'], _defaultValues['backgroundColor']),
        backgroundColorHallOfFame: await PreferencedColor.deserialize(previousPreferences?['backgroundColorHallOfFame'], _defaultValues['backgroundColorHallOfFame']),
        fontPomodoro: previousPreferences?['fontPomodoro'] ?? _defaultValues['fontPomodoro'],
        textColorHallOfFame: previousPreferences?['textColorHallOfFame'] ?? _defaultValues['textColorHallOfFame'],
        textDuringInitialization: await TextOnTimer.deserialize(previousPreferences?['textDuringInitialization'], _defaultValues['textDuringInitialization']),
        textDuringPreSessionCountdown: await TextOnTimer.deserialize(previousPreferences?['textDuringPreSessionCountdown'], _defaultValues['textDuringPreSessionCountdown']),
        textDuringActiveSession: await TextOnTimer.deserialize(previousPreferences?['textDuringActiveSession'], _defaultValues['textDuringActiveSession']),
        textDuringPauseSession: await TextOnTimer.deserialize(previousPreferences?['textDuringPauseSession'], _defaultValues['textDuringPauseSession']),
        textDuringPause: await TextOnTimer.deserialize(previousPreferences?['textDuringPause'], _defaultValues['textDuringPause']),
        textDone: await TextOnTimer.deserialize(previousPreferences?['textDone'], _defaultValues['textDone']),
        automaticResponses: (previousPreferences?['automaticResponses'] as List?)?.map((e) => AutomaticReponsePreferenced.deserializeSync(e)).toList() ?? [],
        rewardRedemptions: (previousPreferences?['rewardRedemptions'] as List?)?.map((e) => RewardRedemptionPreferenced.deserializeSync(e)).toList() ?? [],
        saveToTextFile: await PreferencedBool.deserialize(previousPreferences?['saveToTextFile'], _defaultValues['saveToTextFile']),
        useHallOfFame: await PreferencedBool.deserialize(previousPreferences?['useHallOfFame'], _defaultValues['useHallOfFame']),
        mustFollowForFaming: await PreferencedBool.deserialize(previousPreferences?['mustFollowForFaming'], _defaultValues['mustFollowForFaming']),
        hallOfFameScrollVelocity: await PreferencedInt.deserialize(previousPreferences?['hallOfFameScrollVelocity'], _defaultValues['hallOfFameScrollVelocity']),
        textTimerHasStarted: await UnformattedPreferencedText.deserialize(previousPreferences?['textTimerHasStarted'], _defaultValues['textTimerHasStarted']),
        textTimerPreSessionCountdownHasEnded: await UnformattedPreferencedText.deserialize(previousPreferences?['textTimerPreSessionCountdownHasEnded'], _defaultValues['textTimerPreSessionCountdownHasEnded']),
        textTimerActiveSessionHasEnded: await UnformattedPreferencedText.deserialize(previousPreferences?['textTimerActiveSessionHasEnded'], _defaultValues['textTimerActiveSessionHasEnded']),
        textTimerPauseHasEnded: await UnformattedPreferencedText.deserialize(previousPreferences?['textTimerPauseHasEnded'], _defaultValues['textTimerPauseHasEnded']),
        textTimerWorkingHasEnded: await UnformattedPreferencedText.deserialize(previousPreferences?['textTimerWorkingHasEnded'], _defaultValues['textTimerWorkingHasEnded']),
        textNewcomersGreetings: await UnformattedPreferencedText.deserialize(previousPreferences?['textNewcomersGreetings'], _defaultValues['textNewcomersGreetings']),
        textUserHasConnectedGreetings: await UnformattedPreferencedText.deserialize(previousPreferences?['textUserHasConnectedGreetings'], _defaultValues['textUserHasConnectedGreetings']),
        textWhitelist: await PreferencedText.deserialize(previousPreferences?['textWhitelist']),
        textBlacklist: await PreferencedText.deserialize(previousPreferences?['textBlacklist']),
        fontHallOfFame: previousPreferences?['fontHallOfFame'] ?? _defaultValues['fontHallOfFame'],
        textHallOfFameTitle: await PreferencedText.deserialize(previousPreferences?['textHallOfFameTitle'], _defaultValues['textHallOfFameTitle']),
        textHallOfFameName: await PreferencedText.deserialize(previousPreferences?['textHallOfFameName'], _defaultValues['textHallOfFameName']),
        textHallOfFameToday: await PreferencedText.deserialize(previousPreferences?['textHallOfFameToday'], _defaultValues['textHallOfFameToday']),
        textHallOfFameAlltime: await PreferencedText.deserialize(previousPreferences?['textHallOfFameAlltime'], _defaultValues['textHallOfFameAlltime']),
        textHallOfFameTotal: await PreferencedText.deserialize(previousPreferences?['textHallOfFameTotal'], _defaultValues['textHallOfFameTotal']));
  }

  void copyFrom(AppPreferences newPreferences) {
    _savedAt = newPreferences._savedAt;
    texts = newPreferences.texts;
    nbSessions = newPreferences.nbSessions;
    usePreSessionCountdown = newPreferences.usePreSessionCountdown;
    preSessionCountdownDuration = newPreferences.preSessionCountdownDuration;
    managerSessionIndividually = newPreferences.managerSessionIndividually;
    sessionDurations = newPreferences.sessionDurations;
    pauseDurations = newPreferences.pauseDurations;
    countdownBackgroundImage = newPreferences.countdownBackgroundImage;
    activeBackgroundImage = newPreferences.activeBackgroundImage;
    pauseBackgroundImage = newPreferences.pauseBackgroundImage;
    endBackgroundImage = newPreferences.endBackgroundImage;
    endCountdownSound = newPreferences.endCountdownSound;
    endActiveSessionSound = newPreferences.endActiveSessionSound;
    endPauseSessionSound = newPreferences.endPauseSessionSound;
    endWorkingSound = newPreferences.endWorkingSound;
    backgroundColor = newPreferences.backgroundColor;
    backgroundColorHallOfFame = newPreferences.backgroundColorHallOfFame;
    fontPomodoro = newPreferences.fontPomodoro;
    textColorHallOfFame = newPreferences.textColorHallOfFame;
    textDuringInitialization = newPreferences.textDuringInitialization;
    textDuringPreSessionCountdown =
        newPreferences.textDuringPreSessionCountdown;
    textDuringActiveSession = newPreferences.textDuringActiveSession;
    textDuringPauseSession = newPreferences.textDuringPauseSession;
    textDuringPause = newPreferences.textDuringPause;
    textDone = newPreferences.textDone;
    automaticResponses = newPreferences.automaticResponses;
    rewardRedemptions = newPreferences.rewardRedemptions;
    saveToTextFile = newPreferences.saveToTextFile;
    useHallOfFame = newPreferences.useHallOfFame;
    mustFollowForFaming = newPreferences.mustFollowForFaming;
    hallOfFameScrollVelocity = newPreferences.hallOfFameScrollVelocity;
    textTimerHasStarted = newPreferences.textTimerHasStarted;
    textTimerPreSessionCountdownHasEnded =
        newPreferences.textTimerPreSessionCountdownHasEnded;
    textTimerActiveSessionHasEnded =
        newPreferences.textTimerActiveSessionHasEnded;
    textTimerPauseHasEnded = newPreferences.textTimerPauseHasEnded;
    textTimerWorkingHasEnded = newPreferences.textTimerWorkingHasEnded;
    textNewcomersGreetings = newPreferences.textNewcomersGreetings;
    textUserHasConnectedGreetings =
        newPreferences.textUserHasConnectedGreetings;
    textWhitelist = newPreferences.textWhitelist;
    textBlacklist = newPreferences.textBlacklist;
    fontHallOfFame = newPreferences.fontHallOfFame;
    textHallOfFameTitle = newPreferences.textHallOfFameTitle;
    textHallOfFameName = newPreferences.textHallOfFameName;
    textHallOfFameToday = newPreferences.textHallOfFameToday;
    textHallOfFameAlltime = newPreferences.textHallOfFameAlltime;
    textHallOfFameTotal = newPreferences.textHallOfFameTotal;
    _addAllCallbacks();
  }

  AppPreferences._({
    required DateTime? savedAt,
    required Directory lastVisitedDirectory,
    required this.texts,
    required this.nbSessions,
    required PreferencedInt nextTimeAskingForACoffee,
    required this.usePreSessionCountdown,
    required this.preSessionCountdownDuration,
    required this.managerSessionIndividually,
    required this.sessionDurations,
    required this.pauseDurations,
    required this.countdownBackgroundImage,
    required this.activeBackgroundImage,
    required this.pauseBackgroundImage,
    required this.endBackgroundImage,
    required this.endCountdownSound,
    required this.endActiveSessionSound,
    required this.endPauseSessionSound,
    required this.endWorkingSound,
    required this.backgroundColor,
    required this.backgroundColorHallOfFame,
    required int fontPomodoro,
    required int textColorHallOfFame,
    required this.textDuringInitialization,
    required this.textDuringPreSessionCountdown,
    required this.textDuringActiveSession,
    required this.textDuringPauseSession,
    required this.textDuringPause,
    required this.textDone,
    required this.automaticResponses,
    required this.rewardRedemptions,
    required this.saveToTextFile,
    required this.useHallOfFame,
    required this.mustFollowForFaming,
    required this.hallOfFameScrollVelocity,
    required this.textTimerHasStarted,
    required this.textTimerPreSessionCountdownHasEnded,
    required this.textTimerActiveSessionHasEnded,
    required this.textTimerPauseHasEnded,
    required this.textTimerWorkingHasEnded,
    required this.textNewcomersGreetings,
    required this.textUserHasConnectedGreetings,
    required this.textWhitelist,
    required this.textBlacklist,
    required int fontHallOfFame,
    required this.textHallOfFameTitle,
    required this.textHallOfFameName,
    required this.textHallOfFameToday,
    required this.textHallOfFameAlltime,
    required this.textHallOfFameTotal,
  })  : _savedAt = savedAt,
        _lastVisitedDirectory = lastVisitedDirectory,
        _nextTimeAskingForACoffee = nextTimeAskingForACoffee {
    _addAllCallbacks();

    // Force the repainting of the colors
    this.fontPomodoro = AppFonts.values[fontPomodoro];
    this.fontHallOfFame = AppFonts.values[fontHallOfFame];
    this.textColorHallOfFame = Color(textColorHallOfFame);
    _isReadyToSave = false;
  }

  // INTERNAL METHODS
  ///
  /// Copy a file and return the name of the new file
  void _setLastVisited(Directory path) {
    _lastVisitedDirectory = path;
  }

  ///
  /// All the keys in the serialized data that holds a raw field with raw data
  static List<String> get rawBinarySerializedKeys => [
        'countdownBackgroundImage',
        'activeBackgroundImage',
        'pauseBackgroundImage',
        'endBackgroundImage',
        'endCountdownSound',
        'endActiveSessionSound',
        'endPauseSessionSound',
        'endWorkingSound',
      ];

  ///
  /// Serialize all the values
  Map<String, dynamic> serialize({bool skipBinaryFiles = false}) => {
        'savedAt': _savedAt?.toIso8601String(),
        'lastVisitedDirectory': _lastVisitedDirectory.path,
        'texts': texts.serialize(),
        'nbSessions': nbSessions.serialize(),
        'nextTimeAskingForACoffee': _nextTimeAskingForACoffee.serialize(),
        'usePreSessionCountdown': usePreSessionCountdown.serialize(),
        'preSessionCountdownDuration': preSessionCountdownDuration.serialize(),
        'managerSessionIndividually': managerSessionIndividually.serialize(),
        'sessionDurations': sessionDurations.map((e) => e.serialize()).toList(),
        'pauseDurations': pauseDurations.map((e) => e.serialize()).toList(),
        'countdownBackgroundImage':
            skipBinaryFiles ? null : countdownBackgroundImage.serialize(),
        'activeBackgroundImage':
            skipBinaryFiles ? null : activeBackgroundImage.serialize(),
        'pauseBackgroundImage':
            skipBinaryFiles ? null : pauseBackgroundImage.serialize(),
        'endBackgroundImage':
            skipBinaryFiles ? null : endBackgroundImage.serialize(),
        'endCountdownSound':
            skipBinaryFiles ? null : endCountdownSound.serialize(),
        'endActiveSessionSound':
            skipBinaryFiles ? null : endActiveSessionSound.serialize(),
        'endPauseSessionSound':
            skipBinaryFiles ? null : endPauseSessionSound.serialize(),
        'endWorkingSound': skipBinaryFiles ? null : endWorkingSound.serialize(),
        'backgroundColor': backgroundColor.serialize(),
        'backgroundColorHallOfFame': backgroundColorHallOfFame.serialize(),
        'fontPomodoro': fontPomodoro.index,
        'textColorHallOfFame': textColorHallOfFame.toARGB32(),
        'textDuringInitialization': textDuringInitialization.serialize(),
        'textDuringPreSessionCountdown':
            textDuringPreSessionCountdown.serialize(),
        'textDuringActiveSession': textDuringActiveSession.serialize(),
        'textDuringPauseSession': textDuringPauseSession.serialize(),
        'textDuringPause': textDuringPause.serialize(),
        'textDone': textDone.serialize(),
        'automaticResponses':
            automaticResponses.map((e) => e.serialize()).toList(),
        'rewardRedemptions':
            rewardRedemptions.map((e) => e.serialize()).toList(),
        'saveToTextFile': saveToTextFile.serialize(),
        'useHallOfFame': useHallOfFame.serialize(),
        'mustFollowForFaming': mustFollowForFaming.serialize(),
        'hallOfFameScrollVelocity': hallOfFameScrollVelocity.serialize(),
        'textTimerHasStarted': textTimerHasStarted.serialize(),
        'textTimerPreSessionCountdownHasEnded':
            textTimerPreSessionCountdownHasEnded.serialize(),
        'textTimerActiveSessionHasEnded':
            textTimerActiveSessionHasEnded.serialize(),
        'textTimerPauseHasEnded': textTimerPauseHasEnded.serialize(),
        'textTimerWorkingHasEnded': textTimerWorkingHasEnded.serialize(),
        'textNewcomersGreetings': textNewcomersGreetings.serialize(),
        'textUserHasConnectedGreetings':
            textUserHasConnectedGreetings.serialize(),
        'textWhitelist': textWhitelist.serialize(),
        'textBlacklist': textBlacklist.serialize(),
        'fontHallOfFame': fontHallOfFame.index,
        'textHallOfFameTitle': textHallOfFameTitle.serialize(),
        'textHallOfFameName': textHallOfFameName.serialize(),
        'textHallOfFameToday': textHallOfFameToday.serialize(),
        'textHallOfFameAlltime': textHallOfFameAlltime.serialize(),
        'textHallOfFameTotal': textHallOfFameTotal.serialize(),
      };

  ///
  /// Reset the app configuration to their original values
  void reset() async {
    texts =
        await PreferencedLanguage.deserialize(null, _defaultValues['texts']);
    nbSessions =
        await PreferencedInt.deserialize(null, _defaultValues['nbSessions']);
    usePreSessionCountdown = await PreferencedBool.deserialize(
        null, _defaultValues['usePreSessionCountdown']);
    preSessionCountdownDuration = PreferencedDuration.deserializeSync(
        null, _defaultValues['preSessionCountdownDuration']);
    managerSessionIndividually = await PreferencedBool.deserialize(
        null, _defaultValues['managerSessionIndividually']);
    sessionDurations = [
      for (int i = 0; i < nbSessions.value; i++)
        PreferencedDuration.deserializeSync(
            null, _defaultValues['sessionDuration'])
    ];
    pauseDurations = [
      for (int i = 0; i < nbSessions.value; i++)
        PreferencedDuration.deserializeSync(
            null, _defaultValues['pauseDuration'])
    ];
    countdownBackgroundImage = await PreferencedImageFile.deserialize(null);
    activeBackgroundImage = await PreferencedImageFile.deserialize(null);
    pauseBackgroundImage = await PreferencedImageFile.deserialize(null);
    endBackgroundImage = await PreferencedImageFile.deserialize(null);
    endCountdownSound = await PreferencedSoundFile.deserialize(null);
    endActiveSessionSound = await PreferencedSoundFile.deserialize(null);
    endPauseSessionSound = await PreferencedSoundFile.deserialize(null);
    endWorkingSound = await PreferencedSoundFile.deserialize(null);
    backgroundColor = await PreferencedColor.deserialize(
        null, _defaultValues['backgroundColor']);
    backgroundColorHallOfFame = await PreferencedColor.deserialize(
        null, _defaultValues['backgroundColorHallOfFame']);
    textDuringInitialization = await TextOnTimer.deserialize(
        null, _defaultValues['textDuringInitialization']);
    textDuringPreSessionCountdown = await TextOnTimer.deserialize(
        null, _defaultValues['textDuringPreSessionCountdown']);
    textDuringActiveSession = await TextOnTimer.deserialize(
        null, _defaultValues['textDuringActiveSession']);
    textDuringPauseSession = await TextOnTimer.deserialize(
        null, _defaultValues['textDuringPauseSession']);
    textDuringPause =
        await TextOnTimer.deserialize(null, _defaultValues['textDuringPause']);
    textDone = await TextOnTimer.deserialize(null, _defaultValues['textDone']);
    automaticResponses = [];
    rewardRedemptions = [];
    saveToTextFile = await PreferencedBool.deserialize(
        null, _defaultValues['saveToTextFile']);
    useHallOfFame = await PreferencedBool.deserialize(
        null, _defaultValues['useHallOfFame']);
    mustFollowForFaming = await PreferencedBool.deserialize(
        null, _defaultValues['mustFollowForFaming']);
    hallOfFameScrollVelocity = await PreferencedInt.deserialize(
        null, _defaultValues['hallOfFameScrollVelocity']);
    textTimerHasStarted = await UnformattedPreferencedText.deserialize(
        null, _defaultValues['textTimerHasStarted']);
    textTimerPreSessionCountdownHasEnded =
        await UnformattedPreferencedText.deserialize(
            null, _defaultValues['textTimerPreSessionCountdownHasEnded']);
    textTimerActiveSessionHasEnded =
        await UnformattedPreferencedText.deserialize(
            null, _defaultValues['textTimerActiveSessionHasEnded']);
    textTimerPauseHasEnded = await UnformattedPreferencedText.deserialize(
        null, _defaultValues['textTimerPauseHasEnded']);
    textTimerWorkingHasEnded = await UnformattedPreferencedText.deserialize(
        null, _defaultValues['textTimerWorkingHasEnded']);
    textNewcomersGreetings = await UnformattedPreferencedText.deserialize(
        null, _defaultValues['textNewcomersGreetings']);
    textUserHasConnectedGreetings =
        await UnformattedPreferencedText.deserialize(
            null, _defaultValues['textUserHasConnectedGreetings']);
    textWhitelist = await PreferencedText.deserialize(null);
    textBlacklist = await PreferencedText.deserialize(null);
    textHallOfFameTitle = await PreferencedText.deserialize(
        null, _defaultValues['textHallOfFameTitle']);
    textHallOfFameName = await PreferencedText.deserialize(
        null, _defaultValues['textHallOfFameName']);
    textHallOfFameToday = await PreferencedText.deserialize(
        null, _defaultValues['textHallOfFameToday']);
    textHallOfFameAlltime = await PreferencedText.deserialize(
        null, _defaultValues['textHallOfFameAlltime']);
    textHallOfFameTotal = await PreferencedText.deserialize(
        null, _defaultValues['textHallOfFameTotal']);

    _addAllCallbacks();

    // Special cases
    fontPomodoro = AppFonts.values[_defaultValues['fontPomodoro']];
    textColorHallOfFame = Color(_defaultValues['textColorHallOfFame']);
    fontHallOfFame = AppFonts.values[_defaultValues['fontHallOfFame']];

    _markAsReadyToSave();
  }

  ///
  /// Reset the app configuration to their original values
  void updateFromSerialized(Map<String, dynamic> map) async {
    texts = await PreferencedLanguage.deserialize(map['texts']);
    nbSessions = await PreferencedInt.deserialize(map['nbSessions']);
    usePreSessionCountdown = await PreferencedBool.deserialize(
        map['usePreSessionCountdown'],
        _defaultValues['usePreSessionCountdown']);
    preSessionCountdownDuration = PreferencedDuration.deserializeSync(
        map['preSessionCountdownDuration'],
        _defaultValues['preSessionCountdownDuration']);
    managerSessionIndividually =
        await PreferencedBool.deserialize(map['managerSessionIndividually']);
    sessionDurations = (map['sessionDurations'] as List)
        .map((e) => PreferencedDuration.deserializeSync(e))
        .toList();
    pauseDurations = (map['pauseDurations'] as List)
        .map((e) => PreferencedDuration.deserializeSync(e))
        .toList();
    backgroundColor =
        await PreferencedColor.deserialize(map['backgroundColor']);
    backgroundColorHallOfFame =
        await PreferencedColor.deserialize(map['backgroundColorHallOfFame']);
    textDuringInitialization =
        await TextOnTimer.deserialize(map['textDuringInitialization']);
    textDuringPreSessionCountdown =
        await TextOnTimer.deserialize(map['textDuringPreSessionCountdown']);
    textDuringActiveSession =
        await TextOnTimer.deserialize(map['textDuringActiveSession']);
    textDuringPauseSession =
        await TextOnTimer.deserialize(map['textDuringPauseSession']);
    textDuringPause = await TextOnTimer.deserialize(map['textDuringPause']);
    textDone = await TextOnTimer.deserialize(map['textDone']);
    automaticResponses = (map['automaticResponses'] as List?)
            ?.map((e) => AutomaticReponsePreferenced.deserializeSync(e))
            .toList() ??
        [];
    rewardRedemptions = (map['rewardRedemptions'] as List?)
            ?.map((e) => RewardRedemptionPreferenced.deserializeSync(e))
            .toList() ??
        [];
    saveToTextFile = await PreferencedBool.deserialize(map['saveToTextFile']);
    useHallOfFame = await PreferencedBool.deserialize(map['useHallOfFame']);
    mustFollowForFaming =
        await PreferencedBool.deserialize(map['mustFollowForFaming']);
    hallOfFameScrollVelocity =
        await PreferencedInt.deserialize(map['hallOfFameScrollVelocity']);
    textTimerHasStarted = await UnformattedPreferencedText.deserialize(
        map['textTimerHasStarted']);
    textTimerPreSessionCountdownHasEnded =
        await UnformattedPreferencedText.deserialize(
            map['textTimerPreSessionCountdownHasEnded']);
    textTimerActiveSessionHasEnded =
        await UnformattedPreferencedText.deserialize(
            map['textTimerActiveSessionHasEnded']);
    textTimerPauseHasEnded = await UnformattedPreferencedText.deserialize(
        map['textTimerPauseHasEnded']);
    textTimerWorkingHasEnded = await UnformattedPreferencedText.deserialize(
        map['textTimerWorkingHasEnded']);
    textNewcomersGreetings = await UnformattedPreferencedText.deserialize(
        map['textNewcomersGreetings']);
    textUserHasConnectedGreetings =
        await UnformattedPreferencedText.deserialize(
            map['textUserHasConnectedGreetings']);
    textWhitelist = await PreferencedText.deserialize(map['textWhitelist']);
    textBlacklist = await PreferencedText.deserialize(map['textBlacklist']);
    textHallOfFameTitle =
        await PreferencedText.deserialize(map['textHallOfFameTitle']);
    textHallOfFameName =
        await PreferencedText.deserialize(map['textHallOfFameName']);
    textHallOfFameToday =
        await PreferencedText.deserialize(map['textHallOfFameToday']);
    textHallOfFameAlltime =
        await PreferencedText.deserialize(map['textHallOfFameAlltime']);
    textHallOfFameTotal =
        await PreferencedText.deserialize(map['textHallOfFameTotal']);
  }

  void _addAllCallbacks() {
    // Set the necessary callback
    texts.onChanged = _markAsReadyToSave;
    nbSessions.onChanged = () async {
      if (sessionDurations.length < nbSessions.value) {
        for (int i = sessionDurations.length; i < nbSessions.value; i++) {
          sessionDurations.add(await PreferencedDuration.deserialize(
              sessionDurations.isNotEmpty
                  ? sessionDurations[0].value.inSeconds
                  : _defaultValues['sessionDuration']));
          sessionDurations.last.onChanged = _markAsReadyToSave;

          pauseDurations.add(await PreferencedDuration.deserialize(
              pauseDurations.isNotEmpty
                  ? pauseDurations[0].value.inSeconds
                  : _defaultValues['pauseDuration']));
          pauseDurations.last.onChanged = _markAsReadyToSave;
        }
      } else if (sessionDurations.length > nbSessions.value) {
        for (int i = sessionDurations.length - 1; i >= nbSessions.value; i--) {
          sessionDurations.removeAt(i);
          pauseDurations.removeAt(i);
        }
      } else {
        // Do nothing
      }
      _markAsReadyToSave();
    };
    _nextTimeAskingForACoffee.onChanged = _markAsReadyToSave;
    usePreSessionCountdown.onChanged = _markAsReadyToSave;
    preSessionCountdownDuration.onChanged = _markAsReadyToSave;
    managerSessionIndividually.onChanged = _markAsReadyToSave;

    for (final duration in sessionDurations) {
      duration.onChanged = _markAsReadyToSave;
    }
    for (final duration in pauseDurations) {
      duration.onChanged = _markAsReadyToSave;
    }
    countdownBackgroundImage.onChanged = _markAsReadyToSave;
    countdownBackgroundImage.lastVisitedFolderCallback = _setLastVisited;
    activeBackgroundImage.onChanged = _markAsReadyToSave;
    activeBackgroundImage.lastVisitedFolderCallback = _setLastVisited;
    pauseBackgroundImage.onChanged = _markAsReadyToSave;
    pauseBackgroundImage.lastVisitedFolderCallback = _setLastVisited;
    endBackgroundImage.onChanged = _markAsReadyToSave;
    endBackgroundImage.lastVisitedFolderCallback = _setLastVisited;

    endCountdownSound.onChanged = _markAsReadyToSave;
    endCountdownSound.lastVisitedFolderCallback = _setLastVisited;
    endActiveSessionSound.onChanged = _markAsReadyToSave;
    endActiveSessionSound.lastVisitedFolderCallback = _setLastVisited;
    endPauseSessionSound.onChanged = _markAsReadyToSave;
    endPauseSessionSound.lastVisitedFolderCallback = _setLastVisited;
    endWorkingSound.onChanged = _markAsReadyToSave;
    endWorkingSound.lastVisitedFolderCallback = _setLastVisited;

    backgroundColor.onChanged = _markAsReadyToSave;
    backgroundColorHallOfFame.onChanged = _markAsReadyToSave;

    textDuringInitialization.onChanged = _markAsReadyToSave;
    textDuringPreSessionCountdown.onChanged = _markAsReadyToSave;
    textDuringActiveSession.onChanged = _markAsReadyToSave;
    textDuringPauseSession.onChanged = _markAsReadyToSave;
    textDuringPause.onChanged = _markAsReadyToSave;
    textDone.onChanged = _markAsReadyToSave;

    for (var automaticResponse in automaticResponses) {
      automaticResponse.onChanged = _markAsReadyToSave;
    }

    for (var rewardRedemption in rewardRedemptions) {
      rewardRedemption.onChanged = _markAsReadyToSave;
    }

    saveToTextFile.onChanged = _markAsReadyToSave;
    useHallOfFame.onChanged = _markAsReadyToSave;
    mustFollowForFaming.onChanged = _markAsReadyToSave;

    textTimerHasStarted.onChanged = _markAsReadyToSave;
    textTimerPreSessionCountdownHasEnded.onChanged = _markAsReadyToSave;
    textTimerActiveSessionHasEnded.onChanged = _markAsReadyToSave;
    textTimerPauseHasEnded.onChanged = _markAsReadyToSave;
    textTimerWorkingHasEnded.onChanged = _markAsReadyToSave;
    textNewcomersGreetings.onChanged = _markAsReadyToSave;
    textUserHasConnectedGreetings.onChanged = _markAsReadyToSave;
    textBlacklist.onChanged = _markAsReadyToSave;

    hallOfFameScrollVelocity.onChanged = _markAsReadyToSave;
    textHallOfFameTitle.onChanged = _markAsReadyToSave;
    textHallOfFameName.onChanged = _markAsReadyToSave;
    textHallOfFameToday.onChanged = _markAsReadyToSave;
    textHallOfFameAlltime.onChanged = _markAsReadyToSave;
    textHallOfFameTotal.onChanged = _markAsReadyToSave;
  }
}
