import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:startup_bridge/core/constants/api_constants.dart';
import 'package:startup_bridge/core/network/api_client.dart';
import 'package:mime/mime.dart';

export 'package:file_picker/file_picker.dart' show PlatformFile;

enum DocumentType {
  businessPlan,
  financialStatement,
  registrationCert,
  taxClearance,
  pitchDeck,
  environmentalImpact,
  prospectus,
  memorandum,
  other,
}

extension DocTypeExt on DocumentType {
  String get value => switch (this) {
        DocumentType.businessPlan => 'business_plan',
        DocumentType.financialStatement => 'financial_statement',
        DocumentType.registrationCert => 'registration_cert',
        DocumentType.taxClearance => 'tax_clearance',
        DocumentType.pitchDeck => 'pitch_deck',
        DocumentType.environmentalImpact => 'environmental_impact',
        DocumentType.prospectus => 'prospectus',
        DocumentType.memorandum => 'memorandum',
        DocumentType.other => 'other',
      };
}

class DocumentRepository {
  final Dio _dio;

  /// Normal constructor — pass in a fully configured [ApiClient].
  DocumentRepository(ApiClient client) : _dio = client.dio;

  /// Convenience factory that builds its own [ApiClient] from the compile-time
  /// [API_BASE_URL] dart-define (defaults to localhost:8000 for local dev).
  /// Use this when you don't have a DI container wiring things up.
  factory DocumentRepository.fromEnv() =>
      DocumentRepository(ApiClient());

  // ── Upload (web + native) ──────────────────────────────────────────────────

  /// Upload a [PlatformFile] from file_picker — works on web (uses bytes) and
  /// on native platforms (uses path when bytes are not pre-loaded).
  Future<String> uploadPlatformFile({
    required String startupId,
    required PlatformFile file,
    required DocumentType docType,
    void Function(int sent, int total)? onProgress,
  }) async {
    final fileName = file.name;
    final mimeType =
        lookupMimeType(fileName) ?? 'application/octet-stream';

    // On web bytes are always available; on native prefer path but fall back
    // to bytes if already loaded.
    final int fileSize = file.size;

    // Step 1: request presigned S3 URL from backend
    final requestResponse = await _dio.post(
      ApiConstants.requestUploadUrl,
      data: FormData.fromMap({
        'startup_id': startupId,
        'doc_type': docType.value,
        'file_name': fileName,
        'mime_type': mimeType,
        'file_size_bytes': fileSize,
      }),
    );

    final documentId = requestResponse.data['document_id'] as String;
    final presignedUrl = requestResponse.data['presigned_url'] as String;

    // Step 2: PUT directly to S3
    final s3Dio = Dio();
    if (kIsWeb) {
      // Web: use the in-memory bytes loaded by file_picker
      final bytes = file.bytes!;
      await s3Dio.put(
        presignedUrl,
        data: bytes,
        options: Options(
          headers: {'Content-Type': mimeType, 'Content-Length': fileSize},
        ),
        onSendProgress: onProgress,
      );
    } else {
      // Native: stream from disk path
      // ignore: avoid_slow_async_io — using openRead() not readAsBytes()
      final fileStream = file.readStream!;
      await s3Dio.put(
        presignedUrl,
        data: fileStream,
        options: Options(
          headers: {'Content-Type': mimeType, 'Content-Length': fileSize},
        ),
        onSendProgress: onProgress,
      );
    }

    // Step 3: confirm upload — backend enqueues AI analysis
    await _dio.post('${ApiConstants.documents}/$documentId/confirm-upload');

    return documentId;
  }

  // ── Read helpers ───────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getDocument(String documentId) async {
    final response =
        await _dio.get('${ApiConstants.documents}/$documentId');
    return response.data as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> listDocuments(String startupId) async {
    final response = await _dio.get(
      '${ApiConstants.documents}/',
      queryParameters: {'startup_id': startupId},
    );
    return (response.data as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<String> getDownloadUrl(String documentId) async {
    final response = await _dio.get(
      '${ApiConstants.documents}/$documentId/download-url',
    );
    return response.data['url'] as String;
  }
}
