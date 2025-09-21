import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../providers/issue_provider.dart';
import '../../utils/app_theme.dart';
import '../../widgets/custom_card.dart';
import '../../widgets/upvote_button.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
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
        title: const Text('Admin Dashboard'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              // TODO: Implement notifications
            },
          ),
        ],
      ),
      body: Consumer<IssueProvider>(
        builder: (context, issueProvider, child) {
          if (issueProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final allIssues = issueProvider.allIssues;
          final totalIssues = allIssues.length;
          final pendingIssues = allIssues.where((issue) => issue.status == 'pending').length;
          final inProgressIssues = allIssues.where((issue) => issue.status == 'in_progress').length;
          final resolvedIssues = allIssues.where((issue) => issue.status == 'resolved').length;
          final recentIssues = allIssues.take(5).toList();

          return SingleChildScrollView(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Statistics Cards
                _buildStatsSection(
                  totalIssues: totalIssues,
                  pendingIssues: pendingIssues,
                  inProgressIssues: inProgressIssues,
                  resolvedIssues: resolvedIssues,
                ),
                
                SizedBox(height: 24.h),
                
                // Recent Issues
                _buildRecentIssuesSection(recentIssues),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatsSection({
    required int totalIssues,
    required int pendingIssues,
    required int inProgressIssues,
    required int resolvedIssues,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Overview',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        
        SizedBox(height: 16.h),
        
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                title: 'Total Issues',
                value: totalIssues.toString(),
                color: AppTheme.primaryColor,
                icon: Icons.assignment,
                status: null, // No filter for total
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _buildStatCard(
                title: 'Pending',
                value: pendingIssues.toString(),
                color: AppTheme.warningColor,
                icon: Icons.pending,
                status: 'pending',
              ),
            ),
          ],
        ),
        
        SizedBox(height: 12.h),
        
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                title: 'In Progress',
                value: inProgressIssues.toString(),
                color: AppTheme.infoColor,
                icon: Icons.work,
                status: 'in_progress',
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _buildStatCard(
                title: 'Resolved',
                value: resolvedIssues.toString(),
                color: AppTheme.successColor,
                icon: Icons.check_circle,
                status: 'resolved',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
    String? status,
  }) {
    return GestureDetector(
      onTap: () {
        if (status != null) {
          // Navigate to all issues with filter
          context.go('/admin/home/all-issues?status=$status');
        } else {
          // Navigate to all issues without filter
          context.go('/admin/home/all-issues');
        }
      },
      child: CustomCard(
        child: Padding(
          padding: EdgeInsets.all(16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8.w),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Icon(
                      icon,
                      color: color,
                      size: 20.sp,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              
              SizedBox(height: 8.h),
              
              Text(
                title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentIssuesSection(List<dynamic> recentIssues) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Issues',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () => context.go('/admin/home/all-issues'),
              child: const Text('View All'),
            ),
          ],
        ),
        
        SizedBox(height: 16.h),
        
        if (recentIssues.isEmpty)
          CustomCard(
            child: Padding(
              padding: EdgeInsets.all(24.w),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.inbox_outlined,
                      size: 48.sp,
                      color: AppTheme.textTertiary,
                    ),
                    SizedBox(height: 16.h),
                    Text(
                      'No issues reported yet',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          ...recentIssues.map((issue) => _buildIssueCard(issue)),
      ],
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
