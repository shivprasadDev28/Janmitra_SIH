import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../providers/issue_provider.dart';
import '../../utils/app_theme.dart';
import '../../widgets/custom_card.dart';
import '../../widgets/upvote_button.dart';

class AdminAllIssuesScreen extends StatefulWidget {
  final String? filterStatus;
  
  const AdminAllIssuesScreen({super.key, this.filterStatus});

  @override
  State<AdminAllIssuesScreen> createState() => _AdminAllIssuesScreenState();
}

class _AdminAllIssuesScreenState extends State<AdminAllIssuesScreen> {
  String _selectedFilter = 'all';
  String _selectedSort = 'newest';

  @override
  void initState() {
    super.initState();
    // Set initial filter based on the status parameter
    if (widget.filterStatus != null) {
      _selectedFilter = widget.filterStatus!;
    }
    _loadData();
  }

  Future<void> _loadData() async {
    final issueProvider = context.read<IssueProvider>();
    await issueProvider.loadAllIssues();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundSecondary,
      appBar: AppBar(
        title: const Text('All Issues'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) {
              setState(() {
                _selectedFilter = value;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'all', child: Text('All Issues')),
              const PopupMenuItem(value: 'pending', child: Text('Pending')),
              const PopupMenuItem(value: 'in_progress', child: Text('In Progress')),
              const PopupMenuItem(value: 'resolved', child: Text('Resolved')),
            ],
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.sort),
            onSelected: (value) {
              setState(() {
                _selectedSort = value;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'newest', child: Text('Newest First')),
              const PopupMenuItem(value: 'oldest', child: Text('Oldest First')),
              const PopupMenuItem(value: 'priority', child: Text('Priority')),
            ],
          ),
        ],
      ),
      body: Consumer<IssueProvider>(
        builder: (context, issueProvider, child) {
          if (issueProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final allIssues = issueProvider.allIssues;
          final filteredIssues = _filterIssues(allIssues);
          final sortedIssues = _sortIssues(filteredIssues);

          return Column(
            children: [
              // Filter and Sort Info
              Container(
                padding: EdgeInsets.all(16.w),
                color: Colors.white,
                child: Row(
                  children: [
                    Icon(
                      Icons.filter_alt,
                      size: 16.sp,
                      color: AppTheme.textSecondary,
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      'Showing ${sortedIssues.length} issues',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      _getFilterText(_selectedFilter),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Issues List
              Expanded(
                child: sortedIssues.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: EdgeInsets.all(16.w),
                        itemCount: sortedIssues.length,
                        itemBuilder: (context, index) {
                          final issue = sortedIssues[index];
                          return _buildIssueCard(issue);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<dynamic> _filterIssues(List<dynamic> issues) {
    switch (_selectedFilter) {
      case 'pending':
        return issues.where((issue) => issue.status == 'pending').toList();
      case 'in_progress':
        return issues.where((issue) => issue.status == 'in_progress').toList();
      case 'resolved':
        return issues.where((issue) => issue.status == 'resolved').toList();
      default:
        return issues;
    }
  }

  List<dynamic> _sortIssues(List<dynamic> issues) {
    switch (_selectedSort) {
      case 'oldest':
        return issues..sort((a, b) {
          final aTime = a.createdAt is DateTime ? a.createdAt : DateTime(1970);
          final bTime = b.createdAt is DateTime ? b.createdAt : DateTime(1970);
          return aTime.compareTo(bTime);
        });
      case 'priority':
        return issues..sort((a, b) {
          final priorityOrder = {'high': 3, 'medium': 2, 'low': 1};
          final aPriority = priorityOrder[a.priority] ?? 0;
          final bPriority = priorityOrder[b.priority] ?? 0;
          return bPriority.compareTo(aPriority);
        });
      default: // newest
        return issues..sort((a, b) {
          final aTime = a.createdAt is DateTime ? a.createdAt : DateTime(1970);
          final bTime = b.createdAt is DateTime ? b.createdAt : DateTime(1970);
          return bTime.compareTo(aTime);
        });
    }
  }

  String _getFilterText(String filter) {
    switch (filter) {
      case 'pending':
        return 'Pending';
      case 'in_progress':
        return 'In Progress';
      case 'resolved':
        return 'Resolved';
      default:
        return 'All Issues';
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 64.sp,
            color: AppTheme.textTertiary,
          ),
          SizedBox(height: 16.h),
          Text(
            'No issues found',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'No issues match your current filter',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIssueCard(dynamic issue) {
    Color statusColor;
    switch (issue.status) {
      case 'pending':
        statusColor = AppTheme.warningColor;
        break;
      case 'in_progress':
        statusColor = AppTheme.infoColor;
        break;
      case 'resolved':
        statusColor = AppTheme.successColor;
        break;
      default:
        statusColor = AppTheme.textTertiary;
    }

    Color priorityColor;
    switch (issue.priority) {
      case 'high':
        priorityColor = AppTheme.dangerColor;
        break;
      case 'medium':
        priorityColor = AppTheme.warningColor;
        break;
      case 'low':
        priorityColor = AppTheme.successColor;
        break;
      default:
        priorityColor = AppTheme.textTertiary;
    }

    return CustomCard(
      margin: EdgeInsets.only(bottom: 12.h),
      child: InkWell(
        onTap: () => context.go('/admin/home/issue/${issue.id}'),
        borderRadius: BorderRadius.circular(12.r),
        child: Padding(
          padding: EdgeInsets.all(16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      issue.title ?? 'Untitled Issue',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Text(
                      issue.status?.toUpperCase() ?? 'UNKNOWN',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 10.sp,
                      ),
                    ),
                  ),
                ],
              ),
              
              SizedBox(height: 8.h),
              
              Text(
                issue.description ?? 'No description',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textSecondary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              
              SizedBox(height: 12.h),
              
              Row(
                children: [
                  Icon(
                    Icons.category,
                    size: 16.sp,
                    color: AppTheme.textTertiary,
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    issue.category ?? 'General',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.textTertiary,
                    ),
                  ),
                  
                  SizedBox(width: 16.w),
                  
                  Icon(
                    Icons.flag,
                    size: 16.sp,
                    color: priorityColor,
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    issue.priority?.toUpperCase() ?? 'LOW',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: priorityColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  
                  const Spacer(),
                  
                  Icon(
                    Icons.access_time,
                    size: 16.sp,
                    color: AppTheme.textTertiary,
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    _formatDate(issue.createdAt),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.textTertiary,
                    ),
                  ),
                ],
              ),
              
              SizedBox(height: 12.h),
              
              // Upvote button
              UpvoteButton(issue: issue),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'Unknown';
    
    try {
      DateTime date;
      if (timestamp is DateTime) {
        date = timestamp;
      } else {
        date = timestamp is DateTime ? timestamp : DateTime.now();
      }
      
      final now = DateTime.now();
      final difference = now.difference(date);
      
      if (difference.inDays > 0) {
        return '${difference.inDays}d ago';
      } else if (difference.inHours > 0) {
        return '${difference.inHours}h ago';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes}m ago';
      } else {
        return 'Just now';
      }
    } catch (e) {
      return 'Unknown';
    }
  }
}
