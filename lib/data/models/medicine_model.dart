import 'package:json_annotation/json_annotation.dart';

part 'medicine_model.g.dart';

/// Represents an extracted medicine entry and plain-language educational info.
@JsonSerializable()
class MedicineModel {
  const MedicineModel({
    required this.name,
    this.dosage,
    this.frequency,
    this.duration,
    this.generalUsage,
    this.commonSideEffects,
    this.precautions,
    this.instructions,
    this.isHighRisk = false,
    this.harmWarning,
  });

  final String name;
  final String? dosage;
  final String? frequency;
  final String? duration;

  @JsonKey(name: 'general_usage')
  final String? generalUsage;

  @JsonKey(name: 'common_side_effects')
  final String? commonSideEffects;

  final String? precautions;
  final String? instructions;

  @JsonKey(name: 'is_high_risk', defaultValue: false)
  final bool isHighRisk;

  @JsonKey(name: 'harm_warning')
  final String? harmWarning;

  bool get hasBodyHarmAlert =>
      isHighRisk || (harmWarning != null && harmWarning!.trim().isNotEmpty);

  factory MedicineModel.fromJson(Map<String, dynamic> json) =>
      _$MedicineModelFromJson(json);

  Map<String, dynamic> toJson() => _$MedicineModelToJson(this);
}
