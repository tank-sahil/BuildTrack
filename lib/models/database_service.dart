import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/project_model.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Collection references
  CollectionReference get _usersRef => _db.collection('users');
  CollectionReference get _projectsRef => _db.collection('projects');

  // ================= USER METHODS =================

  // Save or update user
  Future<void> saveUser(UserModel user) async {
    try {
      await _usersRef.doc(user.uid).set(
        user.toMap(),
        SetOptions(merge: true),
      );
    } catch (e) {
      throw Exception('Failed to save user: $e');
    }
  }

  // Fetch single user by UID
  Future<UserModel?> getUser(String uid) async {
    try {
      DocumentSnapshot doc = await _usersRef.doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to fetch user: $e');
    }
  }

  // ================= PROJECT METHODS =================

  // Create a new project (auto-generates document ID)
  Future<String> createProject(ProjectModel project) async {
    try {
      DocumentReference docRef = await _projectsRef.add(project.toMap());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create project: $e');
    }
  }

  // Fetch a single project by ID
  Future<ProjectModel?> getProject(String projectId) async {
    try {
      DocumentSnapshot doc = await _projectsRef.doc(projectId).get();
      if (doc.exists && doc.data() != null) {
        return ProjectModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to fetch project: $e');
    }
  }

  // Real-time stream of projects managed by a specific contractor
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

  // Real-time stream of projects assigned to a client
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

  // Update project status (e.g., 'active', 'completed', 'on_hold')
  Future<void> updateProjectStatus(String projectId, String status) async {
    try {
      await _projectsRef.doc(projectId).update({'status': status});
    } catch (e) {
      throw Exception('Failed to update project status: $e');
    }
  }
}