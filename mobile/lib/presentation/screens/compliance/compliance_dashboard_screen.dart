import 'package:flutter/material.dart';

class ComplianceDashboardScreen extends StatelessWidget {
  final String startupId;
  const ComplianceDashboardScreen({super.key, required this.startupId});

  Color _statusColor(String status) => switch (status) {
        'compliant' => Colors.green,
        'in_review' => Colors.orange,
        'non_compliant' => Colors.red,
        'action_required' => Colors.deepOrange,
        _ => Colors.grey,
      };

  IconData _deskIcon(String desk) => switch (desk) {
        'URA' => Icons.receipt_long,
        'URSB' => Icons.business,
        'NEMA' => Icons.eco,
        'FIA' => Icons.account_balance,
        'BOU' => Icons.attach_money,
        'UCC' => Icons.cell_tower,
        'PPDA' => Icons.gavel,
        'UNBS' => Icons.verified,
        _ => Icons.info_outline,
      };

  @override
  Widget build(BuildContext context) {
    // Data would come from a BLoC/Cubit; shown as placeholder structure
    return Scaffold(
      appBar: AppBar(title: const Text('Compliance Status')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Overall status card
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Overall Status', style: TextStyle(fontSize: 13, color: Colors.grey)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _statusColor('in_review').withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'IN REVIEW',
                          style: TextStyle(
                            color: _statusColor('in_review'),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Assigned Regulatory Desks',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          // Desk tiles — populated from API response in production
          ...['URSB', 'URA', 'NEMA'].map(
            (desk) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.blue.shade50,
                  child: Icon(_deskIcon(desk), color: Colors.blue),
                ),
                title: Text(desk, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Pending initial review'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  // Navigate to desk-specific checklist
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () {
              // Trigger analysis
            },
            icon: const Icon(Icons.autorenew),
            label: const Text('Re-run AI Analysis'),
          ),
        ],
      ),
    );
  }
}
