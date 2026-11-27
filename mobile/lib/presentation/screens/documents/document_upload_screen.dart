import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:file_picker/file_picker.dart';
import 'package:startup_bridge/data/repositories/document_repository.dart';
import 'package:startup_bridge/presentation/blocs/document_upload_bloc.dart';

class DocumentUploadScreen extends StatefulWidget {
  final String startupId;
  const DocumentUploadScreen({super.key, required this.startupId});

  @override
  State<DocumentUploadScreen> createState() => _DocumentUploadScreenState();
}

class _DocumentUploadScreenState extends State<DocumentUploadScreen> {
  File? _selectedFile;
  DocumentType _selectedDocType = DocumentType.businessPlan;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx'],
    );
    if (result != null && result.files.single.path != null) {
      setState(() => _selectedFile = File(result.files.single.path!));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload Document')),
      body: BlocConsumer<DocumentUploadBloc, DocumentUploadState>(
        listener: (context, state) {
          if (state is DocumentUploadSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Document uploaded. AI analysis started.'),
                backgroundColor: Colors.green,
              ),
            );
            Navigator.pop(context);
          } else if (state is DocumentUploadFailure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Upload failed: ${state.error}'),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                  onChanged: (v) => setState(() => _selectedDocType = v!),
                ),
                const SizedBox(height: 24),

                // File picker
                GestureDetector(
                  onTap: _pickFile,
                  child: Container(
                    height: 140,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.blue, style: BorderStyle.none),
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.blue.shade50,
                    ),
                    child: Center(
                      child: _selectedFile == null
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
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
                                  _selectedFile!.path.split('/').last,
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Progress indicator
                if (state is DocumentUploadInProgress) ...[
                  LinearProgressIndicator(value: state.progress),
                  const SizedBox(height: 8),
                  Text(
                    '${(state.progress * 100).toStringAsFixed(0)}%',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                ],

                // Upload button
                FilledButton.icon(
                  onPressed: state is DocumentUploadInProgress || _selectedFile == null
                      ? null
                      : () {
                          context.read<DocumentUploadBloc>().add(
                                UploadDocumentRequested(
                                  startupId: widget.startupId,
                                  file: _selectedFile!,
                                  docType: _selectedDocType,
                                ),
                              );
                        },
                  icon: const Icon(Icons.cloud_upload),
                  label: const Text('Upload for Compliance Review'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
