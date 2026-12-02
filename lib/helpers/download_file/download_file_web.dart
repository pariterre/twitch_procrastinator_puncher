import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

void downloadFile(Uint8List bytes, {required String filename}) {
  final blob = web.Blob([bytes.toJS].toJS);
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..style.display = 'none'
    ..download = filename;
  web.document.body!.append(anchor);

  anchor.click();

  anchor.remove();
  web.URL.revokeObjectURL(url);
}
