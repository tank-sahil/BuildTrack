import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../Resorce/app_images.dart';
import '../../Resorce/theme/app_colors.dart';
import '../../Resorce/theme/app_text_style.dart';
import '../../Resorce/widgets/dashboard_cards.dart';

import 'contractor_billing_page.dart';
import 'contractor_profile_page.dart';
import 'create_project_page.dart';
import 'daily_log_page.dart';
import 'documents_page.dart';
import 'site_tasks_page.dart';
import 'submit_material_page.dart';

class ContractorDashboardPage extends StatefulWidget {
  const ContractorDashboardPage({super.key});

  @override
  State<ContractorDashboardPage> createState() => _ContractorDashboardPageState();
}

class _ContractorDashboardPageState extends State<ContractorDashboardPage> {
  int _selectedNavIndex = 0;
  final User? _currentUser = FirebaseAuth.instance.currentUser;

  @override
  Widget build(BuildContext context) {
    if (_currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('No active session found.')),
      );
    }

    // 1. Listen to Builder's profile to track the currently active project ID
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser.uid)
          .snapshots(),
      builder: (context, userSnap) {
        final userData = (userSnap.data?.data() as Map<String, dynamic>?) ?? {};
        final String companyName = userData['name'] ?? _currentUser.displayName ?? 'Builder Studio';
        final String activeProjectId = userData['activeProjectId'] ?? '';

        // 2. Fetch the active project document
        return StreamBuilder<DocumentSnapshot>(
          stream: activeProjectId.isNotEmpty
              ? FirebaseFirestore.instance.collection('projects').doc(activeProjectId).snapshots()
              : null,
          builder: (context, projectSnap) {
            Map<String, dynamic>? projectData;

            if (projectSnap != null &&
                projectSnap.hasData &&
                projectSnap.data!.exists &&
                projectSnap.data!.data() != null) {
              projectData = projectSnap.data!.data() as Map<String, dynamic>;
            }

            return Scaffold(
              backgroundColor: AppColors.background,
              appBar: _selectedNavIndex == 0
                  ? _buildDynamicAppBar(companyName, projectData, activeProjectId)
                  : null,
              body: IndexedStack(
                index: _selectedNavIndex,
                children: [
                  _buildOverviewTab(activeProjectId, projectData), // Tab 0
                  const SiteTasksPage(),                           // Tab 1
                  const DailyLogPage(),                            // Tab 2
                  const ContractorBillingPage(),                   // Tab 3
                ],
              ),
              bottomNavigationBar: Container(
                decoration: const BoxDecoration(
                  border: Border(
                    top: BorderSide(color: AppColors.border, width: 1.0),
                  ),
                ),
                child: BottomNavigationBar(
                  currentIndex: _selectedNavIndex,
                  onTap: (index) => setState(() => _selectedNavIndex = index),
                  elevation: 0,
                  backgroundColor: AppColors.white,
                  type: BottomNavigationBarType.fixed,
                  selectedItemColor: AppColors.primary,
                  unselectedItemColor: AppColors.textSecondary,
                  selectedLabelStyle: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600),
                  unselectedLabelStyle: AppTextStyles.caption,
                  items: const [
                    BottomNavigationBarItem(
                      icon: Icon(Icons.space_dashboard_rounded),
                      label: 'Overview',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.assignment_outlined),
                      activeIcon: Icon(Icons.assignment_rounded),
                      label: 'Tasks',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.add_a_photo_outlined),
                      activeIcon: Icon(Icons.add_a_photo_rounded),
                      label: 'Site Log',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.payments_outlined),
                      activeIcon: Icon(Icons.payments_rounded),
                      label: 'Billing',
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

  // ==========================================
  // Dynamic App Bar
  // ==========================================
  PreferredSizeWidget _buildDynamicAppBar(
      String companyName,
      Map<String, dynamic>? projectData,
      String activeProjectId,
      ) {
    final String projectName = projectData?['projectName'] ?? 'No Project Selected';
    final String jobCode = projectData?['jobCode'] ?? '';

    return AppBar(
      backgroundColor: AppColors.white,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      title: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset(
              AppImages.images[AppImages.logo],
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.construction_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        companyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.title.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'CONTRACTOR',
                        style: AppTextStyles.badge.copyWith(
                          color: AppColors.primary,
                          fontSize: 9,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  jobCode.isNotEmpty ? '$projectName • Job #$jobCode' : projectName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.tune_rounded, color: AppColors.textPrimary),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ContractorProfilePage()),
            );
          },
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  // ==========================================
  // Tab 0: Contractor Overview
  // ==========================================
  Widget _buildOverviewTab(String activeProjectId, Map<String, dynamic>? projectData) {
    if (activeProjectId.isEmpty || projectData == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.apartment_rounded, size: 64, color: AppColors.textSecondary),
              const SizedBox(height: 16),
              Text('No Active Job Site', style: AppTextStyles.heading1.copyWith(fontSize: 20)),
              const SizedBox(height: 8),
              Text(
                'Select an existing project or initialize a new workspace to view dashboard telemetry.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CreateProjectPage()),
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Initialize New Project'),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildJobSiteBanner(projectData),
          const SizedBox(height: 16),
          _buildContractorMetricsGrid(activeProjectId, projectData),
          const SizedBox(height: 20),
          _buildQuickActionButtons(),
          const SizedBox(height: 24),
          _buildSectionHeader('Critical Site Milestones', 'View All', () {
            setState(() => _selectedNavIndex = 1); // switch to Tasks tab
          }),
          const SizedBox(height: 12),
          _buildMilestonesCard(activeProjectId),
          const SizedBox(height: 24),
          _buildSectionHeader('Active Crews On-Site', 'Crew Log', () {
            setState(() => _selectedNavIndex = 2); // switch to Logs tab
          }),
          const SizedBox(height: 12),
          _buildActiveCrewList(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildJobSiteBanner(Map<String, dynamic> projectData) {
    final String currentSprint = projectData['currentSprint'] ?? 'Site Mobilization';
    final double progress = (projectData['sprintProgress'] as num?)?.toDouble() ?? 0.15;
    final String safetyStatus = projectData['safetyStatus'] ?? 'Passed';
    final String status = projectData['status'] ?? 'active';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.15),
            offset: const Offset(0, 6),
            blurRadius: 14,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.secondary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: AppTextStyles.badge.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: safetyStatus == 'Passed' ? AppColors.success : AppColors.warning,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Site Safety: $safetyStatus',
                    style: AppTextStyles.caption.copyWith(color: Colors.white70),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Current Operational Sprint',
            style: AppTextStyles.caption.copyWith(color: Colors.white.withValues(alpha: 0.8)),
          ),
          const SizedBox(height: 4),
          Text(
            currentSprint,
            style: AppTextStyles.heading1.copyWith(
              color: Colors.white,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(AppColors.secondary),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${(progress * 100).toInt()}%',
                style: AppTextStyles.caption.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContractorMetricsGrid(String activeProjectId, Map<String, dynamic> projectData) {
    final double pendingDraw = (projectData['pendingDrawAmount'] as num?)?.toDouble() ?? 0.0;

    return Row(
      children: [
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('projects')
                .doc(activeProjectId)
                .collection('documents')
                .snapshots(),
            builder: (context, docSnap) {
              final int docCount = docSnap.data?.docs.length ?? 0;
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const DocumentsPage()),
                  );
                },
                child: MetricSummaryCard(
                  title: 'Documents',
                  value: '$docCount Files',
                  icon: Icons.folder_copy_rounded,
                  iconColor: AppColors.primary,
                  subtitle: 'Plans & Permits',
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              setState(() => _selectedNavIndex = 3); // Switch to Billing
            },
            child: MetricSummaryCard(
              title: 'Pending Draw',
              value: '\$${pendingDraw.toStringAsFixed(0)}',
              icon: Icons.hourglass_top_rounded,
              iconColor: AppColors.warning,
              subtitle: 'Awaiting client approval',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionButtons() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () {
              setState(() => _selectedNavIndex = 2); // Switch to Log tab
            },
            icon: const Icon(Icons.camera_alt_outlined, size: 18),
            label: const Text('Add Daily Log'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SubmitMaterialPage()),
              );
            },
            icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
            label: const Text('Submit Spec'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, String actionText, VoidCallback onTap) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: AppTextStyles.title.copyWith(fontSize: 16)),
        GestureDetector(
          onTap: onTap,
          child: Text(
            actionText,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMilestonesCard(String activeProjectId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('projects')
          .doc(activeProjectId)
          .collection('tasks')
          .limit(3)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.task_alt_rounded, color: AppColors.textSecondary, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No active milestones recorded yet. Add items in Tasks tab.',
                    style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          );
        }

        final docs = snapshot.data!.docs;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const Divider(height: 20, color: AppColors.border),
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final String title = data['title'] ?? 'Task';
              final String dueDate = data['dueDate'] ?? 'Scheduled';
              final String status = data['status'] ?? 'pending';

              Color tagColor = AppColors.warning;
              String tagText = 'Pending';
              if (status == 'completed') {
                tagColor = AppColors.success;
                tagText = 'Done';
              } else if (status == 'inProgress') {
                tagColor = AppColors.primary;
                tagText = 'In Progress';
              }

              return _buildTaskItem(title, dueDate, tagText, tagColor);
            },
          ),
        );
      },
    );
  }

  Widget _buildTaskItem(String title, String subtitle, String tag, Color tagColor) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: AppTextStyles.caption.copyWith(fontSize: 11),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: tagColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            tag,
            style: AppTextStyles.badge.copyWith(color: tagColor, fontSize: 10),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveCrewList() {
    final crews = [
      {'trade': 'Plumbing & Drainage', 'workers': '6 Journeymen', 'lead': 'Lead: Tyler M.'},
      {'trade': 'Electrical & Low Voltage', 'workers': '8 Electricians', 'lead': 'Lead: Kevin R.'},
      {'trade': 'Structural Steel & Framing', 'workers': '4 Carpenters', 'lead': 'Lead: Marcus W.'},
    ];

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: crews.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final crew = crews[index];
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                child: const Icon(Icons.engineering_outlined, color: AppColors.primary, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      crew['trade']!,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      crew['lead']!,
                      style: AppTextStyles.caption.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
              Text(
                crew['workers']!,
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}