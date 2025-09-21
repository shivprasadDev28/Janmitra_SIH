import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:convert';

import '../../providers/issue_provider.dart';
import '../../models/issue_model.dart';
import '../../utils/app_theme.dart';
import '../../widgets/custom_button.dart';

class IssueDetailsScreen extends StatefulWidget {
  final String issueId;

  const IssueDetailsScreen({
    super.key,
    required this.issueId,
  });

  @override
  State<IssueDetailsScreen> createState() => _IssueDetailsScreenState();
}

class _IssueDetailsScreenState extends State<IssueDetailsScreen> {
  Issue? _issue;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadIssue();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh issue data when screen becomes active
    if (_issue != null) {
      _loadIssue();
    }
  }

  Future<void> _loadIssue() async {
    final issueProvider = context.read<IssueProvider>();
    _issue = await issueProvider.getIssueById(widget.issueId);
    
    
    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundSecondary,
        appBar: AppBar(
          title: const Text('Issue Details'),
          backgroundColor: AppTheme.backgroundPrimary,
          elevation: 0,
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_issue == null) {
      return Scaffold(
        backgroundColor: AppTheme.backgroundSecondary,
        appBar: AppBar(
          title: const Text('Issue Details'),
          backgroundColor: AppTheme.backgroundPrimary,
          elevation: 0,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64.sp,
                color: AppTheme.textTertiary,
              ),
              SizedBox(height: 16.h),
              Text(
                'Issue not found',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppTheme.textPrimary,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                'The issue you are looking for does not exist.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 24.h),
              ElevatedButton(
                onPressed: () => context.pop(),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundSecondary,
      appBar: AppBar(
        title: const Text('Issue Details'),
        backgroundColor: AppTheme.backgroundPrimary,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _loadIssue,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            // Before Photo (Reported by Citizen)
            if (_issue!.imageUrl != null) ...[
              Container(
                height: 200.h,
                width: double.infinity,
                child: CachedNetworkImage(
                  imageUrl: _issue!.imageUrl!,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    color: AppTheme.gray100,
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: AppTheme.gray100,
                    child: const Icon(
                      Icons.error_outline,
                      color: AppTheme.textTertiary,
                    ),
                  ),
                ),
              ),
            ],
            
            // After Photo (Resolution Evidence)
            Container(
              margin: EdgeInsets.only(top: 8.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: Text(
                      'Resolution Evidence',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  if (_issue!.afterImageUrl != null && _issue!.afterImageUrl!.isNotEmpty) ...[
                    Container(
                      height: 200.h,
                      width: double.infinity,
                      child: _issue!.afterImageUrl!.startsWith('data:') 
                        ? Image.memory(
                            base64Decode(_issue!.afterImageUrl!.split(',')[1]),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(
                              color: AppTheme.gray100,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: AppTheme.textTertiary,
                                  ),
                                  SizedBox(height: 8.h),
                                  Text(
                                    'Failed to load image',
                                    style: TextStyle(
                                      color: AppTheme.textTertiary,
                                      fontSize: 12.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : CachedNetworkImage(
                            imageUrl: _issue!.afterImageUrl!,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: AppTheme.gray100,
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: AppTheme.gray100,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: AppTheme.textTertiary,
                                  ),
                                  SizedBox(height: 8.h),
                                  Text(
                                    'Failed to load image',
                                    style: TextStyle(
                                      color: AppTheme.textTertiary,
                                      fontSize: 12.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                    ),
                  ] else ...[
                    Container(
                      height: 200.h,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppTheme.gray100,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: AppTheme.borderColor,
                          width: 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.camera_alt_outlined,
                            size: 48.sp,
                            color: AppTheme.textTertiary,
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            'No resolution photo yet',
                            style: TextStyle(
                              color: AppTheme.textTertiary,
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            'Government will upload after resolving',
                            style: TextStyle(
                              color: AppTheme.textTertiary,
                              fontSize: 12.sp,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            
            // Content
            Padding(
              padding: EdgeInsets.all(16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status and Priority
                  Row(
                    children: [
                      _buildStatusChip(),
                      SizedBox(width: 8.w),
                      _buildPriorityChip(),
                    ],
                  ),
                  
                  SizedBox(height: 16.h),
                  
                  // Title
                  Text(
                    _issue!.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  
                  SizedBox(height: 8.h),
                  
                  // Description
                  Text(
                    _issue!.description,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  
                  SizedBox(height: 24.h),
                  
                  // Details
                  _buildDetailsSection(),
                  
                  SizedBox(height: 24.h),
                  
                  // Actions
                  if (_issue!.isPending) _buildActionsSection(),
                ],
              ),
            ),
          ],
        ),
      ),
    ),);
  }

  Widget _buildStatusChip() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: _getStatusColor(_issue!.status).withOpacity(0.1),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: _getStatusColor(_issue!.status).withOpacity(0.3),
        ),
      ),
      child: Text(
        _issue!.statusDisplayText,
        style: TextStyle(
          fontSize: 12.sp,
          fontWeight: FontWeight.w600,
          color: _getStatusColor(_issue!.status),
        ),
      ),
    );
  }

  Widget _buildPriorityChip() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: _getPriorityColor(_issue!.priority).withOpacity(0.1),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: _getPriorityColor(_issue!.priority).withOpacity(0.3),
        ),
      ),
      child: Text(
        _issue!.priorityDisplayText,
        style: TextStyle(
          fontSize: 12.sp,
          fontWeight: FontWeight.w600,
          color: _getPriorityColor(_issue!.priority),
        ),
      ),
    );
  }

  Widget _buildDetailsSection() {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppTheme.backgroundPrimary,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        children: [
          _buildDetailRow(
            Icons.category,
            'Category',
            _issue!.categoryDisplayText,
          ),
          
          SizedBox(height: 12.h),
          
          _buildDetailRow(
            Icons.location_on,
            'Location',
            _issue!.address,
          ),
          
          SizedBox(height: 12.h),
          
          _buildDetailRow(
            Icons.access_time,
            'Reported',
            _formatDateTime(_issue!.createdAt),
          ),
          
          if (_issue!.updatedAt != _issue!.createdAt) ...[
            SizedBox(height: 12.h),
            _buildDetailRow(
              Icons.update,
              'Last Updated',
              _formatDateTime(_issue!.updatedAt),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 20.sp,
          color: AppTheme.textTertiary,
        ),
        
        SizedBox(width: 12.w),
        
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.textTertiary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              
              SizedBox(height: 2.h),
              
              Text(
                value,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Actions',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        
        SizedBox(height: 12.h),
        
        Row(
          children: [
            Expanded(
              child: CustomButton(
                text: 'Share',
                onPressed: () {
                  // Implement share functionality
                },
                variant: ButtonVariant.outlined,
                icon: Icons.share,
              ),
            ),
            
            SizedBox(width: 12.w),
            
            Expanded(
              child: CustomButton(
                text: 'Edit',
                onPressed: () {
                  // Implement edit functionality
                },
                variant: ButtonVariant.outlined,
                icon: Icons.edit,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return AppTheme.warningColor;
      case 'in-progress':
        return AppTheme.primaryColor;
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
        return AppTheme.warningColor;
      case 'high':
        return AppTheme.dangerColor;
      case 'urgent':
        return const Color(0xFFDC2626);
      default:
        return AppTheme.textTertiary;
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
    } else {
      return 'Just now';
    }
  }
}
