import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../models/issue_model.dart';
import '../../utils/app_theme.dart';
import 'upvote_button.dart';

class IssueCard extends StatelessWidget {
  final Issue issue;
  final VoidCallback? onTap;

  const IssueCard({
    super.key,
    required this.issue,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: Padding(
          padding: EdgeInsets.all(16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with status and priority
              Row(
                children: [
                  _buildStatusChip(),
                  const Spacer(),
                  if (issue.afterImageUrl != null) ...[
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: AppTheme.successColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: AppTheme.successColor.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.camera_alt,
                            size: 12.sp,
                            color: AppTheme.successColor,
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            'Resolved',
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.successColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                  ],
                  _buildPriorityChip(),
                ],
              ),
              
              SizedBox(height: 12.h),
              
              // Title
              Text(
                issue.title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              
              SizedBox(height: 8.h),
              
              // Description
              Text(
                issue.description,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textSecondary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              
              SizedBox(height: 12.h),
              
              // Image and details row
              Row(
                children: [
                  // Image
                  if (issue.imageUrl != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8.r),
                      child: CachedNetworkImage(
                        imageUrl: issue.imageUrl!,
                        width: 60.w,
                        height: 60.w,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          width: 60.w,
                          height: 60.w,
                          color: AppTheme.gray100,
                          child: const Icon(
                            Icons.image,
                            color: AppTheme.textTertiary,
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          width: 60.w,
                          height: 60.w,
                          color: AppTheme.gray100,
                          child: const Icon(
                            Icons.error_outline,
                            color: AppTheme.textTertiary,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12.w),
                  ],
                  
                  // Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Category
                        Row(
                          children: [
                            Icon(
                              _getCategoryIcon(issue.category),
                              size: 16.sp,
                              color: AppTheme.textTertiary,
                            ),
                            SizedBox(width: 4.w),
                            Text(
                              issue.categoryDisplayText,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppTheme.textTertiary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        
                        SizedBox(height: 4.h),
                        
                        // Location
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 16.sp,
                              color: AppTheme.textTertiary,
                            ),
                            SizedBox(width: 4.w),
                            Expanded(
                              child: Text(
                                issue.address,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppTheme.textTertiary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        
                        SizedBox(height: 4.h),
                        
                        // Time
                        Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 16.sp,
                              color: AppTheme.textTertiary,
                            ),
                            SizedBox(width: 4.w),
                            Text(
                              _formatTimeAgo(issue.createdAt),
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppTheme.textTertiary,
                              ),
                            ),
                          ],
                        ),
                        
                        SizedBox(height: 8.h),
                        
                        // Upvote button
                        UpvoteButton(issue: issue),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _getStatusColor(issue.status).withOpacity(0.15),
            _getStatusColor(issue.status).withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: _getStatusColor(issue.status).withOpacity(0.4),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: _getStatusColor(issue.status).withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        issue.statusDisplayText,
        style: TextStyle(
          fontSize: 12.sp,
          fontWeight: FontWeight.w600,
          color: _getStatusColor(issue.status),
        ),
      ),
    );
  }

  Widget _buildPriorityChip() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _getPriorityColor(issue.priority).withOpacity(0.15),
            _getPriorityColor(issue.priority).withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: _getPriorityColor(issue.priority).withOpacity(0.4),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: _getPriorityColor(issue.priority).withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        issue.priorityDisplayText,
        style: TextStyle(
          fontSize: 12.sp,
          fontWeight: FontWeight.w600,
          color: _getPriorityColor(issue.priority),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return AppTheme.accentColor;
      case 'in-progress':
        return AppTheme.secondaryColor;
      case 'resolved':
        return AppTheme.successColor;
      case 'rejected':
        return AppTheme.dangerColor;
      default:
        return AppTheme.textTertiary;
    }
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'low':
        return AppTheme.successColor;
      case 'medium':
        return AppTheme.accentColor;
      case 'high':
        return AppTheme.dangerColor;
      case 'urgent':
        return AppTheme.red;
      default:
        return AppTheme.textTertiary;
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'infrastructure':
        return Icons.construction;
      case 'sanitation':
        return Icons.delete_outline;
      case 'utilities':
        return Icons.electrical_services;
      case 'traffic':
        return Icons.traffic;
      case 'safety':
        return Icons.security;
      case 'environment':
        return Icons.eco;
      default:
        return Icons.help_outline;
    }
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}
