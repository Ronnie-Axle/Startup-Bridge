import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/core/widgets/status_badge.dart';
import 'package:startup_bridge/core/widgets/task_state_banner.dart';
import 'package:startup_bridge/data/repositories/document_repository.dart';

class DocumentDetailScreen extends StatefulWidget {
  final String documentId;
  final DocumentRepository? documentRepository;

  const DocumentDetailScreen({
    super.key,
    required this.documentId,
    this.documentRepository,
  });

  @override
  State<DocumentDetailScreen> createState() => _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends State<DocumentDetailScreen> {
  late final DocumentRepository _documentRepository;

  Map<String, dynamic>? _document;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _documentRepository =
        widget.documentRepository ?? DocumentRepository.fromEnv();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _documentRepository.getDocument(widget.documentId);
      if (!mounted) return;
      setState(() {
        _document = result;
        _loading = false;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      final response = error.response?.data;
      setState(() {
        _error = response is Map && response['detail'] is String
            ? response['detail'] as String
            : 'Unable to load document.';
        _loading = false;
      });
    }
  }

  Future<void> _download() async {
    try {
      final url = await _documentRepository.getDownloadUrl(widget.documentId);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(url)));
    } on DioException catch (error) {
      if (!mounted) return;
      final response = error.response?.data;
      final message = response is Map && response['detail'] is String
          ? response['detail'] as String
          : 'Unable to generate download link.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  String _prettifyType(String? raw) {
    if (raw == null || raw.isEmpty) return '—';
    return raw
        .split('_')
        .where((word) => word.isNotEmpty)
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  String _formatSize(dynamic rawBytes) {
    final bytes = rawBytes is num ? rawBytes.toInt() : 0;
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024).toStringAsFixed(0)} KB';
  }

  String _uploadDate(String? raw) {
    if (raw == null || raw.isEmpty) return '—';
    final sliced = raw.length >= 16 ? raw.substring(0, 16) : raw;
    return sliced.replaceFirst('T', ' ');
  }

  TaskState _taskState(String status) => switch (status) {
        'analyzed' => TaskState.done,
        'failed' => TaskState.failed,
        'analyzing' => TaskState.processing,
        _ => TaskState.queued,
      };

  StatusBadge _statusBadge(String status) => switch (status) {
        'analyzed' => StatusBadge.compliant(),
        'failed' => StatusBadge.actionRequired(),
        _ => StatusBadge.pending(),
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= AppTokens.mobileBreak;

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Document Analysis')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null || _document == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Document Analysis')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error ?? 'Unable to load document.'),
              const SizedBox(height: AppTokens.sp8),
              TextButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    final data = _document!;
    final startupId = data['startup_id']?.toString() ?? '';
    final docName = data['file_name']?.toString() ?? 'Document';
    final docType = _prettifyType(data['doc_type']?.toString());
    final fileSize = _formatSize(data['file_size_bytes']);
    final uploadDate = _uploadDate(data['created_at']?.toString());
    final status = data['status']?.toString() ?? 'uploaded';
    final jobState = _taskState(status);

    final rawFlags = data['ai_flags'];
    final flagsMap = rawFlags is Map
        ? Map<String, dynamic>.from(rawFlags)
        : <String, dynamic>{};

    String flagValue(String key) {
      final value = flagsMap[key]?.toString() ?? '';
      return value.toLowerCase() == 'null' ? '' : value;
    }

    final findings = [
      _finding('Company Name', Icons.business, flagValue('company_name')),
      _finding('TIN Number', Icons.receipt_long, flagValue('tin_number')),
      _finding('Sector', Icons.category, flagValue('sector')),
      _finding(
          'Registration #', Icons.numbers, flagValue('registration_number')),
    ];

    final aiFlags = <String>[];
    if (flagsMap['environmental_mentions'] == true) {
      aiFlags.add('Environmental impact discussed — NEMA review may apply');
    }
    if (flagsMap['financial_service_flag'] == true) {
      aiFlags.add('Financial services detected — FIA/BOU compliance may apply');
    }
    if (flagsMap['telecom_flag'] == true) {
      aiFlags.add('Telecoms / spectrum use detected — UCC licensing may apply');
    }
    if (flagsMap['procurement_flag'] == true) {
      aiFlags.add('Government procurement mentioned — PPDA registration may apply');
    }

    final desks = <String>[];
    if (flagsMap['environmental_mentions'] == true) desks.add('NEMA');
    if (flagsMap['financial_service_flag'] == true) {
      desks.add('FIA');
      desks.add('BOU');
    }
    if (flagsMap['telecom_flag'] == true) desks.add('UCC');
    if (flagsMap['procurement_flag'] == true) desks.add('PPDA');
    desks.add('URSB');
    desks.add('URA');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Document Analysis'),
        actions: [
          IconButton(
            tooltip: 'Download',
            icon: const Icon(Icons.download_outlined),
            onPressed: _download,
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: wide ? AppTokens.sp32 : AppTokens.sp16,
          vertical: AppTokens.sp16,
        ),
        children: [
          // ── File meta card ───────────────────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.sp16),
              child: Row(children: [
                Container(
                  width: 48,
                  height: 56,
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(AppTokens.r8),
                  ),
                  child: Icon(Icons.picture_as_pdf,
                      color: cs.onPrimaryContainer, size: 28),
                ),
                const SizedBox(width: AppTokens.sp16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(docName,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 15)),
                      const SizedBox(height: AppTokens.sp4),
                      Text('$docType · $fileSize · $uploadDate',
                          style: TextStyle(
                              fontSize: 12, color: cs.onSurfaceVariant)),
                    ],
                  ),
                ),
                _statusBadge(status),
              ]),
            ),
          ),
          const SizedBox(height: AppTokens.sp16),

          // ── Analysis job state ───────────────────────────────────────
          TaskStateBanner(state: jobState, detail: docName),
          const SizedBox(height: AppTokens.sp16),

          // ── Key findings ─────────────────────────────────────────────
          _Section(
            title: 'Key Findings',
            child: Column(
              children: findings
                  .map((f) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(f.icon,
                            size: 18,
                            color: f.isMissing ? cs.error : cs.primary),
                        title:
                            Text(f.label, style: const TextStyle(fontSize: 13)),
                        trailing: f.isMissing
                            ? StatusBadge.actionRequired()
                            : Text(f.value,
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: cs.onSurface)),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: AppTokens.sp16),

          // ── Flagged issues ───────────────────────────────────────────
          _Section(
            title: 'AI Flags (${aiFlags.length})',
            child: aiFlags.isEmpty
                ? Text('No issues flagged.',
                    style: TextStyle(
                        fontSize: 13, color: cs.onSurfaceVariant))
                : Column(
                    children: aiFlags
                        .map((f) => Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppTokens.sp8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(Icons.warning_amber_rounded,
                                      size: 16, color: cs.error),
                                  const SizedBox(width: AppTokens.sp8),
                                  Expanded(
                                      child: Text(f,
                                          style:
                                              const TextStyle(fontSize: 13))),
                                ],
                              ),
                            ))
                        .toList(),
                  ),
          ),
          const SizedBox(height: AppTokens.sp16),

          // ── Recommended desks ────────────────────────────────────────
          _Section(
            title: 'Regulatory Desks Identified',
            child: Wrap(
              spacing: AppTokens.sp8,
              runSpacing: AppTokens.sp8,
              children: desks
                  .map((d) => ActionChip(
                        label: Text(d),
                        avatar: const Icon(Icons.shield, size: 14),
                        onPressed: () => context
                            .go('/compliance/desk/$d?startupId=$startupId'),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: AppTokens.sp32),
        ],
      ),
    );
  }

  _Finding _finding(String label, IconData icon, String value) {
    final missing = value.isEmpty;
    return _Finding(label, missing ? 'Not found' : value, icon, missing);
  }
}

class _Finding {
  final String label;
  final String value;
  final IconData icon;
  final bool isMissing;
  const _Finding(this.label, this.value, this.icon, this.isMissing);
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.sp16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurfaceVariant)),
          const SizedBox(height: AppTokens.sp12),
          child,
        ]),
      ),
    );
  }
}
