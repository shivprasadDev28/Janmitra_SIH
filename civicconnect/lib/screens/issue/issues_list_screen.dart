import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../../providers/issue_provider.dart';
import '../../utils/app_theme.dart';
import '../../widgets/issue_card.dart';

class IssuesListScreen extends StatelessWidget {
  final String filter; // 'all' | 'pending' | 'in-progress' | 'resolved' | 'recent'

  const IssuesListScreen({super.key, required this.filter});

  String _title() {
    switch (filter) {
      case 'pending':
        return 'Pending Issues';
      case 'in-progress':
        return 'In Progress Issues';
      case 'resolved':
        return 'Resolved Issues';
      case 'recent':
        return 'Recent Issues';
      default:
        return 'All Issues';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundSecondary,
      appBar: AppBar(
        title: Text(_title()),
        backgroundColor: AppTheme.backgroundPrimary,
        elevation: 0,
      ),
      body: Consumer<IssueProvider>(
        builder: (context, issueProvider, child) {
          final all = issueProvider.issues;
          List issues;
          switch (filter) {
            case 'pending':
              issues = issueProvider.getIssuesByStatus('pending');
              break;
            case 'in-progress':
              issues = issueProvider.getIssuesByStatus('in-progress');
              break;
            case 'resolved':
              issues = issueProvider.getIssuesByStatus('resolved');
              break;
            case 'recent':
              issues = all.take(20).toList();
              break;
            default:
              issues = all;
          }

          if (issueProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (issues.isEmpty) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(32.w),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.assignment_outlined, size: 64.sp, color: AppTheme.textTertiary),
                    SizedBox(height: 12.h),
                    Text('No issues found', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppTheme.textPrimary)),
                    SizedBox(height: 6.h),
                    Text('Try again later or report a new issue.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.textSecondary)),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: EdgeInsets.all(16.w),
            itemCount: issues.length,
            separatorBuilder: (context, index) => SizedBox(height: 12.h),
            itemBuilder: (context, index) {
              final issue = issues[index];
              return IssueCard(
                issue: issue,
                onTap: () {},
              );
            },
          );
        },
      ),
    );
  }
}


