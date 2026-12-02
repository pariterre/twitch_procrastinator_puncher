import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:twitch_procastinator_puncher/helpers/generic_listener.dart';
import 'package:twitch_procastinator_puncher/helpers/normalize_cloud_data.dart';
import 'package:twitch_procastinator_puncher/models/participant.dart';
import 'package:twitch_procastinator_puncher/providers/app_preferences.dart';
import 'package:twitch_procastinator_puncher/providers/participants.dart';

export 'package:firebase_auth/firebase_auth.dart';

class CloudManager {
  bool get useCloudManager => kIsWeb;

  ///
  /// Create the singleton
  static CloudManager? _instance;
  CloudManager._() {
    if (useCloudManager) {
      FirebaseAuth.instance
          .authStateChanges()
          .listen(_notifyForAuthStateChanges);
    }
  }

  static CloudManager get instance {
    _instance ??= CloudManager._();
    return _instance!;
  }

  final _initializeCompleter = Completer<bool>();
  Future<void> initialize() async {
    await _initializeCompleter.future;
  }

  User? _user;
  bool get isConnected => _user != null;
  bool get isNotConnected => !isConnected;
  final onConnectionStatusChanged = GenericListener();
  void _notifyForAuthStateChanges(User? user) {
    if (!_initializeCompleter.isCompleted) _initializeCompleter.complete(true);
    _user = user;
    onConnectionStatusChanged.notifyListeners((callback) => callback());
  }

  /// SignIn via email
  Future<User?> signIn(
      {required String email, required String password}) async {
    try {
      final user = (await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      ))
          .user;

      return user;
    } on Exception {
      return null;
    }
  }

  Future<User?> createUser(
      {required String email, required String password}) async {
    try {
      return (await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      ))
          .user;
    } on Exception {
      return null;
    }
  }

  Future<void> disconnect() async {
    await FirebaseAuth.instance.signOut();
  }

  Future<AppPreferences?> fetchPreferences() async {
    if (isNotConnected) return null;

    final db = FirebaseFirestore.instance;
    final preferencesData = normalizeCloudData((await db
            .collection('users')
            .doc(_user!.uid)
            .collection('data')
            .doc('preferences')
            .get())
        .data()) as Map<String, dynamic>?;

    // Put all the binary files into the serialized data
    Future<void> fetchAndPushBinaryData(
        Map<String, dynamic> data, String key) async {
      final storage = FirebaseStorage.instance.ref();
      try {
        final rawData = await storage
            .child('users')
            .child(_user!.uid)
            .child('binaries')
            .child(key)
            .getData();
        data[key]!['raw'] = rawData;
      } catch (e) {
        return;
      }
    }

    if (preferencesData != null) {
      // Send the binary files and removed them from the serialized data
      await Future.wait(AppPreferences.rawBinarySerializedKeys
          .map((e) => fetchAndPushBinaryData(preferencesData, e)));
    }

    return await AppPreferences.fromSerialized(preferencesData);
  }

  Future<void> savePreferences(Map<String, dynamic> data) async {
    final db = FirebaseFirestore.instance;

    // Move all the binary files out of the serialized data
    Future<void> popAndSendBinaryData(
        Map<String, dynamic> data, String key) async {
      final rawData = data[key]!['raw'] as List<int>?;
      data[key]!['raw'] = null;
      if (rawData == null) return;

      final storage = FirebaseStorage.instance.ref();
      await storage
          .child('users')
          .child(_user!.uid)
          .child('binaries')
          .child(key)
          .putData(Uint8List.fromList(rawData));
    }

    // Send the binary files and removed them from the serialized data
    await Future.wait(AppPreferences.rawBinarySerializedKeys
        .map((e) => popAndSendBinaryData(data, e)));

    // Send the serialized data
    await db
        .collection('users')
        .doc(_user!.uid)
        .collection('data')
        .doc('preferences')
        .set(data);
  }

  Future<Participants?> fetchParticipants() async {
    if (isNotConnected) return null;

    final db = FirebaseFirestore.instance;
    final participantsData = normalizeCloudData((await db
            .collection('users')
            .doc(_user!.uid)
            .collection('data')
            .doc('participants')
            .get())
        .data()) as Map<String, dynamic>?;

    return Participants(
      savedAt: participantsData?['savedAt'] == null
          ? null
          : DateTime.parse(participantsData!['savedAt']),
      all: (participantsData?['participants'] as List?)
              ?.map<Participant>((map) => Participant.deserialize(map))
              .toList() ??
          [],
      blacklist: '',
      mustFollowForFaming: false,
      whitelist: '',
    );
  }

  Future<void> saveParticipants(Map<String, dynamic> data) async {
    final db = FirebaseFirestore.instance;
    await db
        .collection('users')
        .doc(_user!.uid)
        .collection('data')
        .doc('participants')
        .set(data);
  }
}
