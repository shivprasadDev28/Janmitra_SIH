import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../../providers/issue_provider.dart';
import '../../utils/app_theme.dart';
import '../../widgets/custom_card.dart';

class AdminAnalyticsScreen extends StatefulWidget {
  const AdminAnalyticsScreen({super.key});

  @override
  State<AdminAnalyticsScreen> createState() => _AdminAnalyticsScreenState();
}

class _AdminAnalyticsScreenState extends State<AdminAnalyticsScreen> {
  String _selectedPeriod = 'week';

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
        title: const Text('Analytics'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.calendar_today),
            onSelected: (value) {
              setState(() {
                _selectedPeriod = value;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'week', child: Text('This Week')),
              const PopupMenuItem(value: 'month', child: Text('This Month')),
              const PopupMenuItem(value: 'quarter', child: Text('This Quarter')),
              const PopupMenuItem(value: 'year', child: Text('This Year')),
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
          final analytics = _calculateAnalytics(allIssues);

          return SingleChildScrollView(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Period Selector
                _buildPeriodSelector(),
                
                SizedBox(height: 24.h),
                
                // Overview Cards
                _buildOverviewCards(analytics),
                
                SizedBox(height: 24.h),
                
                // Category Distribution
                _buildCategoryChart(analytics),
                
                SizedBox(height: 24.h),
                
                // Resolution Timeline
                _buildResolutionTimeline(analytics),
                
                SizedBox(height: 24.h),
                
                // Priority Distribution
                _buildPriorityChart(analytics),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPeriodSelector() {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            Icons.analytics,
            color: AppTheme.primaryColor,
            size: 20.sp,
          ),
          SizedBox(width: 12.w),
          Text(
            'Analytics for ${_getPeriodText(_selectedPeriod)}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewCards(AnalyticsData analytics) {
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
              child: _buildOverviewCard(
                title: 'Total Issues',
                value: analytics.totalIssues.toString(),
                icon: Icons.assignment,
                color: AppTheme.primaryColor,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _buildOverviewCard(
                title: 'Resolved',
                value: analytics.resolvedIssues.toString(),
                icon: Icons.check_circle,
                color: AppTheme.successColor,
              ),
            ),
          ],
        ),
        
        SizedBox(height: 12.h),
        
        Row(
          children: [
            Expanded(
              child: _buildOverviewCard(
                title: 'Avg. Resolution',
                value: '${analytics.averageResolutionDays}d',
                icon: Icons.schedule,
                color: AppTheme.infoColor,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _buildOverviewCard(
                title: 'Response Rate',
                value: '${analytics.responseRate.toStringAsFixed(1)}%',
                icon: Icons.trending_up,
                color: AppTheme.warningColor,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOverviewCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return CustomCard(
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
    );
  }

  Widget _buildCategoryChart(AnalyticsData analytics) {
    return CustomCard(
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Issues by Category',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            
            SizedBox(height: 16.h),
            
            ...analytics.categoryDistribution.entries.map((entry) {
              final category = entry.key;
              final count = entry.value;
              final percentage = analytics.totalIssues > 0 
                  ? (count / analytics.totalIssues * 100).toStringAsFixed(1)
                  : '0.0';
              
              return _buildCategoryBar(category, count, double.parse(percentage));
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryBar(String category, int count, double percentage) {
    final colors = {
      'road_repair': AppTheme.primaryColor,
      'street_cleaning': AppTheme.successColor,
      'water_supply': AppTheme.infoColor,
      'traffic_signal': AppTheme.warningColor,
      'general': AppTheme.dangerColor,
    };
    
    final color = colors[category] ?? AppTheme.textTertiary;
    
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatCategoryName(category),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '$count ($percentage%)',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          
          SizedBox(height: 4.h),
          
          Container(
            height: 8.h,
            decoration: BoxDecoration(
              color: AppTheme.borderColor,
              borderRadius: BorderRadius.circular(4.r),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: percentage / 100,
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4.r),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResolutionTimeline(AnalyticsData analytics) {
    return CustomCard(
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Resolution Timeline',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            
            SizedBox(height: 16.h),
            
            // This is a placeholder for actual timeline chart
            Container(
              height: 200.h,
              decoration: BoxDecoration(
                color: AppTheme.backgroundSecondary,
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.timeline,
                      size: 48.sp,
                      color: AppTheme.textTertiary,
                    ),
                    SizedBox(height: 16.h),
                    Text(
                      'Timeline Chart',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      'Resolution trends over time',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriorityChart(AnalyticsData analytics) {
    return CustomCard(
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Priority Distribution',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            
            SizedBox(height: 16.h),
            
            Row(
              children: [
                Expanded(
                  child: _buildPriorityItem(
                    'High',
                    analytics.highPriorityCount,
                    AppTheme.dangerColor,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: _buildPriorityItem(
                    'Medium',
                    analytics.mediumPriorityCount,
                    AppTheme.warningColor,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: _buildPriorityItem(
                    'Low',
                    analytics.lowPriorityCount,
                    AppTheme.successColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriorityItem(String priority, int count, Color color) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(
          color: color.withOpacity(0.3),
        ),
      ),
      child: Column(
        children: [
          Text(
            count.toString(),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            priority,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  AnalyticsData _calculateAnalytics(List<dynamic> issues) {
    final totalIssues = issues.length;
    final resolvedIssues = issues.where((issue) => issue.status == 'resolved').length;
    final highPriorityCount = issues.where((issue) => issue.priority == 'high').length;
    final mediumPriorityCount = issues.where((issue) => issue.priority == 'medium').length;
    final lowPriorityCount = issues.where((issue) => issue.priority == 'low').length;
    
    // Calculate category distribution
    final categoryDistribution = <String, int>{};
    for (final issue in issues) {
      final category = issue.category ?? 'general';
      categoryDistribution[category] = (categoryDistribution[category] ?? 0) + 1;
    }
    
    // Calculate average resolution time (placeholder)
    final averageResolutionDays = resolvedIssues > 0 ? 5 : 0;
    
    // Calculate response rate (placeholder)
    final responseRate = totalIssues > 0 ? (resolvedIssues / totalIssues * 100) : 0.0;
    
    return AnalyticsData(
      totalIssues: totalIssues,
      resolvedIssues: resolvedIssues,
      highPriorityCount: highPriorityCount,
      mediumPriorityCount: mediumPriorityCount,
      lowPriorityCount: lowPriorityCount,
      categoryDistribution: categoryDistribution,
      averageResolutionDays: averageResolutionDays,
      responseRate: responseRate,
    );
  }

  String _getPeriodText(String period) {
    switch (period) {
      case 'week':
        return 'This Week';
      case 'month':
        return 'This Month';
      case 'quarter':
        return 'This Quarter';
      case 'year':
        return 'This Year';
      default:
        return 'This Week';
    }
  }

  String _formatCategoryName(String category) {
    switch (category) {
      case 'road_repair':
        return 'Road Repair';
      case 'street_cleaning':
        return 'Street Cleaning';
      case 'water_supply':
        return 'Water Supply';
      case 'traffic_signal':
        return 'Traffic Signal';
      case 'general':
        return 'General';
      default:
        return category.replaceAll('_', ' ').toUpperCase();
    }
  }
}

class AnalyticsData {
  final int totalIssues;
  final int resolvedIssues;
  final int highPriorityCount;
  final int mediumPriorityCount;
  final int lowPriorityCount;
  final Map<String, int> categoryDistribution;
  final int averageResolutionDays;
  final double responseRate;

  AnalyticsData({
    required this.totalIssues,
    required this.resolvedIssues,
    required this.highPriorityCount,
    required this.mediumPriorityCount,
    required this.lowPriorityCount,
    required this.categoryDistribution,
    required this.averageResolutionDays,
    required this.responseRate,
  });
}
