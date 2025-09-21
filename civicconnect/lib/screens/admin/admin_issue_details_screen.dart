import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';

import '../../providers/issue_provider.dart';
import '../../models/issue_model.dart';
import '../../utils/app_theme.dart';
import '../../widgets/custom_card.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class AdminIssueDetailsScreen extends StatefulWidget {
  final String issueId;

  const AdminIssueDetailsScreen({
    super.key,
    required this.issueId,
  });

  @override
  State<AdminIssueDetailsScreen> createState() => _AdminIssueDetailsScreenState();
}

class _AdminIssueDetailsScreenState extends State<AdminIssueDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _addressController = TextEditingController();
  
  String _selectedStatus = 'pending';
  String _selectedCategory = 'infrastructure';
  String _selectedPriority = 'medium';
  
  bool _isEditing = false;
  bool _isLoading = false;
  bool _isUploading = false;
  
  Issue? _currentIssue;
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadIssueDetails();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _validateDropdownValues() {
    // Valid status values
    const validStatuses = ['pending', 'in-progress', 'resolved'];
    if (!validStatuses.contains(_selectedStatus)) {
      _selectedStatus = 'pending';
    }
    
    // Valid category values
    const validCategories = ['infrastructure', 'sanitation', 'utilities', 'traffic', 'safety', 'environment'];
    if (!validCategories.contains(_selectedCategory)) {
      _selectedCategory = 'infrastructure';
    }
    
    // Valid priority values
    const validPriorities = ['low', 'medium', 'high', 'urgent'];
    if (!validPriorities.contains(_selectedPriority)) {
      _selectedPriority = 'medium';
    }
  }

  Future<void> _loadIssueDetails() async {
    try {
      print('🔍 Loading issue with ID: ${widget.issueId}');
      
      // Directly fetch from Firestore
      final doc = await FirebaseFirestore.instance
          .collection('issues')
          .doc(widget.issueId)
          .get();
      
      if (doc.exists && mounted) {
        final issue = Issue.fromFirestore(doc);
        print('✅ Found issue: ${issue.title}');
        
        setState(() {
          _currentIssue = issue;
          _titleController.text = issue.title;
          _descriptionController.text = issue.description;
          _addressController.text = issue.address;
          _selectedStatus = issue.status;
          _selectedCategory = issue.category;
          _selectedPriority = issue.priority;
        });
        
        // Validate dropdown values and set defaults if invalid
        _validateDropdownValues();
        
        // Debug logging for after photo
        print('🔍 After photo URL: ${issue.afterImageUrl}');
        print('🔍 After photo exists: ${issue.afterImageUrl != null && issue.afterImageUrl!.isNotEmpty}');
      } else if (mounted) {
        print('❌ Issue not found in Firestore');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Issue not found'),
            backgroundColor: AppTheme.dangerColor,
          ),
        );
      }
    } catch (e) {
      print('❌ Error loading issue details: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load issue details: $e'),
            backgroundColor: AppTheme.dangerColor,
          ),
        );
      }
    }
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final issueProvider = context.read<IssueProvider>();
      await issueProvider.updateIssue(
        widget.issueId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        address: _addressController.text.trim(),
        status: _selectedStatus,
        category: _selectedCategory,
        priority: _selectedPriority,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Issue updated successfully'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        setState(() {
          _isEditing = false;
        });
        
        // Force refresh statistics to update home screen
        issueProvider.refreshStatistics();
        
        // Also refresh all issues to ensure admin home screen gets updated data
        await issueProvider.loadAllIssues();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update issue: $e'),
            backgroundColor: AppTheme.dangerColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _uploadAfterPhoto() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 1920,
        maxHeight: 1080,
      );

      if (image != null) {
        setState(() {
          _isUploading = true;
        });

        final issueProvider = context.read<IssueProvider>();
        await issueProvider.uploadAfterPhoto(widget.issueId, File(image.path));

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('After photo uploaded successfully!'),
              backgroundColor: AppTheme.successColor,
            ),
          );
          // Reload issue details to show the new after photo
          await _loadIssueDetails();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to upload after photo: $e'),
            backgroundColor: AppTheme.dangerColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  Future<void> _deleteIssue() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Issue'),
        content: const Text('Are you sure you want to delete this issue? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.dangerColor),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() {
        _isLoading = true;
      });

      try {
        final issueProvider = context.read<IssueProvider>();
        await issueProvider.deleteIssue(widget.issueId);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Issue deleted successfully'),
              backgroundColor: AppTheme.successColor,
            ),
          );
          context.go('/admin/home');
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete issue: $e'),
              backgroundColor: AppTheme.dangerColor,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundSecondary,
      appBar: AppBar(
        title: const Text('Issue Details'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                setState(() {
                  _isEditing = true;
                });
              },
            ),
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                setState(() {
                  _isEditing = false;
                });
                _loadIssueDetails(); // Reset to original values
              },
            ),
        ],
      ),
      body: _currentIssue == null
          ? const Center(child: CircularProgressIndicator())
          : _buildIssueContent(),
    );
  }

  Widget _buildIssueContent() {
    final issue = _currentIssue!;
    
    return SingleChildScrollView(
      padding: EdgeInsets.all(16.w),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Issue Header
            _buildIssueHeader(issue),
            
            SizedBox(height: 24.h),
            
            // Issue Details Form
            _buildIssueForm(),
            
            SizedBox(height: 24.h),
            
            // Action Buttons
            _buildActionButtons(),
            
            SizedBox(height: 24.h),
            
            // Issue Images
            _buildIssueImages(issue),
            
            SizedBox(height: 24.h),
            
            // Issue Metadata
            _buildIssueMetadata(issue),
          ],
        ),
      ),
    );
  }

  Widget _buildIssueHeader(dynamic issue) {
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
      child: Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    issue.title ?? 'Untitled Issue',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(
                      color: statusColor.withOpacity(0.3),
                    ),
                  ),
                  child: Text(
                    issue.status?.toUpperCase() ?? 'UNKNOWN',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Text(
              issue.address ?? 'No address provided',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
            SizedBox(height: 12.h),
            Row(
              children: [
                Icon(Icons.category_outlined, color: AppTheme.textTertiary, size: 18.sp),
                SizedBox(width: 8.w),
                Text(
                  issue.category != null ? '${issue.category![0].toUpperCase()}${issue.category!.substring(1)}' : 'General',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textPrimary,
                  ),
                ),
                SizedBox(width: 16.w),
                Icon(_getPriorityIcon(issue.priority), color: _getPriorityColor(issue.priority), size: 18.sp),
                SizedBox(width: 8.w),
                Text(
                  issue.priority != null ? '${issue.priority![0].toUpperCase()}${issue.priority!.substring(1)}' : 'Low',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIssueForm() {
    return CustomCard(
      child: Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Issue Details',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 16.h),
            CustomTextField(
              controller: _titleController,
              label: 'Title',
              hintText: 'Enter issue title',
              readOnly: !_isEditing,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Title cannot be empty';
                }
                return null;
              },
            ),
            SizedBox(height: 16.h),
            CustomTextField(
              controller: _descriptionController,
              label: 'Description',
              hintText: 'Enter issue description',
              maxLines: 5,
              readOnly: !_isEditing,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Description cannot be empty';
                }
                return null;
              },
            ),
            SizedBox(height: 16.h),
            CustomTextField(
              controller: _addressController,
              label: 'Address',
              hintText: 'Enter issue address',
              readOnly: !_isEditing,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Address cannot be empty';
                }
                return null;
              },
            ),
            SizedBox(height: 16.h),
            Text(
              'Status',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
            SizedBox(height: 8.h),
            DropdownButtonFormField<String>(
              value: _selectedStatus,
              decoration: InputDecoration(
                filled: true,
                fillColor: AppTheme.backgroundSecondary,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              ),
                      items: const [
                        DropdownMenuItem(value: 'pending', child: Text('Pending')),
                        DropdownMenuItem(value: 'in-progress', child: Text('In Progress')),
                        DropdownMenuItem(value: 'resolved', child: Text('Resolved')),
                      ],
              onChanged: _isEditing
                  ? (value) {
                      setState(() {
                        _selectedStatus = value!;
                      });
                    }
                  : null,
            ),
            SizedBox(height: 16.h),
            Text(
              'Category',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
            SizedBox(height: 8.h),
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: InputDecoration(
                filled: true,
                fillColor: AppTheme.backgroundSecondary,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              ),
              items: const [
                DropdownMenuItem(value: 'infrastructure', child: Text('Infrastructure')),
                DropdownMenuItem(value: 'sanitation', child: Text('Sanitation')),
                DropdownMenuItem(value: 'utilities', child: Text('Utilities')),
                DropdownMenuItem(value: 'traffic', child: Text('Traffic')),
                DropdownMenuItem(value: 'safety', child: Text('Safety')),
                DropdownMenuItem(value: 'environment', child: Text('Environment')),
              ],
              onChanged: _isEditing
                  ? (value) {
                      setState(() {
                        _selectedCategory = value!;
                      });
                    }
                  : null,
            ),
            SizedBox(height: 16.h),
            Text(
              'Priority',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
            SizedBox(height: 8.h),
            DropdownButtonFormField<String>(
              value: _selectedPriority,
              decoration: InputDecoration(
                filled: true,
                fillColor: AppTheme.backgroundSecondary,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              ),
              items: const [
                DropdownMenuItem(value: 'low', child: Text('Low')),
                DropdownMenuItem(value: 'medium', child: Text('Medium')),
                DropdownMenuItem(value: 'high', child: Text('High')),
                DropdownMenuItem(value: 'urgent', child: Text('Urgent')),
              ],
              onChanged: _isEditing
                  ? (value) {
                      setState(() {
                        _selectedPriority = value!;
                      });
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    if (!_isEditing) {
      return Row(
        children: [
          Expanded(
            child: CustomButton(
              text: 'Edit Issue',
              onPressed: () {
                setState(() {
                  _isEditing = true;
                });
              },
              backgroundColor: AppTheme.primaryColor,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: CustomButton(
              text: 'Delete Issue',
              onPressed: _deleteIssue,
              backgroundColor: AppTheme.dangerColor,
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: CustomButton(
            text: 'Cancel',
            onPressed: () {
              setState(() {
                _isEditing = false;
              });
              _loadIssueDetails();
            },
            backgroundColor: AppTheme.textTertiary,
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: CustomButton(
            text: 'Save Changes',
            onPressed: _isLoading ? null : _saveChanges,
            isLoading: _isLoading,
            backgroundColor: AppTheme.successColor,
          ),
        ),
      ],
    );
  }

  Widget _buildIssueImages(dynamic issue) {
    return CustomCard(
      child: Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Issue Images',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            
            SizedBox(height: 16.h),
            
            // Before Image (User uploaded)
            if (issue.imageUrl != null && issue.imageUrl!.isNotEmpty) ...[
              Text(
                'Before Photo (User Uploaded)',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 8.h),
              Container(
                height: 200.h,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8.r),
                  child: Image.network(
                    issue.imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: AppTheme.backgroundSecondary,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 48.sp,
                              color: AppTheme.dangerColor,
                            ),
                            SizedBox(height: 8.h),
                            Text(
                              'Failed to load image',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        color: AppTheme.backgroundSecondary,
                        child: Center(
                          child: CircularProgressIndicator(
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                : null,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              SizedBox(height: 16.h),
            ],
            
            // After Image (Admin uploaded)
            if (issue.afterImageUrl != null && issue.afterImageUrl!.isNotEmpty) ...[
              Text(
                'After Photo (Admin Uploaded)',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 8.h),
              Container(
                height: 200.h,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8.r),
                  child: Image.network(
                    issue.afterImageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: AppTheme.backgroundSecondary,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 48.sp,
                              color: AppTheme.dangerColor,
                            ),
                            SizedBox(height: 8.h),
                            Text(
                              'Failed to load image',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        color: AppTheme.backgroundSecondary,
                        child: Center(
                          child: CircularProgressIndicator(
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                : null,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              SizedBox(height: 16.h),
            ],
            
            // No images message
            if ((issue.imageUrl == null || issue.imageUrl!.isEmpty) && 
                (issue.afterImageUrl == null || issue.afterImageUrl!.isEmpty))
              Container(
                height: 200.h,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppTheme.backgroundSecondary,
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.image,
                      size: 48.sp,
                      color: AppTheme.textTertiary,
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      'No images available',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            
            SizedBox(height: 16.h),
            
            // Upload/Update After Photo Button (always visible)
            CustomButton(
              text: _isUploading 
                  ? 'Uploading...' 
                  : (issue.afterImageUrl != null && issue.afterImageUrl!.isNotEmpty)
                      ? 'Update After Photo'
                      : 'Upload After Photo',
              onPressed: _isUploading ? null : _uploadAfterPhoto,
              icon: Icons.camera_alt,
              isLoading: _isUploading,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIssueMetadata(dynamic issue) {
    return CustomCard(
      child: Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Issue Details',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            
            SizedBox(height: 16.h),
            
            _buildMetadataRow('Reported By', issue.reportedBy ?? 'Unknown'),
            _buildMetadataRow('Created', _formatDate(issue.createdAt)),
            _buildMetadataRow('Last Updated', _formatDate(issue.updatedAt)),
            _buildMetadataRow('Issue ID', issue.id ?? 'Unknown'),
            _buildMetadataRow('Latitude', issue.latitude?.toStringAsFixed(4) ?? 'N/A'),
            _buildMetadataRow('Longitude', issue.longitude?.toStringAsFixed(4) ?? 'N/A'),
          ],
        ),
      ),
    );
  }

  Widget _buildMetadataRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label:',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return AppTheme.warningColor;
      case 'in_progress':
        return AppTheme.infoColor;
      case 'resolved':
        return AppTheme.successColor;
      default:
        return AppTheme.textSecondary;
    }
  }

  IconData _getPriorityIcon(String priority) {
    switch (priority) {
      case 'high':
        return Icons.keyboard_double_arrow_up_rounded;
      case 'medium':
        return Icons.keyboard_arrow_up_rounded;
      case 'low':
        return Icons.keyboard_arrow_down_rounded;
      default:
        return Icons.flag_outlined;
    }
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'high':
        return AppTheme.dangerColor;
      case 'medium':
        return AppTheme.warningColor;
      case 'low':
        return AppTheme.successColor;
      default:
        return AppTheme.textTertiary;
    }
  }

  String _formatDate(dynamic timestamp) {
    try {
      DateTime date;
      if (timestamp is DateTime) {
        date = timestamp;
      } else {
        date = timestamp is DateTime ? timestamp : DateTime.now();
      }
      
      return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return 'Unknown';
    }
  }
}
