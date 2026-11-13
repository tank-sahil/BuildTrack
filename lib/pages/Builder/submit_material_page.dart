import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';

import '../../Resorce/theme/app_colors.dart';
import '../../Resorce/theme/app_text_style.dart';

const String _imgBbApiKey = 'bd959f235ce7dfbbec06320daa422bcc';

class SubmitMaterialPage extends StatefulWidget {
  const SubmitMaterialPage({super.key});

  @override
  State<SubmitMaterialPage> createState() => _SubmitMaterialPageState();
}

class _SubmitMaterialPageState extends State<SubmitMaterialPage> {
  final _formKey = GlobalKey<FormState>();
  final User? _currentUser = FirebaseAuth.instance.currentUser;

  final _nameController = TextEditingController();
  final _brandController = TextEditingController();
  final _specController = TextEditingController();
  final _supplierController = TextEditingController();
  final _estCostController = TextEditingController();

  String _selectedCategory = 'Flooring & Tiles';
  File? _pickedImageFile;
  File? _pickedPdfFile;
  String? _pickedPdfName;
  bool _isSubmitting = false;

  final ImagePicker _picker = ImagePicker();

  final List<String> _categories = const [
    'Flooring & Tiles',
    'Kitchen & Bath Fixtures',
    'Interior Paint & Finishes',
    'Electrical & Lighting',
    'Hardware & Doors',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _specController.dispose();
    _supplierController.dispose();
    _estCostController.dispose();
    super.dispose();
  }

  // Upload image to ImgBB and return the public URL
  Future<String> _uploadImageToImgBB(File imageFile) async {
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

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 85,
      );
      if (image != null && mounted) {
        setState(() {
          _pickedImageFile = File(image.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick photo: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _pickPdfDocument() async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx'],
      );
      if (result != null && result.files.single.path != null && mounted) {
        setState(() {
          _pickedPdfFile = File(result.files.single.path!);
          _pickedPdfName = result.files.single.name;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pick file: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _handleSubmit(String activeProjectId) async {
    if (!_formKey.currentState!.validate()) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    if (activeProjectId.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('No active project found. Select a project before submitting specs.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      String? uploadedImageUrl;
      String? uploadedPdfUrl;
      final int now = DateTime.now().millisecondsSinceEpoch;

      // 1. Upload Material Photo to ImgBB if selected
      if (_pickedImageFile != null) {
        try {
          uploadedImageUrl = await _uploadImageToImgBB(_pickedImageFile!);
        } catch (imgErr) {
          debugPrint('ImgBB Image upload error: $imgErr');
          throw Exception('Failed to upload material photo: $imgErr');
        }
      }

      // 2. Upload Cut Sheet PDF if selected (Firebase Storage)
      if (_pickedPdfFile != null) {
        try {
          final docRef = FirebaseStorage.instance
              .ref()
              .child('projects/$activeProjectId/materials/${now}_spec.pdf');
          final task = await docRef.putFile(_pickedPdfFile!);
          uploadedPdfUrl = await task.ref.getDownloadURL();
        } catch (storageErr) {
          debugPrint('Material PDF upload error: $storageErr');
        }
      }

      // 3. Save to Firestore
      await FirebaseFirestore.instance
          .collection('projects')
          .doc(activeProjectId)
          .collection('material_specs')
          .add({
        'name': _nameController.text.trim(),
        'category': _selectedCategory,
        'brand': _brandController.text.trim(),
        'specifications': _specController.text.trim(),
        'supplier': _supplierController.text.trim().isEmpty ? 'Direct Sourcing' : _supplierController.text.trim(),
        'unitCost': _estCostController.text.trim().isEmpty ? 'TBD' : _estCostController.text.trim(),
        'imageUrl': uploadedImageUrl ?? '',
        'cutSheetUrl': uploadedPdfUrl ?? '',
        'cutSheetName': _pickedPdfName ?? '',
        'status': 'pending',
        'contractorId': _currentUser?.uid,
        'submittedAt': FieldValue.serverTimestamp(),
      });

      messenger.showSnackBar(
        const SnackBar(
          content: Text('Material spec submitted! Sent to client for sign-off.'),
          backgroundColor: AppColors.success,
        ),
      );

      navigator.pop();
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Failed to submit specification: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please sign in to submit material specs.')),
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
              'Submit Material Spec',
              style: AppTextStyles.title.copyWith(fontSize: 18),
            ),
            backgroundColor: AppColors.white,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildNoticeBanner(),
                  const SizedBox(height: 20),

                  Text('Material Photo / Sample', style: AppTextStyles.title.copyWith(fontSize: 15)),
                  const SizedBox(height: 8),

                  _buildImagePreviewArea(),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickImage(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library_outlined, size: 18),
                          label: const Text('Open Gallery'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickImage(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_outlined, size: 18),
                          label: const Text('Take Photo'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  Text(
                    'Category',
                    style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _selectedCategory,
                    items: _categories.map((cat) => DropdownMenuItem(value: cat, child: Text(cat))).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedCategory = val);
                    },
                    decoration: const InputDecoration(
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                  ),
                  const SizedBox(height: 16),

                  _buildTextField(
                    label: 'Material / Product Name',
                    hint: 'e.g., Matte Porcelain Floor Tile 600x1200',
                    controller: _nameController,
                    validator: (val) => val == null || val.trim().isEmpty ? 'Please enter material name' : null,
                  ),
                  const SizedBox(height: 16),

                  _buildTextField(
                    label: 'Brand / Manufacturer',
                    hint: 'e.g., Marazzi Ceramiche / Kohler',
                    controller: _brandController,
                    validator: (val) => val == null || val.trim().isEmpty ? 'Please enter brand/maker' : null,
                  ),
                  const SizedBox(height: 16),

                  _buildTextField(
                    label: 'Technical Specifications & Model',
                    hint: 'e.g., SKU #MZ-402 • Finish: Matte Greige • R10 Slip Rated',
                    controller: _specController,
                    maxLines: 2,
                    validator: (val) => val == null || val.trim().isEmpty ? 'Please provide technical specs' : null,
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          label: 'Supplier / Vendor',
                          hint: 'e.g., Apex Stone Hub',
                          controller: _supplierController,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTextField(
                          label: 'Unit Cost / Budget',
                          hint: 'e.g., \$45/sq.m',
                          controller: _estCostController,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  _buildAttachmentCard(),
                  const SizedBox(height: 28),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isSubmitting ? null : () => _handleSubmit(activeProjectId),
                      icon: _isSubmitting
                          ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                          : const Icon(Icons.send_rounded, size: 18),
                      label: Text(_isSubmitting ? 'Submitting Spec Sheet...' : 'Send to Client for Approval'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildNoticeBanner() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Once submitted, this spec will appear under the client’s Material Approvals tab for sign-off.',
              style: AppTextStyles.caption.copyWith(color: AppColors.textPrimary, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreviewArea() {
    return Container(
      width: double.infinity,
      height: 170,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: _pickedImageFile != null
          ? Stack(
        fit: StackFit.expand,
        children: [
          Image.file(_pickedImageFile!, fit: BoxFit.cover),
          Positioned(
            top: 8,
            right: 8,
            child: GestureDetector(
              onTap: () => setState(() => _pickedImageFile = null),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                child: const Icon(Icons.close, size: 16, color: Colors.white),
              ),
            ),
          ),
        ],
      )
          : InkWell(
        onTap: () => _pickImage(ImageSource.gallery),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_photo_alternate_outlined, size: 44, color: AppColors.textSecondary),
              const SizedBox(height: 8),
              Text('Tap to select photo from gallery', style: AppTextStyles.bodyMedium),
              const SizedBox(height: 2),
              Text('JPG or PNG up to 10MB', style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ],=
    );
  }

  Widget _buildAttachmentCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _pickedPdfName ?? 'Attach Cut Sheet / Brochure',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                Text(
                  _pickedPdfFile != null ? 'File ready for upload' : 'PDF spec sheet from manufacturer (Optional)',
                  style: AppTextStyles.caption.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: _pickPdfDocument,
            child: Text(_pickedPdfFile != null ? 'Change' : 'Browse'),
          ),
        ],
      ),
    );
  }
}