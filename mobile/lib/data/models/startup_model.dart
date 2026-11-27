import 'package:equatable/equatable.dart';

enum StartupStage { idea, mvp, early, growth, scale }

enum ComplianceStatus { pending, inReview, compliant, nonCompliant, actionRequired }

class StartupModel extends Equatable {
  final String id;
  final String name;
  final String sector;
  final StartupStage stage;
  final String? description;
  final String? website;
  final String district;
  final String country;
  final String founderId;
  final ComplianceStatus complianceStatus;
  final List<String> assignedDesks;
  final DateTime createdAt;
  final DateTime updatedAt;

  const StartupModel({
    required this.id,
    required this.name,
    required this.sector,
    required this.stage,
    this.description,
    this.website,
    required this.district,
    required this.country,
    required this.founderId,
    required this.complianceStatus,
    required this.assignedDesks,
    required this.createdAt,
    required this.updatedAt,
  });

  factory StartupModel.fromJson(Map<String, dynamic> json) => StartupModel(
        id: json['id'] as String,
        name: json['name'] as String,
        sector: json['sector'] as String,
        stage: StartupStage.values.firstWhere(
          (s) => s.name == json['stage'],
          orElse: () => StartupStage.idea,
        ),
        description: json['description'] as String?,
        website: json['website'] as String?,
        district: json['district'] as String? ?? 'Kampala',
        country: json['country'] as String? ?? 'UG',
        founderId: json['founder_id'] as String,
        complianceStatus: ComplianceStatus.values.firstWhere(
          (s) => s.name == _camelFromSnake(json['compliance_status'] as String),
          orElse: () => ComplianceStatus.pending,
        ),
        assignedDesks: List<String>.from(json['assigned_desks'] ?? []),
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'sector': sector,
        'stage': stage.name,
        'description': description,
        'website': website,
        'district': district,
        'country': country,
        'founder_id': founderId,
        'compliance_status': complianceStatus.name,
        'assigned_desks': assignedDesks,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  static String _camelFromSnake(String s) =>
      s.replaceAllMapped(RegExp(r'_([a-z])'), (m) => m[1]!.toUpperCase());

  @override
  List<Object?> get props => [id, name, sector, stage, complianceStatus, updatedAt];
}
