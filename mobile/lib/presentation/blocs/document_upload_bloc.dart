import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:startup_bridge/data/repositories/document_repository.dart'
    show DocumentRepository, DocumentType, PlatformFile;

// ── Events ───────────────────────────────────────────────────────────────────

abstract class DocumentUploadEvent extends Equatable {
  const DocumentUploadEvent();
  @override
  List<Object?> get props => [];
}

class UploadDocumentRequested extends DocumentUploadEvent {
  final String startupId;
  final PlatformFile file; // web-safe: works on all platforms
  final DocumentType docType;

  const UploadDocumentRequested({
    required this.startupId,
    required this.file,
    required this.docType,
  });

  @override
  List<Object?> get props => [startupId, file.name, docType];
}

// ── States ───────────────────────────────────────────────────────────────────

abstract class DocumentUploadState extends Equatable {
  const DocumentUploadState();
  @override
  List<Object?> get props => [];
}

class DocumentUploadInitial extends DocumentUploadState {}

class DocumentUploadInProgress extends DocumentUploadState {
  final double progress; // 0.0 – 1.0
  const DocumentUploadInProgress(this.progress);
  @override
  List<Object?> get props => [progress];
}

class DocumentUploadSuccess extends DocumentUploadState {
  final String documentId;
  const DocumentUploadSuccess(this.documentId);
  @override
  List<Object?> get props => [documentId];
}

class DocumentUploadFailure extends DocumentUploadState {
  final String error;
  const DocumentUploadFailure(this.error);
  @override
  List<Object?> get props => [error];
}

// ── Bloc ─────────────────────────────────────────────────────────────────────

class DocumentUploadBloc
    extends Bloc<DocumentUploadEvent, DocumentUploadState> {
  final DocumentRepository _repository;

  DocumentUploadBloc(this._repository) : super(DocumentUploadInitial()) {
    on<UploadDocumentRequested>(_onUploadRequested);
  }

  Future<void> _onUploadRequested(
    UploadDocumentRequested event,
    Emitter<DocumentUploadState> emit,
  ) async {
    emit(const DocumentUploadInProgress(0.0));
    try {
      final documentId = await _repository.uploadPlatformFile(
        startupId: event.startupId,
        file: event.file,
        docType: event.docType,
        onProgress: (sent, total) {
          if (total > 0) emit(DocumentUploadInProgress(sent / total));
        },
      );
      emit(DocumentUploadSuccess(documentId));
    } catch (e) {
      emit(DocumentUploadFailure(e.toString()));
    }
  }
}
