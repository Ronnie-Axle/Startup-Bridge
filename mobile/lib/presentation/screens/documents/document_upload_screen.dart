import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:file_picker/file_picker.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/core/widgets/task_state_banner.dart';
import 'package:startup_bridge/data/repositories/document_repository.dart';
import 'package:startup_bridge/presentation/blocs/document_upload_bloc.dart';

/// Entry point: wraps the inner screen in a [BlocProvider] that owns the
/// [DocumentUploadBloc]. The bloc in turn owns a [DocumentRepository] wired
/// to an [ApiClient] built from the compile-time API_BASE_URL dart-define.
class DocumentUploadScreen extends StatelessWidget {
  final String startupId;
  const DocumentUploadScreen({super.key, required this.startupId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DocumentUploadBloc(DocumentRepository.fromEnv()),
      child: _DocumentUploadView(startupId: startupId),
    );
  }
}

// ── Inner stateful view ───────────────────────────────────────────────────────

class _DocumentUploadView extends StatefulWidget {
  final String startupId;
  const _DocumentUploadView({required this.startupId});

  @override
  State<_DocumentUploadView> createState() => _DocumentUploadViewState();
}

class _DocumentUploadViewState extends State<_DocumentUploadView> {
  PlatformFile? _pickedFile;
  DocumentType _selectedDocType = DocumentType.businessPlan;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx'],
      withData: true, // ensures bytes are loaded on web; fine on native too
      withReadStream: true, // enables streaming on native
    );
    if (result != null) {
      setState(() => _pickedFile = result.files.single);
    }
  }

  void _upload() {
    if (_pickedFile == null) return;
    context.read<DocumentUploadBloc>().add(
          UploadDocumentRequested(
            startupId: widget.startupId,
            file: _pickedFile!,
            docType: _selectedDocType,
          ),
        );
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
                content: Text('Uploaded — AI analysis queued'),
                backgroundColor: Colors.green,
              ),
            );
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
          final busy = state is DocumentUploadInProgress;
          final done = state is DocumentUploadSuccess;
          final progress =
              state is DocumentUploadInProgress ? state.progress : null;

          return Padding(
            padding: const EdgeInsets.all(AppTokens.sp24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Task state banner (replaces raw snackbar for queue/AI states) ──
                if (done) ...[
                  const TaskStateBanner(
                    state: TaskState.done,
                    detail: 'Queued for AI compliance analysis',
                  ),
                  const SizedBox(height: AppTokens.sp16),
                ],
                if (state is DocumentUploadFailure) ...[
                  TaskStateBanner(
                    state: TaskState.failed,
                    detail: (state).error.replaceAll('Exception: ', ''),
                    onRetry: _upload,
                  ),
                  const SizedBox(height: AppTokens.sp16),
                ],

                // ── Document type dropdown ───────────────────────
                DropdownButtonFormField<DocumentType>(
                  initialValue: _selectedDocType,
                  decoration: const InputDecoration(
                    labelText: 'Document Type',
                    border: OutlineInputBorder(),
                  ),
                  items: DocumentType.values
                      .map((t) => DropdownMenuItem(
                            value: t,
                            child: Text(
                              t.value.replaceAll('_', ' ').toUpperCase(),
                              style: const TextStyle(fontSize: 13),
                            ),
                          ))
                      .toList(),
                  onChanged: busy
                      ? null
                      : (v) => setState(() => _selectedDocType = v!),
                ),
                const SizedBox(height: 24),

                // ── Drop zone ────────────────────────────────────
                GestureDetector(
                  onTap: busy ? null : _pickFile,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 140,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: _pickedFile != null
                            ? Colors.green
                            : Colors.blue.shade300,
                        width: 1.5,
                      ),
                      borderRadius: AppTokens.card,
                      color: (_pickedFile != null ? Colors.green : Colors.blue)
                          .withValues(alpha: 0.06),
                    ),
                    child: Center(
                      child: _pickedFile == null
                          ? const Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.upload_file,
                                    size: 40, color: Colors.blue),
                                SizedBox(height: 8),
                                Text('Tap to select PDF or DOCX'),
                              ],
                            )
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.insert_drive_file,
                                    color: Colors.green, size: 36),
                                const SizedBox(height: 6),
                                Text(
                                  _pickedFile!.name,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w500),
                                ),
                                Text(
                                  '${(_pickedFile!.size / 1024).toStringAsFixed(1)} KB',
                                  style: const TextStyle(
                                      color: Colors.grey, fontSize: 12),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // ── Progress ─────────────────────────────────────
                if (busy) ...[
                  TaskStateBanner(
                    state: TaskState.processing,
                    detail: progress != null && progress > 0
                        ? 'Uploading… ${(progress * 100).toStringAsFixed(0)}%'
                        : 'Preparing upload…',
                  ),
                  const SizedBox(height: AppTokens.sp8),
                  LinearProgressIndicator(
                    value: progress == 0.0 ? null : progress,
                    borderRadius: BorderRadius.circular(AppTokens.r4),
                  ),
                  const SizedBox(height: AppTokens.sp16),
                ],

                // ── Upload button ─────────────────────────────────
                FilledButton.icon(
                  onPressed: busy || _pickedFile == null ? null : _upload,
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
