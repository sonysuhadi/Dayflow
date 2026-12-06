import 'dart:async';
import 'dart:html' as html;

import 'package:http/http.dart' as http;

Future<String?> downloadPdf(String url, String fileName) async {
  final response = await http.get(Uri.parse(url));

  if (response.statusCode != 200) {
    throw Exception('Gagal mengunduh PDF: HTTP ${response.statusCode}');
  }

  if (response.bodyBytes.isEmpty) {
    throw Exception('File PDF kosong.');
  }

  final blob = html.Blob(
    [response.bodyBytes],
    'application/pdf',
  );

  final objectUrl = html.Url.createObjectUrlFromBlob(blob);

  final anchor = html.AnchorElement(href: objectUrl)
    ..download = fileName
    ..style.display = 'none';

  html.document.body?.append(anchor);
  anchor.click();
  anchor.remove();

  Timer(const Duration(seconds: 2), () {
    html.Url.revokeObjectUrl(objectUrl);
  });

  return fileName;
}
