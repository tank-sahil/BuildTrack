import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../Resorce/theme/app_colors.dart';
import '../../Resorce/theme/app_text_style.dart';
import '../../services/email_service.dart';
import '../../services/client_project_service.dart';

class CreateProjectPage extends StatefulWidget {
  const CreateProjectPage({super.key});

  @override
  State<CreateProjectPage> createState() => _CreateProjectPageState();
}

class _CreateProjectPageState extends State<CreateProjectPage> {
  final _formKey = GlobalKey<FormState>();

  final _projectNameController = TextEditingController();
  final _jobCodeController = TextEditingController(
    text: 'BT-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
  );
  final _unitAddressController = TextEditingController();
  final _clientNameController = TextEditingController();
  final _clientEmailController = TextEditingController();
  final _contractValueController = TextEditingController();
  final _handoverDateController = TextEditingController(text: 'Dec 2026');

  String _selectedProjectType = 'Residential Renovation';
  bool _isLoading = false;
  static const String _defaultClientPassword = r'Client@12345';

  final List<String> _projectTypes = const [
    'Residential Renovation',
    'Commercial Fit-Out',
    'New Villa Construction',
    'High-Rise Apartment',
    'Interior Framing & Finishes',
  ];

  @override
  void dispose() {
    _projectNameController.dispose();
    _jobCodeController.dispose();
    _unitAddressController.dispose();
    _clientNameController.dispose();
    _clientEmailController.dispose();
    _contractValueController.dispose();
    _handoverDateController.dispose();
    super.dispose();
  }

  Future<void> _handleCreateProject() async {
    if (!_formKey.currentState!.validate()) return;

    final User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: Builder session expired. Please sign in again.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final String clientName = _clientNameController.text.trim();
      final String clientEmail = _clientEmailController.text.trim().toLowerCase();
      final String projectName = _projectNameController.text.trim();
      final String jobCode = _jobCodeController.text.trim();
      final String location = _unitAddressController.text.trim();
      final double contractVal =
          double.tryParse(_contractValueController.text.trim()) ?? 0.0;
      final String handoverDate = _handoverDateController.text.trim();

      // 1. Automatically register client in Auth + Firestore and create Project
      final String newProjectId = await ClientProjectService.createProjectWithClient(
        clientName: clientName,
        clientEmail: clientEmail,
        clientPassword: _defaultClientPassword,
        projectName: projectName,
        jobCode: jobCode,
        projectLocation: location,
        projectType: _selectedProjectType,
        contractValue: contractVal,
        handoverDate: handoverDate,
      );

      // 2. Send email with the generated credentials
      final bool emailSent = await EmailService.sendClientOnboardingEmail(
        clientName: clientName,
        clientEmail: clientEmail,
        defaultPassword: _defaultClientPassword,
        projectName: projectName,
        jobCode: jobCode,
        siteAddress: location,
      );

      if (!mounted) return;

      if (emailSent) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Project created! Credentials sent to $clientEmail'),
            backgroundColor: AppColors.success,
            duration: const Duration(seconds: 4),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Project created, but email could not be delivered to $clientEmail.',
            ),
            backgroundColor: AppColors.warning,
            duration: const Duration(seconds: 5),
          ),
        );
      }

      Navigator.pop(context, newProjectId);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to initialize project: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Initialize New Project',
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
              _buildSectionTitle('Project Identity'),
              const SizedBox(height: 12),
              _buildTextField(
                label: 'Project Name',
                hint: 'e.g., Grand Horizon Penthouse',
                controller: _projectNameController,
                validator: (val) =>
                val == null || val.trim().isEmpty ? 'Enter project name' : null,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      label: 'Job / Contract Code',
                      hint: 'BT-90215',
                      controller: _jobCodeController,
                      validator: (val) =>
                      val == null || val.trim().isEmpty ? 'Enter job code' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildTextField(
                      label: 'Est. Handover',
                      hint: 'Dec 2026',
                      controller: _handoverDateController,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _buildTextField(
                label: 'Site Location / Address',
                hint: 'e.g., Skyline Tower, 14th Ave, Unit 402',
                controller: _unitAddressController,
                validator: (val) =>
                val == null || val.trim().isEmpty ? 'Enter address' : null,
              ),
              const SizedBox(height: 14),
              _buildDropdownField(
                label: 'Project Type',
                value: _selectedProjectType,
                items: _projectTypes,
                onChanged: (val) {
                  if (val != null) setState(() => _selectedProjectType = val);
                },
              ),
              const SizedBox(height: 24),
              _buildSectionTitle('Client Onboarding & Email Notification'),
              const SizedBox(height: 6),
              Text(
                'An account will be registered automatically and project credentials will be sent to the client.',
                style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              _buildTextField(
                label: 'Client / Owner Name',
                hint: 'e.g., Alexander Vance',
                controller: _clientNameController,
                validator: (val) =>
                val == null || val.trim().isEmpty ? 'Enter client name' : null,
              ),
              const SizedBox(height: 14),
              _buildTextField(
                label: 'Client Email Address',
                hint: 'client@example.com',
                controller: _clientEmailController,
                keyboardType: TextInputType.emailAddress,
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Enter client email';
                  }
                  final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
                  if (!emailRegex.hasMatch(val.trim())) {
                    return 'Enter a valid email address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              _buildTextField(
                label: 'Total Contract Value (\$)',
                hint: 'e.g., 250000',
                controller: _contractValueController,
                keyboardType: TextInputType.number,
                prefixText: '\$ ',
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Enter contract sum';
                  }
                  if (double.tryParse(val.trim()) == null) {
                    return 'Enter a valid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _handleCreateProject,
                  icon: _isLoading
                      ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Icon(Icons.mark_email_read_rounded, size: 18),
                  label: Text(_isLoading
                      ? 'Creating Workspace & Registering Client...'
                      : 'Launch Project & Send Access Email'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTextStyles.title.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    String? prefixText,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            prefixText: prefixText,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String value,
    required List<String> items,
    required void Function(String?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: value,
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
          onChanged: onChanged,
          decoration: const InputDecoration(
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ],
    );
  }
}