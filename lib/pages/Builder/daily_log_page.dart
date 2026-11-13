import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../Resorce/app_images.dart';
import '../../Resorce/theme/app_colors.dart';
import '../../Resorce/theme/app_text_style.dart';

const String _imgBbApiKey = 'bd959f235ce7dfbbec06320daa422bcc';

class DailyLogEntry {
  final String id;
  final String date;
  final String weather;
  final int workerCount;
  final String notes;
  final List<String> imageUrls;
  final List<int> imageIndices;
  final String? blocker;
  final DateTime? createdAt;

  const DailyLogEntry({
    required this.id,
    required this.date,
    required this.weather,
    required this.workerCount,
    required this.notes,
    required this.imageUrls,
    required this.imageIndices,
    this.blocker,
    this.createdAt,
  });

  factory DailyLogEntry.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    final rawUrls = data['imageUrls'] as List<dynamic>? ?? [];
    final List<String> parsedUrls = rawUrls.map((e) => e.toString()).toList();

    final rawImages = data['imageIndices'] as List<dynamic>? ?? [];
    final List<int> parsedImages = rawImages.map((e) => (e as num).toInt()).toList();

    DateTime? created;
    if (data['createdAt'] is Timestamp) {
      created = (data['createdAt'] as Timestamp).toDate();
    }

    return DailyLogEntry(
      id: doc.id,
      date: data['date'] ?? 'Recent Entry',
      weather: data['weather'] ?? 'Clear / 25°C',
      workerCount: (data['workerCount'] as num?)?.toInt() ?? 0,
      notes: data['notes'] ?? '',
      imageUrls: parsedUrls,
      imageIndices: parsedImages,
      blocker: data['blocker'],
      createdAt: created,
    );
  }
}

class DailyLogPage extends StatefulWidget {
  const DailyLogPage({super.key});

  @override
  State<DailyLogPage> createState() => _DailyLogPageState();
}

class _DailyLogPageState extends State<DailyLogPage> {
  final User? _currentUser = FirebaseAuth.instance.currentUser;

  @override
  Widget build(BuildContext context) {
    if (_currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please sign in to view daily site logs.')),
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser.uid)
          .snapshots(),
      builder: (context, userSnap) {
        final userData = (userSnap.data?.data() as Map<String, dynamic>?) ?? {};
        final String activeProjectId = userData['activeProjectId'] ?? '';

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text(
              'Daily Site Logs',
              style: AppTextStyles.title.copyWith(fontSize: 18),
            ),
            backgroundColor: AppColors.white,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
          ),
          floatingActionButton: activeProjectId.isEmpty
              ? null
              : FloatingActionButton.extended(
            onPressed: () => _openCreateLogSheet(activeProjectId),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_a_photo_rounded, size: 20),
            label: Text(
              'New Entry',
              style: AppTextStyles.button.copyWith(fontSize: 14),
            ),
          ),
          body: activeProjectId.isEmpty
              ? _buildNoActiveProjectState()
              : _buildLogsStream(activeProjectId),
        );
      },
    );
  }

  void _openCreateLogSheet(String projectId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _CreateLogBottomSheet(projectId: projectId),
    );
  }

  Widget _buildNoActiveProjectState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.business_center_outlined, size: 60, color: AppColors.textSecondary),
            const SizedBox(height: 16),
            Text('No Active Site Selected', style: AppTextStyles.heading1.copyWith(fontSize: 18)),
            const SizedBox(height: 8),
            Text(
              'Select an active workspace from your profile to view and record site logs.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogsStream(String projectId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('projects')
          .doc(projectId)
          .collection('daily_logs')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Failed to load site logs: ${snapshot.error}',
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.error),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.history_edu_outlined, size: 54, color: AppColors.textSecondary),
                const SizedBox(height: 12),
                Text(
                  'No site logs published yet',
                  style: AppTextStyles.title.copyWith(fontSize: 16),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tap "+ New Entry" below to post site photos & updates.',
                  style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          );
        }

        final logs = docs.map((d) => DailyLogEntry.fromFirestore(d)).toList();

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
          itemCount: logs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 14),
          itemBuilder: (context, index) {
            return _buildLogCard(logs[index]);
          },
        );
      },
    );
  }

  Widget _buildLogCard(DailyLogEntry log) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                log.date,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.groups_rounded, size: 14, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text(
                      '${log.workerCount} Crew',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.wb_sunny_outlined, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(
                log.weather,
                style: AppTextStyles.caption.copyWith(fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            log.notes,
            style: AppTextStyles.body.copyWith(
              fontSize: 13,
              height: 1.4,
              color: AppColors.textPrimary,
            ),
          ),
          if (log.blocker != null && log.blocker!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.report_problem_outlined, size: 16, color: AppColors.warning),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      log.blocker!,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textPrimary,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (log.imageUrls.isNotEmpty || log.imageIndices.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 75,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: log.imageUrls.isNotEmpty ? log.imageUrls.length : log.imageIndices.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, imgIdx) {
                  return Container(
                    width: 75,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: log.imageUrls.isNotEmpty
                        ? Image.network(
                      log.imageUrls[imgIdx],
                      fit: BoxFit.cover,
                      loadingBuilder: (_, child, progress) => progress == null
                          ? child
                          : const Center(
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.broken_image_outlined,
                        color: AppColors.textSecondary,
                      ),
                    )
                        : Image.asset(
                      AppImages.images[log.imageIndices[imgIdx]],
                      fit: BoxFit.cover,
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CreateLogBottomSheet extends StatefulWidget {
  final String projectId;
  const _CreateLogBottomSheet({required this.projectId});

  @override
  State<_CreateLogBottomSheet> createState() => _CreateLogBottomSheetState();
}

class _CreateLogBottomSheetState extends State<_CreateLogBottomSheet> {
  late final TextEditingController _notesController;
  late final TextEditingController _workersController;
  late final TextEditingController _blockerController;
  late final TextEditingController _weatherController;
  final List<File> _pickedPhotos = [];
  final ImagePicker _picker = ImagePicker();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController();
    _workersController = TextEditingController(text: '16');
    _blockerController = TextEditingController();
    _weatherController = TextEditingController(text: 'Sunny / 26°C');
  }

  @override
  void dispose() {
    _notesController.dispose();
    _workersController.dispose();
    _blockerController.dispose();
    _weatherController.dispose();
    super.dispose();
  }

  Future<String> _uploadToImgBB(File imageFile) async {
    final uri = Uri.parse('https://api.imgbb.com/1/upload?key=$_imgBbApiKey');
    final request = http.MultipartRequest('POST', uri)
      ..files.add(await http.MultipartFile.fromPath('image', imageFile.path));

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      final Map<String, dynamic> body = jsonDecode(response.body);
      if (body['success'] == true) {
        return body['data']['url'] as String;
      }
    }
    throw Exception('ImgBB upload error (${response.statusCode}): ${response.body}');
  }

  Future<void> _pickPhotos() async {
    try {
      final List<XFile> images = await _picker.pickMultiImage(
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
      );
      if (images.isNotEmpty && mounted) {
        setState(() {
          _pickedPhotos.addAll(images.map((x) => File(x.path)));
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error accessing gallery: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _submit() async {
    final text = _notesController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter progress notes.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final now = DateTime.now();
      final formattedDate = '${now.day}/${now.month}/${now.year}';
      final List<String> uploadedUrls = [];

      for (int i = 0; i < _pickedPhotos.length; i++) {
        final url = await _uploadToImgBB(_pickedPhotos[i]);
        uploadedUrls.add(url);
      }

      if (_pickedPhotos.isNotEmpty && uploadedUrls.isEmpty) {
        throw Exception('Photo upload failed. Check connection.');
      }

      await FirebaseFirestore.instance
          .collection('projects')
          .doc(widget.projectId)
          .collection('daily_logs')
          .add({
        'date': formattedDate,
        'weather': _weatherController.text.trim(),
        'workerCount': int.tryParse(_workersController.text.trim()) ?? 15,
        'notes': text,
        'blocker': _blockerController.text.trim().isEmpty ? null : _blockerController.text.trim(),
        'imageUrls': uploadedUrls,
        'imageIndices': uploadedUrls.isEmpty && _pickedPhotos.isEmpty
            ? [AppImages.onboarding1]
            : [],
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Daily log published successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to publish log: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Record Daily Site Log', style: AppTextStyles.title.copyWith(fontSize: 18)),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _workersController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Worker Count',
                      prefixIcon: Icon(Icons.engineering_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _weatherController,
                    decoration: const InputDecoration(
                      labelText: 'Weather',
                      prefixIcon: Icon(Icons.wb_sunny_outlined),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Activities & Progress Notes',
                hintText: 'Work completed on site today...',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _blockerController,
              decoration: const InputDecoration(
                labelText: 'Blockers / Delays (Optional)',
                hintText: 'e.g., Concrete pump delay, rain stoppage',
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Site Progress Photos (${_pickedPhotos.length})',
              style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            if (_pickedPhotos.isNotEmpty)
              SizedBox(
                height: 70,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _pickedPhotos.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, idx) {
                    return Stack(
                      children: [
                        Container(
                          width: 70,
                          height: 70,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.file(_pickedPhotos[idx], fit: BoxFit.cover),
                        ),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: GestureDetector(
                            onTap: () => setState(() => _pickedPhotos.removeAt(idx)),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close, size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _pickPhotos,
              icon: const Icon(Icons.photo_library_outlined, size: 18),
              label: const Text('Add Photos from Gallery'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                side: const BorderSide(color: AppColors.primary),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _submit,
                child: _isSaving
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
                    : const Text('Publish Daily Log'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}