import 'package:cloud_firestore/cloud_firestore.dart';

class DocumentModel {
  final String id;
  final String projectId;
  final String title;
  final String fileUrl;
  final String fileType; // pdf, image, drawing
  final String uploadedBy;
  final DateTime uploadedAt;

  DocumentModel({
    required this.id,
    required this.projectId,
    required this.title,
    required this.fileUrl,
    required this.fileType,
    required this.uploadedBy,
    required this.uploadedAt,
  });

  factory DocumentModel.fromMap(Map<String, dynamic> data, String id) {
    return DocumentModel(
      id: id,
      projectId: data['projectId'] ?? '',
      title: data['title'] ?? '',
      fileUrl: data['fileUrl'] ?? '',
      fileType: data['fileType'] ?? 'pdf',
      uploadedBy: data['uploadedBy'] ?? '',
      uploadedAt: (data['uploadedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'projectId': projectId,
      'title': title,
      'fileUrl': fileUrl,
      'fileType': fileType,
      'uploadedBy': uploadedBy,
      'uploadedAt': Timestamp.fromDate(uploadedAt),
    };
  }
}