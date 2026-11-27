import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:startup_bridge/core/theme/app_tokens.dart';
import 'package:startup_bridge/core/widgets/status_badge.dart';
import 'package:startup_bridge/core/widgets/task_state_banner.dart';

class DocumentDetailScreen extends StatelessWidget {
  final String documentId;
  const DocumentDetailScreen({super.key, required this.documentId});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs    = theme.colorScheme;
    final wide  = MediaQuery.sizeOf(context).width >= AppTokens.mobileBreak;

    // Demo data — real app loads from DocumentRepository.getDocument()
    const docName    = 'Business Plan 2026.pdf';
    const docType    = 'Business Plan';
    const uploadDate = '2026-11-15 09:32';
    const fileSize   = '2.1 MB';
    const jobState   = TaskState.done;

    const findings = [
      _Finding('Company Name', 'Kampala FinTech Ltd', Icons.business, false),
      _Finding('TIN Number', 'Not found', Icons.receipt_long, true),
      _Finding('Sector', 'Financial Technology', Icons.category, false),
      _Finding('Registration #', 'UG-2024-003412', Icons.numbers, false),
    ];

    const flags = [
      'TIN number not present — URA registration required',
      'Financial services activities detected — FIA compliance needed',
      'Mobile money references — BOU licensing may apply',
    ];

    const desks = ['URSB', 'URA', 'FIA', 'BOU'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Document Analysis'),
        actions: [
          IconButton(
            tooltip: 'Download',
            icon: const Icon(Icons.download_outlined),
            onPressed: () {}, // TODO: open presigned download URL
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
                StatusBadge.compliant(),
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
                        title: Text(f.label,
                            style: const TextStyle(fontSize: 13)),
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
            title: 'AI Flags (${flags.length})',
            child: Column(
              children: flags
                  .map((f) => Padding(
                        padding: const EdgeInsets.only(bottom: AppTokens.sp8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.warning_amber_rounded,
                                size: 16, color: cs.error),
                            const SizedBox(width: AppTokens.sp8),
                            Expanded(
                                child: Text(f,
                                    style: const TextStyle(fontSize: 13))),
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
                        onPressed: () => context.go(
                            '/compliance/desk/$d?startupId=demo-startup'),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: AppTokens.sp32),
        ],
      ),
    );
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
