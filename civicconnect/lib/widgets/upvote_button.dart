import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../providers/issue_provider.dart';
import '../providers/auth_provider.dart';
import '../models/issue_model.dart';
import '../utils/app_theme.dart';

class UpvoteButton extends StatelessWidget {
  final Issue issue;
  final bool showCount;
  final double? size;

  const UpvoteButton({
    super.key,
    required this.issue,
    this.showCount = true,
    this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer2<IssueProvider, AuthProvider>(
      builder: (context, issueProvider, authProvider, child) {
        // Check if user is logged in and get user ID
        String? userId;
        if (authProvider.user != null) {
          userId = authProvider.user!.uid;
        } else if (authProvider.appUserId != null) {
          userId = authProvider.appUserId!;
        }

        final hasUpvoted = userId != null ? issue.hasUserUpvoted(userId) : false;
        final upvoteCount = issue.upvoteCount;

        return GestureDetector(
          onTap: () => _handleUpvote(context, issueProvider, authProvider),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: showCount ? 12.w : 8.w,
              vertical: 6.h,
            ),
            decoration: BoxDecoration(
              color: hasUpvoted 
                  ? AppTheme.primaryColor.withOpacity(0.1)
                  : AppTheme.backgroundSecondary,
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(
                color: hasUpvoted 
                    ? AppTheme.primaryColor
                    : AppTheme.borderColor,
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  hasUpvoted ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_up_outlined,
                  color: hasUpvoted 
                      ? AppTheme.primaryColor
                      : AppTheme.textSecondary,
                  size: size ?? 20.sp,
                ),
                if (showCount) ...[
                  SizedBox(width: 4.w),
                  Text(
                    upvoteCount.toString(),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: hasUpvoted 
                          ? AppTheme.primaryColor
                          : AppTheme.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _handleUpvote(BuildContext context, IssueProvider issueProvider, AuthProvider authProvider) {
    // Check if user is logged in (either Firebase Auth or custom auth)
    if (!authProvider.isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in to upvote issues'),
          backgroundColor: AppTheme.dangerColor,
        ),
      );
      return;
    }

    // Get user ID from either Firebase Auth or custom auth
    String userId;
    if (authProvider.user != null) {
      userId = authProvider.user!.uid;
    } else if (authProvider.appUserId != null) {
      userId = authProvider.appUserId!;
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to identify user'),
          backgroundColor: AppTheme.dangerColor,
        ),
      );
      return;
    }

    issueProvider.toggleUpvote(issue.id, userId);
  }
}

class UpvoteButtonCompact extends StatelessWidget {
  final Issue issue;
  final double? size;

  const UpvoteButtonCompact({
    super.key,
    required this.issue,
    this.size,
  });

  @override
  Widget build(BuildContext context) {
    return UpvoteButton(
      issue: issue,
      showCount: false,
      size: size,
    );
  }
}
