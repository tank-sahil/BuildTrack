import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ClientProjectService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 1. Stream active project for the logged-in client
  static Stream<DocumentSnapshot?> streamActiveClientProject() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value(null);

    return _firestore
        .collection('projects')
        .where('clientId', isEqualTo: user.uid)
        .limit(1)
        .snapshots()
        .map((snapshot) => snapshot.docs.isNotEmpty ? snapshot.docs.first : null);
  }

  // 2. Register Client in Firebase Auth via REST API and write to Firestore
  static Future<String> createProjectWithClient({
    required String clientName,
    required String clientEmail,
    required String clientPassword,
    String? clientPhone,
    required String projectName,
    required String jobCode,
    required String projectLocation,
    required String projectType,
    required double contractValue,
    required String handoverDate,
    Map<String, dynamic>? additionalProjectData,
  }) async {
    final User? currentBuilder = FirebaseAuth.instance.currentUser;
    if (currentBuilder == null) {
      throw Exception('Builder session expired. Please sign in again.');
    }

    final String cleanEmail = clientEmail.trim().toLowerCase();
    final String cleanPassword = clientPassword.trim();
    final String cleanName = clientName.trim();

    String clientUid = '';

    // Step A: Check if client already exists in Firestore
    final existingUserQuery = await _firestore
        .collection('users')
        .where('email', isEqualTo: cleanEmail)
        .limit(1)
        .get();

    if (existingUserQuery.docs.isNotEmpty) {
      clientUid = existingUserQuery.docs.first.id;
    } else {
      // Step B: Register user via Firebase Auth REST API (avoids signing out builder)
      final String apiKey = Firebase.app().options.apiKey;
      final Uri signUpUri = Uri.parse(
        'https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=$apiKey',
      );

      final response = await http.post(
        signUpUri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': cleanEmail,
          'password': cleanPassword,
          'returnSecureToken': true,
        }),
      );

      final Map<String, dynamic> responseData = jsonDecode(response.body);

      if (response.statusCode == 200) {
        clientUid = responseData['localId'] as String;

        // Optional: Update display name in Firebase Auth
        final String idToken = responseData['idToken'] as String;
        final Uri updateUri = Uri.parse(
          'https://identitytoolkit.googleapis.com/v1/accounts:update?key=$apiKey',
        );
        await http.post(
          updateUri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'idToken': idToken,
            'displayName': cleanName,
            'returnSecureToken': false,
          }),
        );
      } else {
        final errorMsg = responseData['error']?['message']?.toString() ?? '';
        if (errorMsg.contains('EMAIL_EXISTS')) {
          // Attempt recovery from Auth if user existed in Auth but not in Firestore query
          final Uri signInUri = Uri.parse(
            'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=$apiKey',
          );
          final signInRes = await http.post(
            signInUri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': cleanEmail,
              'password': cleanPassword,
              'returnSecureToken': true,
            }),
          );
          final signInData = jsonDecode(signInRes.body);
          if (signInRes.statusCode == 200) {
            clientUid = signInData['localId'] as String;
          } else {
            throw Exception('An account with this email already exists.');
          }
        } else {
          throw Exception('Auth creation error: $errorMsg');
        }
      }
    }

    // Step C: Atomically write User and Project records
    final projectDocRef = _firestore.collection('projects').doc();
    final userDocRef = _firestore.collection('users').doc(clientUid);
    final String newProjectId = projectDocRef.id;

    final WriteBatch batch = _firestore.batch();

    batch.set(
      userDocRef,
      {
        'uid': clientUid,
        'name': cleanName,
        'email': cleanEmail,
        'role': 'client',
        if (clientPhone != null && clientPhone.trim().isNotEmpty)
          'phoneNumber': clientPhone.trim(),
        'assignedProjects': FieldValue.arrayUnion([newProjectId]),
        'createdBy': currentBuilder.uid,
        'createdAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    batch.set(projectDocRef, {
      'projectId': newProjectId,
      'projectName': projectName.trim(),
      'jobCode': jobCode.trim(),
      'location': projectLocation.trim(),
      'projectType': projectType,
      'contractorId': currentBuilder.uid,
      'builderId': currentBuilder.uid,
      'clientId': clientUid,
      'clientName': cleanName,
      'clientEmail': cleanEmail,
      'contractValue': contractValue,
      'handoverDate': handoverDate.trim(),
      'status': 'active',
      'collectedAmount': 0.0,
      'pendingDrawAmount': 0.0,
      'safetyStatus': 'Passed',
      'currentSprint': 'Site Mobilization & Foundation',
      'sprintProgress': 0.05,
      if (additionalProjectData != null) ...additionalProjectData,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    return newProjectId;
  }
}