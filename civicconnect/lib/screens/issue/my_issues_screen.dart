import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/issue_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/app_theme.dart';
import '../../widgets/issue_card.dart';

class MyIssuesScreen extends StatefulWidget {
  const MyIssuesScreen({super.key});

  @override
  State<MyIssuesScreen> createState() => _MyIssuesScreenState();
}

class _MyIssuesScreenState extends State<MyIssuesScreen> {
  @override
  void initState() {
    super.initState();
    _loadMyIssues();
  }

  Future<void> _loadMyIssues() async {
    final authProvider = context.read<AuthProvider>();
    final issueProvider = context.read<IssueProvider>();
    
    // Use user email to fetch issues
    final userEmail = authProvider.appUserId ?? authProvider.user?.email;
    
    if (userEmail != null && userEmail.isNotEmpty) {
      await issueProvider.fetchMyIssuesByEmail(userEmail);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundSecondary,
      appBar: AppBar(
        title: const Text('My Issues'),
        backgroundColor: AppTheme.backgroundPrimary,
        elevation: 0,
      ),
      body: Consumer<IssueProvider>(
        builder: (context, issueProvider, child) {
          if (issueProvider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (issueProvider.myIssues.isEmpty) {
            return _buildEmptyState(context);
          }

          return RefreshIndicator(
            onRefresh: _loadMyIssues,
            child: ListView.separated(
              padding: EdgeInsets.all(16.w),
              itemCount: issueProvider.myIssues.length,
              separatorBuilder: (context, index) => SizedBox(height: 12.h),
              itemBuilder: (context, index) {
                final issue = issueProvider.myIssues[index];
                return IssueCard(
                  issue: issue,
                  onTap: () => context.go('/home/issue/${issue.id}'),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(32.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.assignment_outlined,
              size: 64.sp,
              color: AppTheme.textTertiary,
            ),
            
            SizedBox(height: 16.h),
            
            Text(
              'No Issues Reported',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            
            SizedBox(height: 8.h),
            
            Text(
              'You haven\'t reported any civic issues yet. Start by reporting an issue in your area.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            
            SizedBox(height: 24.h),
            
            ElevatedButton.icon(
              onPressed: () => context.go('/home/report'),
              icon: const Icon(Icons.add),
              label: const Text('Report Issue'),
            ),
          ],
        ),
      ),
    );
  }
}

