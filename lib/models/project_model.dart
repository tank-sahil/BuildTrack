import 'package:cloud_firestore/cloud_firestore.dart';

class ProjectModel {
  final String id;
  final String projectName;
  final String location;
  final String contractorId;
  final String clientId;
  final String status;
  final DateTime startDate;
  final DateTime createdAt;

  ProjectModel({
    required this.id,
    required this.projectName,
    required this.location,
    required this.contractorId,
    required this.clientId,
    this.status = 'active',
    required this.startDate,
    required this.createdAt,
  });

  // Convert Firestore DocumentSnapshot into ProjectModel
  factory ProjectModel.fromMap(Map<String, dynamic> data, String id) {
    return ProjectModel(
      id: id,
      projectName: data['projectName'] ?? '',
      location: data['location'] ?? '',
      contractorId: data['contractorId'] ?? '',
      clientId: data['clientId'] ?? '',
      status: data['status'] ?? 'active',
      startDate: (data['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  // Convert ProjectModel to Map for Firestore writing
  Map<String, dynamic> toMap() {
    return {
      'projectName': projectName,
      'location': location,
      'contractorId': contractorId,
      'clientId': clientId,
      'status': status,
      'startDate': Timestamp.fromDate(startDate),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}