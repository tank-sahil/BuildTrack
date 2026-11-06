import 'package:cloud_firestore/cloud_firestore.dart';

class DailyLogModel {
  final String id;
  final String projectId;
  final String title;
  final String workDone;
  final String weather; // Sunny, Rainy, Cloudy, Windy
  final int totalLaborers;
  final List<String> photoUrls;
  final String recordedBy;
  final DateTime logDate;
  final DateTime createdAt;

  DailyLogModel({
    required this.id,
    required this.projectId,
    required this.title,
    required this.workDone,
    this.weather = 'Sunny',
    this.totalLaborers = 0,
    this.photoUrls = const [],
    required this.recordedBy,
    required this.logDate,
    required this.createdAt,
  });

  factory DailyLogModel.fromMap(Map<String, dynamic> data, String id) {
    return DailyLogModel(
      id: id,
      projectId: data['projectId'] ?? '',
      title: data['title'] ?? '',
      workDone: data['workDone'] ?? '',
      weather: data['weather'] ?? 'Sunny',
      totalLaborers: (data['totalLaborers'] as num?)?.toInt() ?? 0,
      photoUrls: List<String>.from(data['photoUrls'] ?? []),
      recordedBy: data['recordedBy'] ?? '',
      logDate: (data['logDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'projectId': projectId,
      'title': title,
      'workDone': workDone,
      'weather': weather,
      'totalLaborers': totalLaborers,
      'photoUrls': photoUrls,
      'recordedBy': recordedBy,
      'logDate': Timestamp.fromDate(logDate),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}