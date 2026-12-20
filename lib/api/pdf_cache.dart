import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'api_client.dart';

/// Downloads PDFs to the app's temp folder so they open from disk.
///
/// The list screen starts downloads as soon as it shows (prefetch), and the viewer
/// awaits the same download, so a quick tap joins the one already running.
/// Blob URLs change on every re-upload, so a file kept under its URL never goes stale.
/// Older `/pdf/{id}` URLs on our server can change in place: those files are re-fetched
/// after an hour, matching the server's `max-age=3600`.
class PdfCache {
  static final _inFlight = <String, Future<File>>{};
  static final _client = http.Client();
  static const _serverFileTtl = Duration(hours: 1);

  /// The local copy of [url] (absolute), downloading it first if needed.
  static Future<File> get(ApiClient api, String url) {
    final running = _inFlight[url];
    if (running != null) return running;
    final f = _fetch(api, url);
    _inFlight[url] = f;
    f.then<void>((_) {}, onError: (_) {}).whenComplete(() => _inFlight.remove(url));
    return f;
  }

  /// Starts downloading [url] in the background; errors are left for the viewer to report.
  static void prefetch(ApiClient api, String url) => get(api, url).ignore();

  static Future<File> _fetch(ApiClient api, String url) async {
    final dir = Directory('${(await getTemporaryDirectory()).path}/pdfs');
    final file = File('${dir.path}/${base64Url.encode(utf8.encode(url))}.pdf');
    final auth = api.needsAuth(url);
    if (await file.exists() && (!auth || DateTime.now().difference(await file.lastModified()) < _serverFileTtl)) {
      return file;
    }
    await dir.create(recursive: true);
    final res = await _client
        .send(http.Request('GET', Uri.parse(url))..headers.addAll(auth ? api.authHeaders : const {}))
        .timeout(const Duration(seconds: 60));
    if (res.statusCode != 200) {
      res.stream.listen(null).cancel();
      throw HttpException('PDF download failed (${res.statusCode})', uri: Uri.parse(url));
    }
    // write to a side file and rename, so a cut-off download is never mistaken for a whole one
    final part = File('${file.path}.part');
    await res.stream.pipe(part.openWrite());
    return part.rename(file.path);
  }
}
