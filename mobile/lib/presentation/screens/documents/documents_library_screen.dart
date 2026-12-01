import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/core/widgets/status_badge.dart';
import 'package:startup_bridge/data/repositories/document_repository.dart';
import 'package:startup_bridge/data/repositories/startup_repository.dart';

class DocumentsLibraryScreen extends StatefulWidget {
  final String startupId;
  final DocumentRepository? documentRepository;

  const DocumentsLibraryScreen({
    super.key,
    required this.startupId,
    this.documentRepository,
  });

  @override
  State<DocumentsLibraryScreen> createState() => _DocumentsLibraryScreenState();
}

class _DocumentsLibraryScreenState extends State<DocumentsLibraryScreen> {
  String _search = '';
  DocumentType? _filterType;
  late final DocumentRepository _documentRepository;
  List<_DocItem> _docs = [];
  bool _loading = true;
  String? _error;
  String? _startupId;

  String get _id => _startupId ?? widget.startupId;

  @override
  void initState() {
    super.initState();
    _documentRepository =
        widget.documentRepository ?? DocumentRepository.fromEnv();
    _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      _startupId ??= await StartupRepository.resolveCurrentId(widget.startupId);
      final response = await _documentRepository.listDocuments(_id);
      if (!mounted) return;
      setState(() {
        _docs = response.map(_DocItem.fromJson).toList();
        _loading = false;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      final response = error.response?.data;
      setState(() {
        _error = response is Map && response['detail'] is String
            ? response['detail'] as String
            : 'Unable to load documents.';
        _loading = false;
      });
    }
  }

  List<_DocItem> get _filtered => _docs.where((d) {
        final matchSearch = _search.isEmpty ||
            d.name.toLowerCase().contains(_search.toLowerCase());
        final matchType = _filterType == null || d.type == _filterType;
        return matchSearch && matchType;
      }).toList();

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= AppTokens.mobileBreak;

    return Scaffold(
      backgroundColor: AppTokens.canvas,
      appBar: AppBar(
        title: const Text('Documents'),
        actions: [
          IconButton(
            tooltip: 'Refresh documents',
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _loadDocuments,
          ),
          IconButton(
            tooltip: 'Upload document',
            icon: const Icon(Icons.upload_file),
            onPressed: () => context.go('/docs/upload/$_id'),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Search + filter bar ──────────────────────────────────────
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: wide ? AppTokens.sp32 : AppTokens.sp16,
              vertical: AppTokens.sp12,
            ),
            child: Row(children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search documents…',
                    prefixIcon: Icon(Icons.search, size: 20),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
              ),
              const SizedBox(width: AppTokens.sp8),
              PopupMenuButton<DocumentType?>(
                tooltip: 'Filter by type',
                icon: Badge(
                  isLabelVisible: _filterType != null,
                  child: const Icon(Icons.filter_list),
                ),
                initialValue: _filterType,
                onSelected: (v) => setState(() => _filterType = v),
                itemBuilder: (_) => [
                  const PopupMenuItem(value: null, child: Text('All types')),
                  ...DocumentType.values.map((t) => PopupMenuItem(
                        value: t,
                        child: Text(t.value.replaceAll('_', ' ').toUpperCase(),
                            style: const TextStyle(fontSize: 13)),
                      )),
                ],
              ),
            ]),
          ),

          // ── Stats strip ──────────────────────────────────────────────
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: wide ? AppTokens.sp32 : AppTokens.sp16,
            ),
            child: Wrap(
                spacing: AppTokens.sp8,
                runSpacing: AppTokens.sp8,
                children: [
                  _StatChip(label: '${_docs.length} total', icon: Icons.folder),
                  _StatChip(
                    label:
                        '${_docs.where((d) => d.status == 'verified').length} verified',
                    icon: Icons.verified,
                    color: AppTokens.statusCompliant,
                  ),
                  _StatChip(
                    label:
                        '${_docs.where((d) => d.status == 'analyzing').length} processing',
                    icon: Icons.autorenew,
                    color: AppTokens.jobProcessing,
                  ),
                ]),
          ),
          const SizedBox(height: AppTokens.sp12),

          // ── List ─────────────────────────────────────────────────────
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!),
                            const SizedBox(height: AppTokens.sp8),
                            TextButton(
                              onPressed: _loadDocuments,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _filtered.isEmpty
                        ? const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.folder_open,
                                    size: 48, color: AppTokens.textDisabled),
                                SizedBox(height: AppTokens.sp8),
                                Text('No documents match your filter.'),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: EdgeInsets.symmetric(
                              horizontal:
                                  wide ? AppTokens.sp32 : AppTokens.sp16,
                              vertical: AppTokens.sp4,
                            ),
                            itemCount: _filtered.length,
                            itemBuilder: (_, i) => _DocTile(
                              doc: _filtered[i],
                              onTap: () =>
                                  context.go('/docs/detail/${_filtered[i].id}'),
                            ),
                          ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/docs/upload/$_id'),
        icon: const Icon(Icons.upload_file),
        label: const Text('Upload'),
      ),
    );
  }
}

// ── Data + sub-widgets ────────────────────────────────────────────────────────

class _DocItem {
  final String id;
  final String name;
  final DocumentType type;
  final String status;
  final String date;
  final String size;
  const _DocItem(
      this.id, this.name, this.type, this.status, this.date, this.size);

  factory _DocItem.fromJson(Map<String, dynamic> json) {
    final type = DocumentType.values.firstWhere(
      (candidate) => candidate.value == json['doc_type'],
      orElse: () => DocumentType.other,
    );
    final createdAt =
        DateTime.tryParse(json['created_at'] as String? ?? '')?.toLocal();
    final bytes = json['file_size_bytes'] as int? ?? 0;
    final size = bytes >= 1024 * 1024
        ? '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB'
        : '${(bytes / 1024).toStringAsFixed(0)} KB';
    return _DocItem(
      json['id'] as String,
      json['file_name'] as String,
      type,
      json['is_verified'] == true
          ? 'verified'
          : json['status'] as String? ?? 'uploaded',
      createdAt == null
          ? ''
          : '${createdAt.year}-${createdAt.month.toString().padLeft(2, '0')}-${createdAt.day.toString().padLeft(2, '0')}',
      size,
    );
  }
}

class _DocTile extends StatelessWidget {
  final _DocItem doc;
  final VoidCallback onTap;
  const _DocTile({required this.doc, required this.onTap});

  IconData _typeIcon(DocumentType t) => switch (t) {
        DocumentType.businessPlan => Icons.description,
        DocumentType.financialStatement => Icons.bar_chart,
        DocumentType.registrationCert => Icons.business,
        DocumentType.taxClearance => Icons.receipt_long,
        DocumentType.pitchDeck => Icons.slideshow,
        DocumentType.environmentalImpact => Icons.eco,
        _ => Icons.insert_drive_file,
      };

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: AppTokens.sp8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: cs.secondaryContainer,
          child: Icon(_typeIcon(doc.type),
              color: cs.onSecondaryContainer, size: 20),
        ),
        title: Text(doc.name,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
            maxLines: 1,
            overflow: TextOverflow.ellipsis),
        subtitle: Text(
          '${doc.type.value.replaceAll("_", " ")} · ${doc.date} · ${doc.size}',
          style: const TextStyle(fontSize: 11),
        ),
        trailing: _docStatusBadge(doc.status),
        onTap: onTap,
      ),
    );
  }

  Widget _docStatusBadge(String status) => switch (status) {
        'verified' => StatusBadge.compliant(),
        'analyzed' => const StatusBadge(
            label: 'Analysed',
            color: AppTokens.jobDone,
            bgColor: AppTokens.statusGreenBg,
            icon: Icons.smart_toy),
        'analyzing' => const StatusBadge(
            label: 'Processing',
            color: AppTokens.jobProcessing,
            bgColor: AppTokens.statusBlueBg,
            icon: Icons.autorenew),
        _ => StatusBadge.pending(),
      };
}

class _StatChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  const _StatChip({
    required this.label,
    required this.icon,
    this.color = AppTokens.jobQueued,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.sp8, vertical: AppTokens.sp4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: AppTokens.chip,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: AppTokens.sp4),
        Text(label,
            style: TextStyle(
                fontSize: 11, color: color, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}
