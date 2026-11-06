import 'package:cloud_firestore/cloud_firestore.dart';

class MaterialLogModel {
  final String id;
  final String projectId;
  final String materialName; // Cement, Sand, Steel, Bricks
  final double quantity;
  final String unit; // bags, tons, brass, pieces
  final String supplier;
  final DateTime receivedDate;
  final DateTime createdAt;

  MaterialLogModel({
    required this.id,
    required this.projectId,
    required this.materialName,
    required this.quantity,
    required this.unit,
    this.supplier = '',
    required this.receivedDate,
    required this.createdAt,
  });

  factory MaterialLogModel.fromMap(Map<String, dynamic> data, String id) {
    return MaterialLogModel(
      id: id,
      projectId: data['projectId'] ?? '',
      materialName: data['materialName'] ?? '',
      quantity: (data['quantity'] as num?)?.toDouble() ?? 0.0,
      unit: data['unit'] ?? '',
      supplier: data['supplier'] ?? '',
      receivedDate: (data['receivedDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'projectId': projectId,
      'materialName': materialName,
      'quantity': quantity,
      'unit': unit,
      'supplier': supplier,
      'receivedDate': Timestamp.fromDate(receivedDate),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}