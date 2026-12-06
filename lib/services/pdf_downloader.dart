import 'pdf_downloader_stub.dart'
    if (dart.library.html) 'pdf_downloader_web.dart' as platform;

Future<String?> downloadPdf(String url, String fileName) {
  return platform.downloadPdf(url, fileName);
}
