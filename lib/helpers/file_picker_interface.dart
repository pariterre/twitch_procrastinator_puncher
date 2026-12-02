import 'dart:convert';

import 'package:file_picker/file_picker.dart' as fp;
import 'package:file_sender/file_sender.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:twitch_procastinator_puncher/helpers/download_file/download_file.dart';
import 'package:web_socket_client/web_socket_client.dart' as ws;

class FilePickerInterface {
  // Prepare the singleton
  FilePickerInterface._();
  static final FilePickerInterface _instance = FilePickerInterface._();
  static FilePickerInterface get instance => _instance;

  final int _port = 3004;
  bool _hasTestedConnexionToFileSender = false;
  bool _hasConnexionToFileSender = false;

  Future<Uint8List?> pickFile(BuildContext context) async {
    // Test if the port 3004 is listened to. If so, use the file_sender plugin,
    // otherwise use the file_picker plugin
    if (!_hasTestedConnexionToFileSender) await _testConnexion();
    if (!context.mounted) return null;

    if (_hasConnexionToFileSender) {
      return await showFileSenderPickDialog(context, port: _port);
    } else {
      final file = await fp.FilePicker.pickFile();
      if (file == null || (await file.length() == 0)) return null;

      return file.readAsBytes();
    }
  }

  Future<void> _testConnexion() async {
    final socket = ws.WebSocket(Uri.parse('ws://localhost:$_port'));

    // Test the connexion to file sender for 1 second. If none is established,
    // use the file_picker plugin
    socket.messages.listen((event) => _hasConnexionToFileSender = true);
    await Future.delayed(const Duration(seconds: 1), () => socket.close());

    _hasTestedConnexionToFileSender = true;
  }

  Future<void> saveFile(BuildContext context,
      {required String data, required String filename}) async {
    // Test if the port 3004 is listened to. If so, use the file_sender plugin,
    // otherwise use the file_picker plugin
    if (!_hasTestedConnexionToFileSender) await _testConnexion();
    if (!context.mounted) return;

    if (_hasConnexionToFileSender) {
      await showFileSenderSaveDialog(context, data: data, port: _port);
    } else {
      if (!kIsWeb) {
        throw 'saveFile is currently only implemented for web-based interface';
      }

      downloadFile(utf8.encode(data), filename: filename);
    }
  }
}
