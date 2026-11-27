import 'package:flutter/foundation.dart';

// ── Enumerations ──────────────────────────────────────────────────────────────

enum StartupStageReg { idea, mvp, earlyRevenue, growth, scale }

extension StartupStageRegX on StartupStageReg {
  String get label => switch (this) {
        StartupStageReg.idea         => 'Idea / Pre-MVP',
        StartupStageReg.mvp          => 'MVP',
        StartupStageReg.earlyRevenue => 'Early Revenue',
        StartupStageReg.growth       => 'Growth',
        StartupStageReg.scale        => 'Scale',
      };
}

enum LegalStatus {
  unregistered,
  reservedName,
  registeredUrsb,
  tinReady,
  fullyCompliant,
}

extension LegalStatusX on LegalStatus {
  String get label => switch (this) {
        LegalStatus.unregistered    => 'Unregistered',
        LegalStatus.reservedName    => 'Name Reserved (URSB)',
        LegalStatus.registeredUrsb  => 'Registered Company (URSB)',
        LegalStatus.tinReady        => 'TIN / URA Ready',
        LegalStatus.fullyCompliant  => 'Fully Compliant',
      };
}

enum KpiUnit { ugx, usd, users, customers, percent, days, other }

extension KpiUnitX on KpiUnit {
  String get label => switch (this) {
        KpiUnit.ugx       => 'UGX',
        KpiUnit.usd       => 'USD',
        KpiUnit.users     => 'Users',
        KpiUnit.customers => 'Customers',
        KpiUnit.percent   => '%',
        KpiUnit.days      => 'Days',
        KpiUnit.other     => 'Other',
      };
}

enum GoalHorizon { shortTerm, annual }

extension GoalHorizonX on GoalHorizon {
  String get label => switch (this) {
        GoalHorizon.shortTerm => '3–6 Month Milestone',
        GoalHorizon.annual    => '12-Month Objective',
      };
}

enum StakeholderGroup { investor, regulator, customer, team }

extension StakeholderGroupX on StakeholderGroup {
  String get label => switch (this) {
        StakeholderGroup.investor  => 'Investor / Fund',
        StakeholderGroup.regulator => 'Regulator',
        StakeholderGroup.customer  => 'Customer / Partner',
        StakeholderGroup.team      => 'Team / Advisor',
      };

  String get icon => switch (this) {
        StakeholderGroup.investor  => '💰',
        StakeholderGroup.regulator => '🏛',
        StakeholderGroup.customer  => '🤝',
        StakeholderGroup.team      => '👤',
      };
}

// ── Sub-models ────────────────────────────────────────────────────────────────

@immutable
class KpiTarget {
  final String id;
  final String name;         // e.g. "Monthly Revenue"
  final double value;
  final KpiUnit unit;
  final DateTime? targetDate;

  const KpiTarget({
    required this.id,
    required this.name,
    required this.value,
    required this.unit,
    this.targetDate,
  });

  KpiTarget copyWith({
    String? name,
    double? value,
    KpiUnit? unit,
    DateTime? targetDate,
  }) =>
      KpiTarget(
        id: id,
        name: name ?? this.name,
        value: value ?? this.value,
        unit: unit ?? this.unit,
        targetDate: targetDate ?? this.targetDate,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'value': value,
        'unit': unit.name,
        'target_date': targetDate?.toIso8601String(),
      };
}

@immutable
class StrategicGoal {
  final String id;
  final String title;
  final String? description;
  final GoalHorizon horizon;
  final bool achieved;

  const StrategicGoal({
    required this.id,
    required this.title,
    this.description,
    required this.horizon,
    this.achieved = false,
  });

  StrategicGoal copyWith({
    String? title,
    String? description,
    GoalHorizon? horizon,
    bool? achieved,
  }) =>
      StrategicGoal(
        id: id,
        title: title ?? this.title,
        description: description ?? this.description,
        horizon: horizon ?? this.horizon,
        achieved: achieved ?? this.achieved,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'horizon': horizon.name,
        'achieved': achieved,
      };
}

@immutable
class Stakeholder {
  final String id;
  final String name;
  final StakeholderGroup group;
  final String? role;            // e.g. "Lead Investor", "URSB Desk Officer"
  final String? engagementGoal;  // e.g. "Seed funding", "Licensing clearance"
  final String? contact;         // email / phone
  final String? notes;
  final int priority;            // 1 = high, 2 = medium, 3 = low

  const Stakeholder({
    required this.id,
    required this.name,
    required this.group,
    this.role,
    this.engagementGoal,
    this.contact,
    this.notes,
    this.priority = 2,
  });

  Stakeholder copyWith({
    String? name,
    StakeholderGroup? group,
    String? role,
    String? engagementGoal,
    String? contact,
    String? notes,
    int? priority,
  }) =>
      Stakeholder(
        id: id,
        name: name ?? this.name,
        group: group ?? this.group,
        role: role ?? this.role,
        engagementGoal: engagementGoal ?? this.engagementGoal,
        contact: contact ?? this.contact,
        notes: notes ?? this.notes,
        priority: priority ?? this.priority,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'group': group.name,
        'role': role,
        'engagement_goal': engagementGoal,
        'contact': contact,
        'notes': notes,
        'priority': priority,
      };
}

// ── Root model ────────────────────────────────────────────────────────────────

@immutable
class StartupCharter {
  // Step 1
  final String name;
  final String tagline;
  final String sector;
  final StartupStageReg stage;
  final LegalStatus legalStatus;
  final String? registrationNumber;
  final String? tinNumber;
  final String? founderEmail;

  // Step 2
  final List<KpiTarget> kpiTargets;
  final List<StrategicGoal> goals;

  // Step 3
  final List<Stakeholder> stakeholders;

  const StartupCharter({
    required this.name,
    this.tagline = '',
    required this.sector,
    required this.stage,
    required this.legalStatus,
    this.registrationNumber,
    this.tinNumber,
    this.founderEmail,
    this.kpiTargets = const [],
    this.goals      = const [],
    this.stakeholders = const [],
  });

  StartupCharter copyWith({
    String? name,
    String? tagline,
    String? sector,
    StartupStageReg? stage,
    LegalStatus? legalStatus,
    String? registrationNumber,
    String? tinNumber,
    String? founderEmail,
    List<KpiTarget>? kpiTargets,
    List<StrategicGoal>? goals,
    List<Stakeholder>? stakeholders,
  }) =>
      StartupCharter(
        name:               name               ?? this.name,
        tagline:            tagline            ?? this.tagline,
        sector:             sector             ?? this.sector,
        stage:              stage              ?? this.stage,
        legalStatus:        legalStatus        ?? this.legalStatus,
        registrationNumber: registrationNumber ?? this.registrationNumber,
        tinNumber:          tinNumber          ?? this.tinNumber,
        founderEmail:       founderEmail       ?? this.founderEmail,
        kpiTargets:         kpiTargets         ?? this.kpiTargets,
        goals:              goals              ?? this.goals,
        stakeholders:       stakeholders       ?? this.stakeholders,
      );

  static StartupCharter empty() => const StartupCharter(
        name: '',
        sector: '',
        stage: StartupStageReg.idea,
        legalStatus: LegalStatus.unregistered,
      );
}
