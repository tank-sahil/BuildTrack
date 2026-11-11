import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../Resorce/app_images.dart';
import '../../Resorce/theme/app_colors.dart';
import '../../Resorce/theme/app_text_style.dart';
import '../Comman/login_screen.dart';
import '../Comman/change_password_page.dart';
import '../Comman/forgot_password_page.dart';
import 'create_project_page.dart';

class ContractorProfilePage extends StatefulWidget {
  const ContractorProfilePage({super.key});

  @override
  State<ContractorProfilePage> createState() => _ContractorProfilePageState();
}

class _ContractorProfilePageState extends State<ContractorProfilePage> {
  final User? _currentUser = FirebaseAuth.instance.currentUser;

  // Switch the active workspace project
  Future<void> _setActiveProject(String projectId) async {
    if (_currentUser == null) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(_currentUser.uid)
        .set({'activeProjectId': projectId}, SetOptions(merge: true));
  }

  // Project Switcher Modal Bottom Sheet
  void _showProjectSelectionSheet(BuildContext context, String currentActiveId) {
    if (_currentUser == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Active Job Sites', style: AppTextStyles.title.copyWith(fontSize: 18)),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Real-time project list from Firestore
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('projects')
                    .where('contractorId', isEqualTo: _currentUser.uid)
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text(
                          'No projects created yet.',
                          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
                        ),
                      ),
                    );
                  }

                  final docs = snapshot.data!.docs;

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const Divider(color: AppColors.border),
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final data = doc.data() as Map<String, dynamic>;
                      final String docId = doc.id;
                      final String projectName = data['projectName'] ?? 'Untitled Site';
                      final String jobCode = data['jobCode'] ?? '';
                      final String currentSprint = data['currentSprint'] ?? 'In Progress';
                      final bool isSelected = docId == currentActiveId;

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary.withValues(alpha: 0.1)
                                : AppColors.background,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.location_city_rounded,
                            color: isSelected ? AppColors.primary : AppColors.textSecondary,
                            size: 22,
                          ),
                        ),
                        title: Text(
                          jobCode.isNotEmpty ? '$projectName • $jobCode' : projectName,
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                        subtitle: Text(
                          currentSprint,
                          style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                        ),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle_rounded, color: AppColors.success)
                            : const Icon(Icons.radio_button_unchecked_rounded, color: AppColors.border),
                        onTap: () async {
                          await _setActiveProject(docId);
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Switched to $projectName')),
                            );
                          }
                        },
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 16),

              // Button to Create a New Project
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final newProjectId = await Navigator.push<String?>(
                      context,
                      MaterialPageRoute(builder: (context) => const CreateProjectPage()),
                    );
                    if (newProjectId != null && newProjectId.isNotEmpty) {
                      await _setActiveProject(newProjectId);
                    }
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Initialize New Project'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: AppColors.primary),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleSignOut() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('No active session found.')),
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(_currentUser.uid).snapshots(),
      builder: (context, userSnapshot) {
        final userData = (userSnapshot.data?.data() as Map<String, dynamic>?) ?? {};
        final String builderName = userData['name'] ?? _currentUser.displayName ?? 'Builder';
        final String builderEmail = userData['email'] ?? _currentUser.email ?? '';
        final String activeProjectId = userData['activeProjectId'] ?? '';

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text(
              'Contractor Profile',
              style: AppTextStyles.title.copyWith(fontSize: 18),
            ),
            backgroundColor: AppColors.white,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
            child: Column(
              children: [
                // Builder Info Header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.primary, width: 2),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.asset(
                          AppImages.images[AppImages.logo],
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const CircleAvatar(
                            backgroundColor: AppColors.background,
                            child: Icon(Icons.engineering_rounded, size: 40, color: AppColors.primary),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        builderName,
                        style: AppTextStyles.title.copyWith(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        builderEmail,
                        style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Registered Builder',
                              style: AppTextStyles.badge.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Verified Contractor',
                              style: AppTextStyles.badge.copyWith(
                                color: AppColors.success,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Active Site Card (Dynamically pulled from projects collection)
                _buildSectionCard(
                  title: 'Active Job Site',
                  children: [
                    if (activeProjectId.isEmpty)
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('projects')
                            .where('contractorId', isEqualTo: _currentUser.uid)
                            .limit(1)
                            .snapshots(),
                        builder: (context, fallbackSnap) {
                          if (fallbackSnap.hasData && fallbackSnap.data!.docs.isNotEmpty) {
                            final firstDoc = fallbackSnap.data!.docs.first;
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              _setActiveProject(firstDoc.id);
                            });
                          }
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.add_business_rounded, color: AppColors.primary, size: 22),
                            ),
                            title: const Text('No Active Site Selected'),
                            subtitle: const Text('Tap to choose or create a project'),
                            trailing: const Icon(Icons.swap_horiz_rounded, color: AppColors.primary),
                            onTap: () => _showProjectSelectionSheet(context, ''),
                          );
                        },
                      )
                    else
                      StreamBuilder<DocumentSnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('projects')
                            .doc(activeProjectId)
                            .snapshots(),
                        builder: (context, projectSnap) {
                          if (!projectSnap.hasData || !projectSnap.data!.exists) {
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.location_city_rounded, color: AppColors.primary),
                              title: const Text('Select a Job Site'),
                              subtitle: const Text('Tap to view your project workspaces'),
                              trailing: const Icon(Icons.swap_horiz_rounded, color: AppColors.primary),
                              onTap: () => _showProjectSelectionSheet(context, activeProjectId),
                            );
                          }

                          final pData = projectSnap.data!.data() as Map<String, dynamic>;
                          final String name = pData['projectName'] ?? 'Current Site';
                          final String location = pData['location'] ?? '';
                          final String sprint = pData['currentSprint'] ?? 'Active';

                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.location_city_rounded, color: AppColors.primary, size: 22),
                            ),
                            title: Text(
                              location.isNotEmpty ? '$name • $location' : name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              sprint,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                            ),
                            trailing: const Icon(Icons.swap_horiz_rounded, color: AppColors.primary),
                            onTap: () => _showProjectSelectionSheet(context, activeProjectId),
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                // Resource Management Links
                _buildSectionCard(
                  title: 'Crew & Resource Management',
                  children: [
                    _buildMenuRow(Icons.groups_outlined, 'Assigned Trade Subcontractors', () {}),
                    const Divider(height: 1, color: AppColors.border),
                    _buildMenuRow(Icons.inventory_2_outlined, 'Material Suppliers & Vendor Directory', () {}),
                    const Divider(height: 1, color: AppColors.border),
                    _buildMenuRow(Icons.health_and_safety_outlined, 'Site Safety Logs & Certifications', () {}),
                  ],
                ),
                const SizedBox(height: 14),

                // Security & Credentials
                _buildSectionCard(
                  title: 'Account & Security',
                  children: [
                    _buildMenuRow(Icons.lock_outline_rounded, 'Change Password', () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ChangePasswordPage()),
                      );
                    }),
                    const Divider(height: 1, color: AppColors.border),
                    _buildMenuRow(Icons.lock_reset_rounded, 'Forgot Password', () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ForgotPasswordPage()),
                      );
                    }),
                  ],
                ),
                const SizedBox(height: 24),

                // Sign Out Button
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _handleSignOut,
                    icon: const Icon(Icons.logout_rounded, color: AppColors.error, size: 18),
                    label: const Text('Sign Out Builder Account', style: TextStyle(color: AppColors.error)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.error),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionCard({required String title, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  Widget _buildMenuRow(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Icon(icon, color: AppColors.textPrimary, size: 20),
      title: Text(title, style: AppTextStyles.bodyMedium),
      trailing: const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textSecondary),
      onTap: onTap,
    );
  }
}