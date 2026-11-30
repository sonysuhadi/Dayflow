import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

const MethodChannel _downloadChannel =
    MethodChannel('dayflow/downloads');

Future<String?> downloadPdf(String url, String fileName) async {
  final response = await http.get(Uri.parse(url));

  if (response.statusCode != 200) {
    throw Exception('Gagal mengunduh PDF: HTTP ${response.statusCode}');
  }

  if (response.bodyBytes.isEmpty) {
    throw Exception('File PDF kosong.');
  }

  return _downloadChannel.invokeMethod<String>(
    'savePdf',
    {
      'fileName': fileName,
      'bytes': Uint8List.fromList(response.bodyBytes),
    },
  );
}