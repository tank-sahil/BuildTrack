import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';

import '../../Resorce/app_images.dart';
import '../../Resorce/theme/app_colors.dart';
import '../../Resorce/theme/app_text_style.dart';

enum DocCategory { all, drawings, permits, contracts, inspections }

class DocumentModel {
  final String id;
  final String title;
  final String categoryName;
  final DocCategory category;
  final String fileSize;
  final String dateAdded;
  final String version;
  final String fileUrl;
  final IconData icon;

  const DocumentModel({
    required this.id,
    required this.title,
    required this.categoryName,
    required this.category,
    required this.fileSize,
    required this.dateAdded,
    required this.version,
    required this.fileUrl,
    required this.icon,
  });

  factory DocumentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final String catStr = data['category'] ?? 'drawings';

    DocCategory cat = DocCategory.drawings;
    IconData icon = Icons.architecture_rounded;
    String catName = 'Drawings & Plans';

    switch (catStr) {
      case 'permits':
        cat = DocCategory.permits;
        icon = Icons.verified_user_outlined;
        catName = 'Permits & Approvals';
        break;
      case 'contracts':
        cat = DocCategory.contracts;
        icon = Icons.gavel_rounded;
        catName = 'Contracts & Legal';
        break;
      case 'inspections':
        cat = DocCategory.inspections;
        icon = Icons.fact_check_outlined;
        catName = 'Inspection Reports';
        break;
      case 'drawings':
      default:
        cat = DocCategory.drawings;
        icon = Icons.architecture_rounded;
        catName = 'Drawings & Plans';
        break;
    }

    return DocumentModel(
      id: doc.id,
      title: data['title'] ?? 'Untitled Document',
      categoryName: data['categoryName'] ?? catName,
      category: cat,
      fileSize: data['fileSize'] ?? 'Document',
      dateAdded: data['dateAdded'] ?? 'Recently',
      version: data['version'] ?? 'v1.0',
      fileUrl: data['fileUrl'] ?? '',
      icon: icon,
    );
  }
}

class DocumentsPage extends StatefulWidget {
  const DocumentsPage({super.key});

  @override
  State<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends State<DocumentsPage> {
  final User? _currentUser = FirebaseAuth.instance.currentUser;
  DocCategory _selectedCategory = DocCategory.all;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _handleDownload(DocumentModel doc) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Accessing "${doc.title}"...',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showUploadBottomSheet(String projectId) {
    final titleController = TextEditingController();
    final versionController = TextEditingController(text: 'v1.0 Final');
    DocCategory selectedCat = DocCategory.drawings;
    File? pickedFile;
    String? pickedFileName;
    String? pickedFileSize;
    bool isUploading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> chooseLocalFile() async {
              try {
                final FilePickerResult? result = await FilePicker.platform.pickFiles(
                  type: FileType.custom,
                  allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'dwg', 'docx'],
                );

                if (result != null && result.files.single.path != null) {
                  final file = File(result.files.single.path!);
                  final bytes = await file.length();
                  final mb = (bytes / (1024 * 1024)).toStringAsFixed(1);

                  setModalState(() {
                    pickedFile = file;
                    pickedFileName = result.files.single.name;
                    pickedFileSize = '$mb MB • ${result.files.single.extension?.toUpperCase() ?? "FILE"}';
                    if (titleController.text.trim().isEmpty) {
                      titleController.text = result.files.single.name.split('.').first;
                    }
                  });
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('File selection failed: $e'), backgroundColor: AppColors.error),
                  );
                }
              }
            }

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
                        Text('Upload Project Document', style: AppTextStyles.title.copyWith(fontSize: 18)),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Document Title',
                        hintText: 'e.g., Structural Steel Inspection Sign-Off',
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<DocCategory>(
                      value: selectedCat,
                      decoration: const InputDecoration(labelText: 'Document Category'),
                      items: const [
                        DropdownMenuItem(value: DocCategory.drawings, child: Text('Drawings & Blueprints')),
                        DropdownMenuItem(value: DocCategory.permits, child: Text('City Permits & Approvals')),
                        DropdownMenuItem(value: DocCategory.contracts, child: Text('Contracts & Legal')),
                        DropdownMenuItem(value: DocCategory.inspections, child: Text('Inspection Reports')),
                      ],
                      onChanged: (val) {
                        if (val != null) setModalState(() => selectedCat = val);
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: versionController,
                      decoration: const InputDecoration(
                        labelText: 'Version / Status Tag',
                        hintText: 'e.g., v2.0 Approved',
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Active device file picker dropzone
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: chooseLocalFile,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
                        decoration: BoxDecoration(
                          color: pickedFile != null ? AppColors.primary.withValues(alpha: 0.05) : AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: pickedFile != null ? AppColors.primary : AppColors.border),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              pickedFile != null ? Icons.task_rounded : Icons.cloud_upload_outlined,
                              size: 36,
                              color: AppColors.primary,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              pickedFileName ?? 'Tap to select PDF, DWG, or Drawing from Device',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              pickedFileSize ?? 'Supported formats: PDF, DWG, PNG, JPG (Max 50MB)',
                              style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: isUploading
                            ? null
                            : () async {
                          final title = titleController.text.trim();
                          if (title.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter a document title.'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                            return;
                          }

                          if (pickedFile == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please select a file to upload.'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                            return;
                          }

                          setModalState(() => isUploading = true);

                          try {
                            String catKey = 'drawings';
                            String catLabel = 'Drawings & Plans';

                            if (selectedCat == DocCategory.permits) {
                              catKey = 'permits';
                              catLabel = 'Permits & Approvals';
                            } else if (selectedCat == DocCategory.contracts) {
                              catKey = 'contracts';
                              catLabel = 'Contracts & Legal';
                            } else if (selectedCat == DocCategory.inspections) {
                              catKey = 'inspections';
                              catLabel = 'Inspection Reports';
                            }

                            final now = DateTime.now();
                            final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
                            final dateStr = '${months[now.month - 1]} ${now.day.toString().padLeft(2, '0')}, ${now.year}';

                            // Upload file to Firebase Storage
                            String fileUrl = '';
                            try {
                              final storageRef = FirebaseStorage.instance
                                  .ref()
                                  .child('projects/$projectId/documents/${now.millisecondsSinceEpoch}_$pickedFileName');
                              final task = await storageRef.putFile(pickedFile!);
                              fileUrl = await task.ref.getDownloadURL();
                            } catch (storageErr) {
                              debugPrint('Document Storage Upload Error: $storageErr');
                            }

                            // Save document record in Firestore
                            await FirebaseFirestore.instance
                                .collection('projects')
                                .doc(projectId)
                                .collection('documents')
                                .add({
                              'title': title,
                              'category': catKey,
                              'categoryName': catLabel,
                              'fileSize': pickedFileSize ?? 'PDF Document',
                              'dateAdded': dateStr,
                              'version': versionController.text.trim().isEmpty ? 'v1.0' : versionController.text.trim(),
                              'fileUrl': fileUrl,
                              'createdAt': FieldValue.serverTimestamp(),
                            });

                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Document uploaded successfully!'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Upload failed: $e'), backgroundColor: AppColors.error),
                              );
                            }
                          } finally {
                            setModalState(() => isUploading = false);
                          }
                        },
                        icon: isUploading
                            ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                            : const Icon(Icons.file_upload_outlined, size: 18),
                        label: Text(isUploading ? 'Uploading Document...' : 'Confirm & Upload Document'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please sign in to view documents.')),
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
              'Project Documents',
              style: AppTextStyles.title.copyWith(fontSize: 18),
            ),
            backgroundColor: AppColors.white,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
          ),
          floatingActionButton: activeProjectId.isEmpty
              ? null
              : FloatingActionButton.extended(
            onPressed: () => _showUploadBottomSheet(activeProjectId),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.upload_file_rounded, size: 20),
            label: Text('Upload File', style: AppTextStyles.button.copyWith(fontSize: 14)),
          ),
          body: activeProjectId.isEmpty
              ? _buildNoActiveProjectState()
              : _buildDocumentsStream(activeProjectId),
        );
      },
    );
  }

  Widget _buildNoActiveProjectState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.folder_off_outlined, size: 54, color: AppColors.textSecondary),
            const SizedBox(height: 16),
            Text('No Active Site Selected', style: AppTextStyles.heading1.copyWith(fontSize: 18)),
            const SizedBox(height: 8),
            Text(
              'Select an active workspace from your profile to access drawings, permits, and inspection reports.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocumentsStream(String projectId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('projects')
          .doc(projectId)
          .collection('documents')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data?.docs ?? [];
        final allDocuments = docs.map((d) => DocumentModel.fromFirestore(d)).toList();

        final filteredDocuments = allDocuments.where((doc) {
          final matchesCategory = _selectedCategory == DocCategory.all || doc.category == _selectedCategory;
          final query = _searchController.text.toLowerCase();
          final matchesSearch = doc.title.toLowerCase().contains(query) ||
              doc.categoryName.toLowerCase().contains(query);
          return matchesCategory && matchesSearch;
        }).toList();

        return Column(
          children: [
            Container(
              color: AppColors.white,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search blueprints, permits, contracts...',
                      prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.textSecondary),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      fillColor: AppColors.background,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _buildFilterChip('All (${allDocuments.length})', DocCategory.all),
                        const SizedBox(width: 8),
                        _buildFilterChip('Blueprints', DocCategory.drawings),
                        const SizedBox(width: 8),
                        _buildFilterChip('Permits', DocCategory.permits),
                        const SizedBox(width: 8),
                        _buildFilterChip('Contracts', DocCategory.contracts),
                        const SizedBox(width: 8),
                        _buildFilterChip('Inspections', DocCategory.inspections),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: filteredDocuments.isEmpty
                  ? Center(
                child: Text(
                  allDocuments.isEmpty ? 'No documents uploaded yet' : 'No matching documents found',
                  style: AppTextStyles.bodyMedium,
                ),
              )
                  : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 80),
                itemCount: filteredDocuments.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final doc = filteredDocuments[index];
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(doc.icon, color: AppColors.primary, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                doc.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                              const SizedBox(height: 2),
                              Text('${doc.categoryName} • ${doc.fileSize}', style: AppTextStyles.caption.copyWith(fontSize: 11)),
                              Text('Added on ${doc.dateAdded}', style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary, fontSize: 10)),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.download_rounded, color: AppColors.primary, size: 20),
                          onPressed: () => _handleDownload(doc),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFilterChip(String label, DocCategory category) {
    final isSelected = _selectedCategory == category;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _selectedCategory = category),
      backgroundColor: AppColors.white,
      selectedColor: AppColors.primary,
      labelStyle: AppTextStyles.caption.copyWith(
        color: isSelected ? Colors.white : AppColors.textPrimary,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
        fontSize: 11,
      ),
      side: BorderSide(color: isSelected ? AppColors.primary : AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      showCheckmark: false,
    );
  }
}