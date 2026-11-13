import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../Resorce/theme/app_colors.dart';
import '../../Resorce/theme/app_text_style.dart';

enum TaskStatus { pending, inProgress, completed }

class SiteTask {
  final String id;
  final String title;
  final String trade;
  final String assignedLead;
  final String dueDate;
  final TaskStatus status;

  const SiteTask({
    required this.id,
    required this.title,
    required this.trade,
    required this.assignedLead,
    required this.dueDate,
    required this.status,
  });

  factory SiteTask.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final statusStr = data['status'] ?? 'pending';

    TaskStatus parsedStatus = TaskStatus.pending;
    if (statusStr == 'completed') {
      parsedStatus = TaskStatus.completed;
    } else if (statusStr == 'inProgress') {
      parsedStatus = TaskStatus.inProgress;
    }

    return SiteTask(
      id: doc.id,
      title: data['title'] ?? 'Untitled Task',
      trade: data['trade'] ?? 'General',
      assignedLead: data['assignedLead'] ?? 'Site Lead',
      dueDate: data['dueDate'] ?? 'Scheduled',
      status: parsedStatus,
    );
  }
}

class SiteTasksPage extends StatefulWidget {
  const SiteTasksPage({super.key});

  @override
  State<SiteTasksPage> createState() => _SiteTasksPageState();
}

class _SiteTasksPageState extends State<SiteTasksPage> {
  final User? _currentUser = FirebaseAuth.instance.currentUser;

  int _selectedTradeIndex = 0;
  int _selectedStatusIndex = 0;

  final List<String> _trades = const [
    'All Trades',
    'Plumbing',
    'Electrical',
    'Framing',
    'Drywall',
  ];

  final List<String> _statusFilters = const [
    'All',
    'In Progress',
    'Pending',
    'Completed',
  ];

  Future<void> _toggleTaskStatus(String projectId, SiteTask task) async {
    final newStatus = task.status == TaskStatus.completed
        ? 'inProgress'
        : 'completed';

    try {
      await FirebaseFirestore.instance
          .collection('projects')
          .doc(projectId)
          .collection('tasks')
          .doc(task.id)
          .update({'status': newStatus});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update task: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please sign in to view site tasks.')),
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
              'Site Tasks & Trades',
              style: AppTextStyles.title.copyWith(fontSize: 18),
            ),
            backgroundColor: AppColors.white,
            elevation: 0,
            surfaceTintColor: Colors.transparent,
            actions: [
              if (activeProjectId.isNotEmpty)
                IconButton(
                  tooltip: 'Add Task',
                  icon: const Icon(Icons.add_task_rounded, color: AppColors.primary),
                  onPressed: () => _showAddTaskSheet(activeProjectId),
                ),
              const SizedBox(width: 8),
            ],
          ),
          body: activeProjectId.isEmpty
              ? _buildNoActiveProjectState()
              : _buildTasksStream(activeProjectId),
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
            const Icon(Icons.assignment_late_outlined, size: 54, color: AppColors.textSecondary),
            const SizedBox(height: 16),
            Text('No Active Site Selected', style: AppTextStyles.heading1.copyWith(fontSize: 18)),
            const SizedBox(height: 8),
            Text(
              'Select an active workspace from your profile to manage punchlists and site tasks.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTasksStream(String projectId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('projects')
          .doc(projectId)
          .collection('tasks')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Failed to load tasks: ${snapshot.error}',
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.error),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        final allTasks = docs.map((d) => SiteTask.fromFirestore(d)).toList();

        // Apply trade and status filters in-memory
        final filteredTasks = allTasks.where((task) {
          final matchesTrade = _selectedTradeIndex == 0 ||
              task.trade.toLowerCase() == _trades[_selectedTradeIndex].toLowerCase();

          bool matchesStatus = true;
          if (_selectedStatusIndex == 1) {
            matchesStatus = task.status == TaskStatus.inProgress;
          } else if (_selectedStatusIndex == 2) {
            matchesStatus = task.status == TaskStatus.pending;
          } else if (_selectedStatusIndex == 3) {
            matchesStatus = task.status == TaskStatus.completed;
          }

          return matchesTrade && matchesStatus;
        }).toList();

        return Column(
          children: [
            _buildProgressHeader(allTasks),
            _buildTradeFilters(),
            _buildStatusTabs(),
            const SizedBox(height: 8),
            Expanded(
              child: filteredTasks.isEmpty
                  ? Center(
                child: Text(
                  allTasks.isEmpty
                      ? 'No site tasks created yet'
                      : 'No tasks found for selected filters',
                  style: AppTextStyles.subtitle,
                ),
              )
                  : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: filteredTasks.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  return _buildTaskCard(projectId, filteredTasks[index]);
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildProgressHeader(List<SiteTask> allTasks) {
    final completedCount =
        allTasks.where((t) => t.status == TaskStatus.completed).length;
    final double ratio =
    allTasks.isEmpty ? 0.0 : (completedCount / allTasks.length);

    return Container(
      margin: const EdgeInsets.all(16),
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
                'Milestone Punchlist',
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              Text(
                '$completedCount of ${allTasks.length} Completed',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppColors.border,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.success),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTradeFilters() {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: _trades.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isSelected = _selectedTradeIndex == index;
          return ChoiceChip(
            label: Text(_trades[index]),
            selected: isSelected,
            onSelected: (_) => setState(() => _selectedTradeIndex = index),
            backgroundColor: AppColors.white,
            selectedColor: AppColors.primary,
            labelStyle: AppTextStyles.caption.copyWith(
              color: isSelected ? Colors.white : AppColors.textPrimary,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            ),
            side: BorderSide(
              color: isSelected ? AppColors.primary : AppColors.border,
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            showCheckmark: false,
          );
        },
      ),
    );
  }

  Widget _buildStatusTabs() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      height: 38,
      decoration: BoxDecoration(
        color: AppColors.border.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: List.generate(_statusFilters.length, (index) {
          final isSelected = _selectedStatusIndex == index;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedStatusIndex = index),
              child: Container(
                margin: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: isSelected
                      ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    )
                  ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  _statusFilters[index],
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildTaskCard(String projectId, SiteTask task) {
    final bool isDone = task.status == TaskStatus.completed;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDone ? AppColors.border : AppColors.border.withValues(alpha: 0.8),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => _toggleTaskStatus(projectId, task),
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: isDone ? AppColors.success : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isDone ? AppColors.success : AppColors.textSecondary,
                    width: 1.5,
                  ),
                ),
                child: isDone
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : null,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    decoration: isDone ? TextDecoration.lineThrough : null,
                    color: isDone ? AppColors.textSecondary : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        task.trade,
                        style: AppTextStyles.badge.copyWith(
                          color: AppColors.primary,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '•  ${task.assignedLead}',
                      style: AppTextStyles.caption.copyWith(fontSize: 11),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: isDone ? AppColors.textSecondary : AppColors.warning,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      task.dueDate,
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 11,
                        color: isDone ? AppColors.textSecondary : AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAddTaskSheet(String projectId) {
    final titleController = TextEditingController();
    final leadController = TextEditingController(text: 'Tyler M.');
    final dueController = TextEditingController(text: 'Tomorrow');
    String selectedTrade = _trades[1]; // default Plumbing
    bool isSaving = false;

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
                          'Add Site Task',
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
                        hintText: 'e.g., Mount junction box on Pillar 3B',
                        labelText: 'Task Description',
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: selectedTrade,
                      decoration: const InputDecoration(labelText: 'Trade / Crew'),
                      items: _trades
                          .where((t) => t != 'All Trades')
                          .map((trade) => DropdownMenuItem(value: trade, child: Text(trade)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) selectedTrade = val;
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: leadController,
                            decoration: const InputDecoration(
                              labelText: 'Assigned Lead',
                              hintText: 'e.g., Kevin R.',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: dueController,
                            decoration: const InputDecoration(
                              labelText: 'Due Date',
                              hintText: 'e.g., Friday',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                          final text = titleController.text.trim();
                          if (text.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter task description.'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                            return;
                          }

                          setModalState(() => isSaving = true);

                          try {
                            await FirebaseFirestore.instance
                                .collection('projects')
                                .doc(projectId)
                                .collection('tasks')
                                .add({
                              'title': text,
                              'trade': selectedTrade,
                              'assignedLead': leadController.text.trim().isEmpty
                                  ? 'Site Lead'
                                  : leadController.text.trim(),
                              'dueDate': dueController.text.trim().isEmpty
                                  ? 'Scheduled'
                                  : dueController.text.trim(),
                              'status': 'pending',
                              'createdAt': FieldValue.serverTimestamp(),
                            });

                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Site task created successfully!'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Failed to create task: $e'),
                                  backgroundColor: AppColors.error,
                                ),
                              );
                            }
                          } finally {
                            setModalState(() => isSaving = false);
                          }
                        },
                        child: isSaving
                            ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                            : const Text('Create Task'),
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