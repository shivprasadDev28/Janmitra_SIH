import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../providers/issue_provider.dart';
import '../../utils/app_theme.dart';
import '../../widgets/custom_card.dart';

class AdminDepartmentsScreen extends StatefulWidget {
  const AdminDepartmentsScreen({super.key});

  @override
  State<AdminDepartmentsScreen> createState() => _AdminDepartmentsScreenState();
}

class _AdminDepartmentsScreenState extends State<AdminDepartmentsScreen> {
  String _selectedDepartment = 'all';

  final List<Department> _departments = [
    Department(
      id: 'public_works',
      name: 'Public Works',
      icon: Icons.construction,
      color: AppTheme.primaryColor,
    ),
    Department(
      id: 'sanitation',
      name: 'Sanitation',
      icon: Icons.cleaning_services,
      color: AppTheme.successColor,
    ),
    Department(
      id: 'utilities',
      name: 'Utilities',
      icon: Icons.electrical_services,
      color: AppTheme.warningColor,
    ),
    Department(
      id: 'traffic',
      name: 'Traffic',
      icon: Icons.traffic,
      color: AppTheme.infoColor,
    ),
    Department(
      id: 'administration',
      name: 'Administration',
      icon: Icons.business,
      color: AppTheme.dangerColor,
    ),
  ];

  @override
  void initState() {
    super.initState();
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
        title: const Text('Departments'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Consumer<IssueProvider>(
        builder: (context, issueProvider, child) {
          if (issueProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final allIssues = issueProvider.allIssues;

          return Column(
            children: [
              // Department Filter
              Container(
                height: 60.h,
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _departments.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return _buildFilterChip('all', 'All', Icons.apps);
                    }
                    final department = _departments[index - 1];
                    return _buildFilterChip(
                      department.id,
                      department.name,
                      department.icon,
                    );
                  },
                ),
              ),
              
              // Department Stats
              Expanded(
                child: _selectedDepartment == 'all'
                    ? _buildAllDepartmentsView(allIssues)
                    : _buildDepartmentView(allIssues),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterChip(String id, String name, IconData icon) {
    final isSelected = _selectedDepartment == id;
    
    return Container(
      margin: EdgeInsets.only(right: 8.w),
      child: FilterChip(
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedDepartment = id;
          });
        },
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16.sp,
              color: isSelected ? Colors.white : AppTheme.textSecondary,
            ),
            SizedBox(width: 4.w),
            Text(name),
          ],
        ),
        selectedColor: AppTheme.primaryColor,
        checkmarkColor: Colors.white,
        backgroundColor: Colors.white,
        side: BorderSide(
          color: isSelected ? AppTheme.primaryColor : AppTheme.borderColor,
        ),
      ),
    );
  }

  Widget _buildAllDepartmentsView(List<dynamic> allIssues) {
    return ListView.builder(
      padding: EdgeInsets.all(16.w),
      itemCount: _departments.length,
      itemBuilder: (context, index) {
        final department = _departments[index];
        final departmentIssues = _getIssuesForDepartment(allIssues, department.id);
        return _buildDepartmentCard(department, departmentIssues);
      },
    );
  }

  Widget _buildDepartmentView(List<dynamic> allIssues) {
    final selectedDept = _departments.firstWhere(
      (dept) => dept.id == _selectedDepartment,
    );
    final departmentIssues = _getIssuesForDepartment(allIssues, _selectedDepartment);
    
    return Column(
      children: [
        // Department Header
        Container(
          margin: EdgeInsets.all(16.w),
          padding: EdgeInsets.all(20.w),
          decoration: BoxDecoration(
            color: selectedDept.color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: selectedDept.color.withOpacity(0.3),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: selectedDept.color,
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Icon(
                  selectedDept.icon,
                  color: Colors.white,
                  size: 24.sp,
                ),
              ),
              SizedBox(width: 16.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedDept.name,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      '${departmentIssues.length} issues assigned',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        
        // Issues List
        Expanded(
          child: departmentIssues.isEmpty
              ? _buildEmptyState(selectedDept.name)
              : ListView.builder(
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  itemCount: departmentIssues.length,
                  itemBuilder: (context, index) {
                    final issue = departmentIssues[index];
                    return _buildIssueCard(issue);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildDepartmentCard(Department department, List<dynamic> issues) {
    final pendingCount = issues.where((issue) => issue.status == 'pending').length;
    final inProgressCount = issues.where((issue) => issue.status == 'in_progress').length;
    final resolvedCount = issues.where((issue) => issue.status == 'resolved').length;

    return CustomCard(
      margin: EdgeInsets.only(bottom: 16.h),
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedDepartment = department.id;
          });
        },
        borderRadius: BorderRadius.circular(12.r),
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
                      color: department.color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Icon(
                      department.icon,
                      color: department.color,
                      size: 20.sp,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Text(
                      department.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${issues.length} issues',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              
              SizedBox(height: 16.h),
              
              // Status breakdown
              Row(
                children: [
                  _buildStatusIndicator('Pending', pendingCount, AppTheme.warningColor),
                  SizedBox(width: 16.w),
                  _buildStatusIndicator('In Progress', inProgressCount, AppTheme.infoColor),
                  SizedBox(width: 16.w),
                  _buildStatusIndicator('Resolved', resolvedCount, AppTheme.successColor),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusIndicator(String label, int count, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8.w,
          height: 8.w,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: 4.w),
        Text(
          '$count $label',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(String departmentName) {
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
            'No issues in $departmentName',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'Issues will appear here when assigned to this department',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.textTertiary,
            ),
            textAlign: TextAlign.center,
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
                    Icons.flag,
                    size: 16.sp,
                    color: _getPriorityColor(issue.priority),
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    issue.priority?.toUpperCase() ?? 'LOW',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: _getPriorityColor(issue.priority),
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
            ],
          ),
        ),
      ),
    );
  }

  List<dynamic> _getIssuesForDepartment(List<dynamic> allIssues, String departmentId) {
    // Map categories to departments
    final categoryToDepartment = {
      'road_repair': 'public_works',
      'street_cleaning': 'sanitation',
      'water_supply': 'utilities',
      'traffic_signal': 'traffic',
      'general': 'administration',
    };
    
    return allIssues.where((issue) {
      final category = issue.category?.toLowerCase() ?? 'general';
      final mappedDepartment = categoryToDepartment[category] ?? 'administration';
      return mappedDepartment == departmentId;
    }).toList();
  }

  Color _getPriorityColor(String? priority) {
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

class Department {
  final String id;
  final String name;
  final IconData icon;
  final Color color;

  Department({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
  });
}
