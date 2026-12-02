import 'package:json_annotation/json_annotation.dart';

part 'patient_information_model.g.dart';

/// Optional patient and visit metadata extracted from a medical document.
@JsonSerializable()
class PatientInformationModel {
  const PatientInformationModel({
    this.name,
    this.age,
    this.gender,
    this.visitDate,
    this.doctorName,
    this.facility,
  });

  final String? name;
  final String? age;
  final String? gender;

  @JsonKey(name: 'visit_date')
  final String? visitDate;

  @JsonKey(name: 'doctor_name')
  final String? doctorName;

  final String? facility;

  bool get isEmpty =>
      _isBlank(name) &&
      _isBlank(age) &&
      _isBlank(gender) &&
      _isBlank(visitDate) &&
      _isBlank(doctorName) &&
      _isBlank(facility);

  static bool _isBlank(String? value) => value == null || value.trim().isEmpty;

  factory PatientInformationModel.fromJson(Map<String, dynamic> json) =>
      _$PatientInformationModelFromJson(json);

  Map<String, dynamic> toJson() => _$PatientInformationModelToJson(this);
}
