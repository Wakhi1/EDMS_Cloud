import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// What the bridge reports at GET /status.
typedef ScanBridgeStatus = ({bool naps2Installed, bool busy, String? bridgeVersion});

/// Scan options sent to POST /scan — values mirror NAPS2.Console's own
/// (--driver, --source, --dpi, --bitdepth, --pagesize, --ocrlang).
typedef ScanRequest = ({
  String driver,
  String? device,
  String source,
  int dpi,
  String bitDepth,
  String pageSize,
  bool ocr,
  String ocrLanguage,
});

/// Thrown for anything that goes wrong talking to the bridge, with a
/// message fit to show the user as-is.
class ScanBridgeException implements Exception {
  const ScanBridgeException(this.message, {this.unreachable = false});

  final String message;

  /// True when nothing answered at the bridge address — the bridge isn't
  /// installed or running on this PC (as opposed to a scan that failed).
  final bool unreachable;

  @override
  String toString() => message;
}

/// Talks to local-agent/scan-bridge.js on the user's own PC, which drives
/// NAPS2 to scan from an attached scanner or multifunction printer.
///
/// Deliberately its own bare [Dio], not ApiClient's: the bridge is a local
/// service on 127.0.0.1, not the EDMS API, so it must never receive the
/// user's session token (ApiClient's auth interceptors attach it to every
/// request).
class ScanBridgeClient {
  ScanBridgeClient(String baseUrl)
    : _dio = Dio(
        BaseOptions(
          baseUrl: baseUrl.replaceAll(RegExp(r'/+$'), ''),
          connectTimeout: const Duration(seconds: 4),
          // A multi-page feeder scan at high resolution can take minutes.
          receiveTimeout: const Duration(minutes: 11),
        ),
      );

  final Dio _dio;

  Future<ScanBridgeStatus> status() => _guard(() async {
    final response = await _dio.get<Map<String, dynamic>>('/status');
    final data = response.data ?? const {};
    return (naps2Installed: data['naps2Installed'] == true, busy: data['busy'] == true, bridgeVersion: data['bridgeVersion'] as String?);
  });

  Future<List<String>> devices(String driver) => _guard(() async {
    final response = await _dio.get<Map<String, dynamic>>('/devices', queryParameters: {'driver': driver});
    return [for (final d in (response.data?['devices'] as List? ?? const [])) '$d'];
  });

  /// Scans and returns the pages as one PDF (searchable when [ScanRequest.ocr]).
  Future<Uint8List> scan(ScanRequest request) => _guard(() async {
    final response = await _dio.post<List<int>>(
      '/scan',
      data: {
        'driver': request.driver,
        'device': ?request.device,
        'source': request.source,
        'dpi': request.dpi,
        'bitDepth': request.bitDepth,
        'pageSize': request.pageSize,
        'ocr': request.ocr,
        'ocrLang': request.ocrLanguage,
      },
      options: Options(responseType: ResponseType.bytes, contentType: 'application/json'),
    );
    return Uint8List.fromList(response.data ?? const []);
  });

  /// Bridge 1.1+ can return page images (for the preview / page-correction
  /// step) and turn corrected pages back into a PDF.
  static bool supportsPreview(String? bridgeVersion) {
    final parts = (bridgeVersion ?? '').split('.').map((p) => int.tryParse(p) ?? 0).toList();
    if (parts.length < 2) return false;
    return parts[0] > 1 || (parts[0] == 1 && parts[1] >= 1);
  }

  /// Scans and returns one JPEG per page, without OCR — reviewed and
  /// corrected in the app, then turned into a PDF by [buildPdf].
  Future<List<Uint8List>> scanImages(ScanRequest request) => _guard(() async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/scan',
      data: {
        'driver': request.driver,
        'device': ?request.device,
        'source': request.source,
        'dpi': request.dpi,
        'bitDepth': request.bitDepth,
        'pageSize': request.pageSize,
        'format': 'images',
      },
      options: Options(contentType: 'application/json'),
    );
    return [for (final p in (response.data?['pages'] as List? ?? const [])) base64Decode('$p')];
  });

  /// The reviewed pages (JPEG/PNG) as one PDF via NAPS2 — searchable when [ocr].
  Future<Uint8List> buildPdf(List<Uint8List> pages, {required bool ocr, required String ocrLanguage}) => _guard(() async {
    final response = await _dio.post<List<int>>(
      '/pdf',
      data: {'pages': [for (final p in pages) base64Encode(p)], 'ocr': ocr, 'ocrLang': ocrLanguage},
      options: Options(responseType: ResponseType.bytes, contentType: 'application/json', sendTimeout: const Duration(minutes: 5)),
    );
    return Uint8List.fromList(response.data ?? const []);
  });

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      final response = e.response;
      if (response == null) {
        if (e.type == DioExceptionType.receiveTimeout) {
          throw const ScanBridgeException('The scanner took too long to respond.');
        }
        throw const ScanBridgeException('The scanner bridge is not running on this PC.', unreachable: true);
      }
      throw ScanBridgeException(_messageFrom(response.data) ?? 'The scanner bridge returned an error (HTTP ${response.statusCode}).');
    }
  }

  /// The bridge's JSON `{message}` — which arrives as raw bytes for /scan.
  static String? _messageFrom(Object? data) {
    try {
      final map = data is Map ? data : (data is List<int> ? jsonDecode(utf8.decode(data)) : null);
      return map is Map ? map['message'] as String? : null;
    } catch (_) {
      return null;
    }
  }
}
