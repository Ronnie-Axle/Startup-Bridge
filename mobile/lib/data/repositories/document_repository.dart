import 'dart:io';
import 'package:dio/dio.dart';
import 'package:startup_bridge/core/constants/api_constants.dart';
import 'package:startup_bridge/core/network/api_client.dart';
import 'package:mime/mime.dart';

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

  DocumentRepository(ApiClient client) : _dio = client.dio;

  /// Two-step upload:
  /// 1. Request a presigned S3 URL from the backend
  /// 2. PUT the file bytes directly to S3
  /// 3. Confirm upload with the backend to trigger AI analysis
  Future<String> uploadDocument({
    required String startupId,
    required File file,
    required DocumentType docType,
    void Function(int sent, int total)? onProgress,
  }) async {
    final fileName = file.path.split('/').last;
    final mimeType = lookupMimeType(file.path) ?? 'application/octet-stream';
    final fileSize = await file.length();

    // Step 1: Request presigned URL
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

    // Step 2: PUT directly to S3 (bypasses backend for large files)
    final s3Dio = Dio();
    await s3Dio.put(
      presignedUrl,
      data: file.openRead(),
      options: Options(
        headers: {
          'Content-Type': mimeType,
          'Content-Length': fileSize,
        },
      ),
      onSendProgress: onProgress,
    );

    // Step 3: Confirm upload — triggers AI analysis in background
    await _dio.post('${ApiConstants.documents}/$documentId/confirm-upload');

    return documentId;
  }

  Future<Map<String, dynamic>> getDocument(String documentId) async {
    final response = await _dio.get('${ApiConstants.documents}/$documentId');
    return response.data as Map<String, dynamic>;
  }

  Future<String> getDownloadUrl(String documentId) async {
    final response = await _dio.get(
      '${ApiConstants.documents}/$documentId/download-url',
    );
    return response.data['url'] as String;
  }
}
