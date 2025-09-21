import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/issue_provider.dart';
import '../../models/issue_model.dart';
import '../../utils/app_theme.dart';
import '../../widgets/issue_card.dart';

class AllIssuesScreen extends StatefulWidget {
  const AllIssuesScreen({super.key});

  @override
  State<AllIssuesScreen> createState() => _AllIssuesScreenState();
}

class _AllIssuesScreenState extends State<AllIssuesScreen> {
  String _selectedFilter = 'all';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadIssues();
  }

  Future<void> _loadIssues() async {
    final issueProvider = context.read<IssueProvider>();
    await issueProvider.fetchIssues();
  }

  List<Issue> get _filteredIssues {
    final issueProvider = context.read<IssueProvider>();
    List<Issue> issues = issueProvider.issues;

    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      issues = issues.where((issue) {
        return issue.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               issue.description.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               issue.address.toLowerCase().contains(_searchQuery.toLowerCase());
      }).toList();
    }

    // Apply status filter
    switch (_selectedFilter) {
      case 'pending':
        return issues.where((issue) => issue.status == 'pending').toList();
      case 'in-progress':
        return issues.where((issue) => issue.status == 'in-progress').toList();
      case 'resolved':
        return issues.where((issue) => issue.status == 'resolved').toList();
      default:
        return issues;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundSecondary,
      appBar: AppBar(
        title: const Text('All Issues'),
        backgroundColor: AppTheme.backgroundPrimary,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _loadIssues,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search and Filter Section
          Container(
            padding: EdgeInsets.all(16.w),
            color: AppTheme.backgroundPrimary,
            child: Column(
              children: [
                // Search Bar
                TextField(
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search issues...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                            icon: const Icon(Icons.clear),
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: BorderSide(color: AppTheme.borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: BorderSide(color: AppTheme.borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: BorderSide(color: AppTheme.primaryColor),
                    ),
                    filled: true,
                    fillColor: AppTheme.backgroundSecondary,
                  ),
                ),
                
                SizedBox(height: 12.h),
                
                // Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('all', 'All'),
                      SizedBox(width: 8.w),
                      _buildFilterChip('pending', 'Pending'),
                      SizedBox(width: 8.w),
                      _buildFilterChip('in-progress', 'In Progress'),
                      SizedBox(width: 8.w),
                      _buildFilterChip('resolved', 'Resolved'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Issues List
          Expanded(
            child: Consumer<IssueProvider>(
              builder: (context, issueProvider, child) {
                if (issueProvider.isLoading) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final filteredIssues = _filteredIssues;

                if (filteredIssues.isEmpty) {
                  return Center(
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
                          _searchQuery.isNotEmpty
                              ? 'No issues found for "$_searchQuery"'
                              : 'No issues found',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppTheme.textTertiary,
                          ),
                        ),
                        if (_searchQuery.isNotEmpty) ...[
                          SizedBox(height: 8.h),
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                            child: const Text('Clear search'),
                          ),
                        ],
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: _loadIssues,
                  child: ListView.builder(
                    padding: EdgeInsets.all(16.w),
                    itemCount: filteredIssues.length,
                    itemBuilder: (context, index) {
                      final issue = filteredIssues[index];
                      return Padding(
                        padding: EdgeInsets.only(bottom: 12.h),
                        child: IssueCard(
                          issue: issue,
                          onTap: () => context.go('/home/issue/${issue.id}'),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final isSelected = _selectedFilter == value;
    return FilterChip(
      label: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : AppTheme.textPrimary,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = value;
        });
      },
      selectedColor: AppTheme.primaryColor,
      checkmarkColor: Colors.white,
      backgroundColor: AppTheme.backgroundSecondary,
      side: BorderSide(
        color: isSelected ? AppTheme.primaryColor : AppTheme.borderColor,
        width: 1.5,
      ),
    );
  }
}
