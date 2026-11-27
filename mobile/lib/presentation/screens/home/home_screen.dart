import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: const Text('Startup Bridge'),
            actions: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () {},
              ),
              IconButton(
                icon: const CircleAvatar(
                  radius: 16,
                  child: Icon(Icons.person, size: 18),
                ),
                onPressed: () {},
              ),
              const SizedBox(width: 8),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.list(
              children: [
                // ── Hero banner ──────────────────────────────────
                Card(
                  color: cs.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.flag, color: cs.onPrimaryContainer),
                            const SizedBox(width: 8),
                            Text(
                              '🇺🇬  Welcome to Startup Bridge',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: cs.onPrimaryContainer,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Your one-stop platform for startup compliance, '
                          'regulatory routing, and investor matching in Uganda.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: cs.onPrimaryContainer.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // ── Quick actions ────────────────────────────────
                Text(
                  'Quick Actions',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _ActionCard(
                        icon: Icons.upload_file,
                        label: 'Upload\nDocument',
                        color: Colors.blue,
                        onTap: () => context.push('/upload/demo-startup'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ActionCard(
                        icon: Icons.verified_user,
                        label: 'Compliance\nDashboard',
                        color: Colors.green,
                        onTap: () =>
                            context.push('/compliance/demo-startup'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ActionCard(
                        icon: Icons.handshake,
                        label: 'Investor\nMatching',
                        color: Colors.deepOrange,
                        onTap: () {},
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // ── Regulatory desks ─────────────────────────────
                Text(
                  'Regulatory Desks',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                ..._desks.map(
                  (d) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: cs.secondaryContainer,
                        child: Icon(d.icon, color: cs.onSecondaryContainer),
                      ),
                      title: Text(d.code,
                          style:
                              const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(d.name),
                      trailing:
                          const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {},
                    ),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Private helpers ──────────────────────────────────────────────────────────

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
          child: Column(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(icon, color: color),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Desk {
  final String code;
  final String name;
  final IconData icon;
  const _Desk(this.code, this.name, this.icon);
}

const _desks = [
  _Desk('URSB', 'Uganda Registration Services Bureau', Icons.business),
  _Desk('URA', 'Uganda Revenue Authority', Icons.receipt_long),
  _Desk('NEMA', 'National Environment Management Authority', Icons.eco),
  _Desk('FIA', 'Financial Intelligence Authority', Icons.account_balance),
  _Desk('BOU', 'Bank of Uganda', Icons.attach_money),
  _Desk('UCC', 'Uganda Communications Commission', Icons.cell_tower),
  _Desk('PPDA', 'Public Procurement & Disposal', Icons.gavel),
  _Desk('UNBS', 'Uganda National Bureau of Standards', Icons.verified),
];
