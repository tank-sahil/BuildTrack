import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/project_model.dart';
import '../models/daily_log_model.dart';
import '../models/task_model.dart';
import '../models/document_model.dart';
import '../models/material_log_model.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Collection references
  CollectionReference get _usersRef => _db.collection('users');
  CollectionReference get _projectsRef => _db.collection('projects');
  CollectionReference get _dailyLogsRef => _db.collection('daily_logs');
  CollectionReference get _tasksRef => _db.collection('tasks');
  CollectionReference get _documentsRef => _db.collection('documents');
  CollectionReference get _materialsRef => _db.collection('materials');

  // ================= USER METHODS =================

  Future<void> saveUser(UserModel user) async {
    await _usersRef.doc(user.uid).set(user.toMap(), SetOptions(merge: true));
  }

  Future<UserModel?> getUser(String uid) async {
    DocumentSnapshot doc = await _usersRef.doc(uid).get();
    if (doc.exists && doc.data() != null) {
      return UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    }
    return null;
  }

  // ================= PROJECT METHODS =================

  Future<String> createProject(ProjectModel project) async {
    DocumentReference docRef = await _projectsRef.add(project.toMap());
    return docRef.id;
  }

  Stream<List<ProjectModel>> streamContractorProjects(String contractorId) {
    return _projectsRef
        .where('contractorId', isEqualTo: contractorId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) =>
        ProjectModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList());
  }

  Stream<List<ProjectModel>> streamClientProjects(String clientId) {
    return _projectsRef
        .where('clientId', isEqualTo: clientId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) =>
        ProjectModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList());
  }

  // ================= DAILY LOG METHODS =================

  Future<String> addDailyLog(DailyLogModel log) async {
    DocumentReference docRef = await _dailyLogsRef.add(log.toMap());
    return docRef.id;
  }

  Stream<List<DailyLogModel>> streamDailyLogs(String projectId) {
    return _dailyLogsRef
        .where('projectId', isEqualTo: projectId)
        .orderBy('logDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) =>
        DailyLogModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList());
  }

  // ================= TASK METHODS =================

  Future<String> addTask(TaskModel task) async {
    DocumentReference docRef = await _tasksRef.add(task.toMap());
    return docRef.id;
  }

  Future<void> updateTaskStatus(String taskId, String status) async {
    await _tasksRef.doc(taskId).update({'status': status});
  }

  Stream<List<TaskModel>> streamTasks(String projectId) {
    return _tasksRef
        .where('projectId', isEqualTo: projectId)
        .orderBy('dueDate', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) =>
        TaskModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList());
  }

  // ================= MATERIAL LOG METHODS =================

  Future<String> addMaterialLog(MaterialLogModel material) async {
    DocumentReference docRef = await _materialsRef.add(material.toMap());
    return docRef.id;
  }

  Stream<List<MaterialLogModel>> streamMaterialLogs(String projectId) {
    return _materialsRef
        .where('projectId', isEqualTo: projectId)
        .orderBy('receivedDate', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => MaterialLogModel.fromMap(
        doc.data() as Map<String, dynamic>, doc.id))
        .toList());
  }

  // ================= DOCUMENT METHODS =================

  Future<String> addDocument(DocumentModel document) async {
    DocumentReference docRef = await _documentsRef.add(document.toMap());
    return docRef.id;
  }

  Stream<List<DocumentModel>> streamDocuments(String projectId) {
    return _documentsRef
        .where('projectId', isEqualTo: projectId)
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) =>
        DocumentModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList());
  }
}