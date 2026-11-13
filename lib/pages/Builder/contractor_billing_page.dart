import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../Resorce/theme/app_colors.dart';
import '../../Resorce/theme/app_text_style.dart';

enum ContractorDrawStatus { paid, underReview, draft }

class ContractorDrawItem {
  final String id;
  final String drawId;
  final String title;
  final String phase;
  final double amount;
  final String submissionDate;
  final ContractorDrawStatus status;

  const ContractorDrawItem({
    required this.id,
    required this.drawId,
    required this.title,
    required this.phase,
    required this.amount,
    required this.submissionDate,
    required this.status,
  });

  factory ContractorDrawItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final statusStr = data['status'] ?? 'underReview';

    ContractorDrawStatus parsedStatus = ContractorDrawStatus.underReview;
    if (statusStr == 'paid') {
      parsedStatus = ContractorDrawStatus.paid;
    } else if (statusStr == 'draft') {
      parsedStatus = ContractorDrawStatus.draft;
    }

    return ContractorDrawItem(
      id: doc.id,
      drawId: data['drawId'] ?? 'DRAW',
      title: data['title'] ?? 'Milestone Draw',
      phase: data['phase'] ?? 'Active Phase',
      amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
      submissionDate: data['submissionDate'] ?? 'Recent',
      status: parsedStatus,
    );
  }
}

class ContractorBillingPage extends StatefulWidget {
  const ContractorBillingPage({super.key});

  @override
  State<ContractorBillingPage> createState() => _ContractorBillingPageState();
}

class _ContractorBillingPageState extends State<ContractorBillingPage> {
  final User? _currentUser = FirebaseAuth.instance.currentUser;

  @override
  Widget build(BuildContext context) {
    if (_currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please sign in to view billing and draw requests.')),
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
              'Draw Requests & Payouts',
              style: AppTextStyles.title.copyWith(fontSize: 18),
            ),
            backgroundColor: AppColors.white,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            actions: [
              IconButton(
                tooltip: 'Accounting Ledger',
                icon: const Icon(Icons.receipt_long_outlined, color: AppColors.textPrimary),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Exporting contractor draw ledger...'),
                      backgroundColor: AppColors.primary,
                    ),
                  );
                },
              ),
              const SizedBox(width: 8),
            ],
          ),
          floatingActionButton: activeProjectId.isEmpty
              ? null
              : FloatingActionButton.extended(
            onPressed: () => _showCreateDrawRequestSheet(activeProjectId),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_card_rounded, size: 20),
            label: Text('Request Draw', style: AppTextStyles.button.copyWith(fontSize: 14)),
          ),
          body: activeProjectId.isEmpty
              ? _buildNoActiveProjectState()
              : _buildBillingContent(activeProjectId),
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
            const Icon(Icons.account_balance_wallet_outlined, size: 54, color: AppColors.textSecondary),
            const SizedBox(height: 16),
            Text('No Active Site Selected', style: AppTextStyles.heading1.copyWith(fontSize: 18)),
            const SizedBox(height: 8),
            Text(
              'Select an active workspace from your profile to track financials and submit draw requests.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBillingContent(String projectId) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('projects').doc(projectId).snapshots(),
      builder: (context, projectSnap) {
        if (projectSnap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!projectSnap.hasData || !projectSnap.data!.exists) {
          return const Center(child: Text('Project details not found.'));
        }

        final projectData = projectSnap.data!.data() as Map<String, dynamic>;
        final String jobCode = projectData['jobCode'] ?? 'BT-00000';
        final double contractValue = (projectData['contractValue'] as num?)?.toDouble() ?? 0.0;
        final double collected = (projectData['collectedAmount'] as num?)?.toDouble() ?? 0.0;
        final double pendingDraw = (projectData['pendingDrawAmount'] as num?)?.toDouble() ?? 0.0;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildContractFinancialSummary(
                jobCode: jobCode,
                contractValue: contractValue,
                collected: collected,
                pendingDraw: pendingDraw,
              ),
              const SizedBox(height: 20),
              Text(
                'Submitted Milestone Draws',
                style: AppTextStyles.title.copyWith(fontSize: 16),
              ),
              const SizedBox(height: 12),
              _buildDrawRequestsStream(projectId),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContractFinancialSummary({
    required String jobCode,
    required double contractValue,
    required double collected,
    required double pendingDraw,
  }) {
    final double retainage = contractValue * 0.05; // Standard 5% retainage
    final double progress = contractValue > 0 ? (collected / contractValue).clamp(0.0, 1.0) : 0.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.15),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Contract Value',
                style: AppTextStyles.caption.copyWith(color: Colors.white70, fontSize: 13),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Job #$jobCode',
                  style: AppTextStyles.badge.copyWith(color: AppColors.secondary, fontSize: 10),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '\$${contractValue.toStringAsFixed(2)}',
            style: AppTextStyles.heading1.copyWith(
              color: Colors.white,
              fontSize: 28,
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.secondary),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildMetricCol('Collected', '\$${collected.toStringAsFixed(2)}', AppColors.secondary),
              ),
              Container(width: 1, height: 32, color: Colors.white24),
              const SizedBox(width: 16),
              Expanded(
                child: _buildMetricCol('Pending Review', '\$${pendingDraw.toStringAsFixed(2)}', AppColors.warning),
              ),
              Container(width: 1, height: 32, color: Colors.white24),
              const SizedBox(width: 16),
              Expanded(
                child: _buildMetricCol('Retainage (5%)', '\$${retainage.toStringAsFixed(2)}', Colors.white70),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCol(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.caption.copyWith(color: Colors.white70, fontSize: 10),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: AppTextStyles.bodyMedium.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildDrawRequestsStream(String projectId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('projects')
          .doc(projectId)
          .collection('draw_requests')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: CircularProgressIndicator(),
          ));
        }

        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Center(
              child: Column(
                children: [
                  const Icon(Icons.receipt_outlined, size: 40, color: AppColors.textSecondary),
                  const SizedBox(height: 10),
                  Text('No draw requests submitted yet', style: AppTextStyles.bodyMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Tap "+ Request Draw" below to create a milestone payout request.',
                    style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          );
        }

        final draws = docs.map((d) => ContractorDrawItem.fromFirestore(d)).toList();

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: draws.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            return _buildDrawCard(draws[index]);
          },
        );
      },
    );
  }

  Widget _buildDrawCard(ContractorDrawItem draw) {
    final bool isReview = draw.status == ContractorDrawStatus.underReview;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isReview ? AppColors.warning.withValues(alpha: 0.8) : AppColors.border,
          width: isReview ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                draw.drawId,
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              _buildDrawStatusBadge(draw.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            draw.title,
            style: AppTextStyles.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            draw.phase,
            style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
          ),
          const Divider(height: 20, color: AppColors.border),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Status Date',
                    style: AppTextStyles.caption.copyWith(fontSize: 10),
                  ),
                  Text(
                    draw.submissionDate,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              Text(
                '\$${draw.amount.toStringAsFixed(2)}',
                style: AppTextStyles.title.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDrawStatusBadge(ContractorDrawStatus status) {
    String text;
    Color color;

    switch (status) {
      case ContractorDrawStatus.paid:
        text = 'Disbursed / Paid';
        color = AppColors.success;
        break;
      case ContractorDrawStatus.underReview:
        text = 'Under Client Review';
        color = AppColors.warning;
        break;
      case ContractorDrawStatus.draft:
        text = 'Milestone In-Progress';
        color = AppColors.textSecondary;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: AppTextStyles.badge.copyWith(color: color, fontSize: 10),
      ),
    );
  }

  void _showCreateDrawRequestSheet(String projectId) {
    final titleController = TextEditingController();
    final amountController = TextEditingController();
    final phaseController = TextEditingController(text: 'Phase 3: MEP Rough-in');
    bool isSubmitting = false;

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
                        Text(
                          'Submit Milestone Draw Request',
                          style: AppTextStyles.title.copyWith(fontSize: 18),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Milestone Title',
                        hintText: 'e.g., Drywall Hanging & Mudding 100%',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: phaseController,
                      decoration: const InputDecoration(
                        labelText: 'Project Phase',
                        hintText: 'e.g., Phase 3: MEP Rough-in',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Requested Amount (\$)',
                        hintText: '35000',
                        prefixText: '\$ ',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.attach_file_rounded, color: AppColors.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Attach Inspection Sign-off PDF',
                              style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          const Icon(Icons.cloud_upload_outlined, size: 20, color: AppColors.primary),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isSubmitting
                            ? null
                            : () async {
                          final enteredTitle = titleController.text.trim();
                          final enteredAmount = double.tryParse(amountController.text.trim()) ?? 0.0;

                          if (enteredTitle.isEmpty || enteredAmount <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter a valid milestone title and amount.'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                            return;
                          }

                          setModalState(() => isSubmitting = true);

                          try {
                            final projectRef = FirebaseFirestore.instance
                                .collection('projects')
                                .doc(projectId);

                            final now = DateTime.now();
                            final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
                            final dateStr = '${months[now.month - 1]} ${now.day.toString().padLeft(2, '0')}, ${now.year}';

                            // Run as transaction or batch to keep draw and pending balance in sync
                            await FirebaseFirestore.instance.runTransaction((transaction) async {
                              final drawRef = projectRef.collection('draw_requests').doc();

                              transaction.set(drawRef, {
                                'drawId': 'DRAW-${now.millisecondsSinceEpoch.toString().substring(8)}',
                                'title': enteredTitle,
                                'phase': phaseController.text.trim().isEmpty
                                    ? 'Active Milestone'
                                    : phaseController.text.trim(),
                                'amount': enteredAmount,
                                'submissionDate': dateStr,
                                'status': 'underReview',
                                'createdAt': FieldValue.serverTimestamp(),
                              });

                              transaction.update(projectRef, {
                                'pendingDrawAmount': FieldValue.increment(enteredAmount),
                              });
                            });

                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Draw request submitted for client review!'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to submit draw request: $e'),
                                  backgroundColor: AppColors.error,
                                ),
                              );
                            }
                          } finally {
                            setModalState(() => isSubmitting = false);
                          }
                        },
                        child: isSubmitting
                            ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                            : const Text('Submit Payout Request'),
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
}