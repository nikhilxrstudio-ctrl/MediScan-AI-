import 'package:json_annotation/json_annotation.dart';

part 'test_result_model.g.dart';

/// Represents an individual lab or diagnostic test measurement.
@JsonSerializable()
class TestResultModel {
  const TestResultModel({
    required this.testName,
    required this.value,
    this.unit,
    this.referenceRange,
    this.status,
    this.notes,
  });

  @JsonKey(name: 'test_name')
  final String testName;
  final String value;
  final String? unit;
  @JsonKey(name: 'reference_range')
  final String? referenceRange;
  final String? status;
  final String? notes;

  bool get isAbnormal {
    final normalized = status?.trim().toLowerCase();
    return normalized == 'high' ||
        normalized == 'low' ||
        normalized == 'critical' ||
        normalized == 'abnormal';
  }

  factory TestResultModel.fromJson(Map<String, dynamic> json) =>
      _$TestResultModelFromJson(json);

  Map<String, dynamic> toJson() => _$TestResultModelToJson(this);
}
