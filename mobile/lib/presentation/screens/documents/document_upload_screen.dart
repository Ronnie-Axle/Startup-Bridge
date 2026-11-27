import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:startup_bridge/data/repositories/document_repository.dart';

class DocumentUploadScreen extends StatefulWidget {
  final String startupId;
  const DocumentUploadScreen({super.key, required this.startupId});

  @override
  State<DocumentUploadScreen> createState() => _DocumentUploadScreenState();
}

class _DocumentUploadScreenState extends State<DocumentUploadScreen> {
  PlatformFile? _pickedFile;
  DocumentType _selectedDocType = DocumentType.businessPlan;
  bool _uploading = false;
  double _progress = 0;
  String? _error;
  String? _successId;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx'],
      withData: kIsWeb, // on web we need bytes; on native we use path
    );
    if (result != null) {
      setState(() {
        _pickedFile = result.files.single;
        _error = null;
        _successId = null;
      });
    }
  }

  Future<void> _upload() async {
    if (_pickedFile == null) return;
    setState(() {
      _uploading = true;
      _progress = 0;
      _error = null;
    });

    try {
      // Web-safe upload path: pass bytes directly; native path used on mobile.
      final repo = DocumentRepository.fromEnv();
      final docId = await repo.uploadPlatformFile(
        startupId: widget.startupId,
        file: _pickedFile!,
        docType: _selectedDocType,
        onProgress: (sent, total) {
          if (total > 0) setState(() => _progress = sent / total);
        },
      );
      setState(() {
        _uploading = false;
        _successId = docId;
        _progress = 1;
      });
    } catch (e) {
      setState(() {
        _uploading = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload Document')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Success banner
            if (_successId != null)
              Card(
                color: Colors.green.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    const Icon(Icons.check_circle, color: Colors.green),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Uploaded — AI analysis queued (ID: $_successId)',
                        style: const TextStyle(color: Colors.green),
                      ),
                    ),
                  ]),
                ),
              ),

            // Error banner
            if (_error != null)
              Card(
                color: Colors.red.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    const Icon(Icons.error_outline, color: Colors.red),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_error!, style: const TextStyle(color: Colors.red))),
                  ]),
                ),
              ),

            if (_successId != null || _error != null) const SizedBox(height: 16),

            // Document type selector
            DropdownButtonFormField<DocumentType>(
              value: _selectedDocType,
              decoration: const InputDecoration(
                labelText: 'Document Type',
                border: OutlineInputBorder(),
              ),
              items: DocumentType.values.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(type.value.replaceAll('_', ' ').toUpperCase()),
                );
              }).toList(),
              onChanged: _uploading ? null : (v) => setState(() => _selectedDocType = v!),
            ),
            const SizedBox(height: 24),

            // Drop zone / file picker
            GestureDetector(
              onTap: _uploading ? null : _pickFile,
              child: Container(
                height: 140,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: _pickedFile != null ? Colors.green : Colors.blue,
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  color: (_pickedFile != null ? Colors.green : Colors.blue)
                      .withValues(alpha: 0.06),
                ),
                child: Center(
                  child: _pickedFile == null
                      ? const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.upload_file, size: 40, color: Colors.blue),
                            SizedBox(height: 8),
                            Text('Tap to select PDF or DOCX'),
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.check_circle, color: Colors.green, size: 40),
                            const SizedBox(height: 8),
                            Text(
                              _pickedFile!.name,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                            Text(
                              '${(_pickedFile!.size / 1024).toStringAsFixed(1)} KB',
                              style: const TextStyle(color: Colors.grey, fontSize: 12),
                            ),
                          ],
                        ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Progress bar
            if (_uploading || _progress > 0) ...[
              LinearProgressIndicator(value: _progress == 0 ? null : _progress),
              const SizedBox(height: 8),
              Text(
                _uploading
                    ? 'Uploading… ${(_progress * 100).toStringAsFixed(0)}%'
                    : 'Upload complete',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 16),
            ],

            // Upload button
            FilledButton.icon(
              onPressed: _uploading || _pickedFile == null ? null : _upload,
              icon: const Icon(Icons.cloud_upload),
              label: const Text('Upload for Compliance Review'),
            ),
          ],
        ),
      ),
    );
  }
}
