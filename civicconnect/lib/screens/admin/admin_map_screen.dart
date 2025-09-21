import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../providers/issue_provider.dart';
import '../../providers/location_provider.dart';
import '../../utils/app_theme.dart';
import '../../widgets/custom_card.dart';

class AdminMapScreen extends StatefulWidget {
  const AdminMapScreen({super.key});

  @override
  State<AdminMapScreen> createState() => _AdminMapScreenState();
}

class _AdminMapScreenState extends State<AdminMapScreen> {
  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final issueProvider = context.read<IssueProvider>();
    final locationProvider = context.read<LocationProvider>();
    
    await Future.wait([
      issueProvider.loadAllIssues(),
      locationProvider.getCurrentLocation(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundSecondary,
      appBar: AppBar(
        title: const Text('Issues Map'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) {
              setState(() {
                _selectedFilter = value;
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'all', child: Text('All Issues')),
              const PopupMenuItem(value: 'pending', child: Text('Pending')),
              const PopupMenuItem(value: 'in_progress', child: Text('In Progress')),
              const PopupMenuItem(value: 'resolved', child: Text('Resolved')),
            ],
          ),
        ],
      ),
      body: Consumer2<IssueProvider, LocationProvider>(
        builder: (context, issueProvider, locationProvider, child) {
          if (issueProvider.isLoading || locationProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final allIssues = issueProvider.allIssues;
          final filteredIssues = _filterIssues(allIssues);
          final currentLocation = locationProvider.currentPosition;

          return Column(
            children: [
              // Map Container
              Expanded(
                flex: 3,
                child: Container(
                  margin: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12.r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12.r),
                    child: _buildMapView(filteredIssues, currentLocation),
                  ),
                ),
              ),
              
              // Issues List
              Expanded(
                flex: 2,
                child: Container(
                  margin: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12.r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Header
                      Container(
                        padding: EdgeInsets.all(16.w),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.05),
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(12.r),
                            topRight: Radius.circular(12.r),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.location_on,
                              color: AppTheme.primaryColor,
                              size: 20.sp,
                            ),
                            SizedBox(width: 8.w),
                            Text(
                              'Issues on Map (${filteredIssues.length})',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      // Issues List
                      Expanded(
                        child: filteredIssues.isEmpty
                            ? _buildEmptyState()
                            : ListView.builder(
                                padding: EdgeInsets.all(16.w),
                                itemCount: filteredIssues.length,
                                itemBuilder: (context, index) {
                                  final issue = filteredIssues[index];
                                  return _buildIssueCard(issue);
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<dynamic> _filterIssues(List<dynamic> issues) {
    switch (_selectedFilter) {
      case 'pending':
        return issues.where((issue) => issue.status == 'pending').toList();
      case 'in_progress':
        return issues.where((issue) => issue.status == 'in_progress').toList();
      case 'resolved':
        return issues.where((issue) => issue.status == 'resolved').toList();
      default:
        return issues;
    }
  }

  Widget _buildMapView(List<dynamic> issues, dynamic currentLocation) {
    // Default location (Ranchi, India)
    double defaultLat = 23.3441;
    double defaultLng = 85.3096;
    
    // Use current location if available
    if (currentLocation != null) {
      defaultLat = currentLocation.latitude;
      defaultLng = currentLocation.longitude;
    }
    
    return FlutterMap(
      options: MapOptions(
        initialCenter: LatLng(defaultLat, defaultLng),
        initialZoom: 12.0,
        minZoom: 5.0,
        maxZoom: 18.0,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.civicconnect',
        ),
        MarkerLayer(
          markers: [
            // Current location marker
            if (currentLocation != null)
              Marker(
                point: LatLng(currentLocation.latitude, currentLocation.longitude),
                width: 40,
                height: 40,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                  child: Icon(
                    Icons.my_location,
                    color: Colors.white,
                    size: 20.sp,
                  ),
                ),
              ),
            
            // Issue markers
            ...issues.map((issue) {
              if (issue.latitude != null && issue.longitude != null) {
                Color markerColor = AppTheme.warningColor;
                IconData markerIcon = Icons.warning;
                
                // Color based on status
                switch (issue.status) {
                  case 'pending':
                    markerColor = AppTheme.warningColor;
                    markerIcon = Icons.pending;
                    break;
                  case 'in_progress':
                    markerColor = AppTheme.infoColor;
                    markerIcon = Icons.work;
                    break;
                  case 'resolved':
                    markerColor = AppTheme.successColor;
                    markerIcon = Icons.check_circle;
                    break;
                  default:
                    markerColor = AppTheme.primaryColor;
                    markerIcon = Icons.assignment;
                }
                
                return Marker(
                  point: LatLng(issue.latitude, issue.longitude),
                  width: 30,
                  height: 30,
                  child: GestureDetector(
                    onTap: () {
                      // Navigate to issue details
                      context.go('/admin/home/issue/${issue.id}');
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: markerColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        markerIcon,
                        color: Colors.white,
                        size: 16.sp,
                      ),
                    ),
                  ),
                );
              }
              return null;
            }).where((marker) => marker != null).cast<Marker>(),
          ],
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.location_off,
            size: 48.sp,
            color: AppTheme.textTertiary,
          ),
          SizedBox(height: 16.h),
          Text(
            'No issues found',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'No issues match your current filter',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.textTertiary,
            ),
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
      margin: EdgeInsets.only(bottom: 8.h),
      child: InkWell(
        onTap: () => context.go('/admin/home/issue/${issue.id}'),
        borderRadius: BorderRadius.circular(8.r),
        child: Padding(
          padding: EdgeInsets.all(12.w),
          child: Row(
            children: [
              // Status indicator
              Container(
                width: 8.w,
                height: 8.w,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              
              SizedBox(width: 12.w),
              
              // Issue details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      issue.title ?? 'Untitled Issue',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    
                    SizedBox(height: 4.h),
                    
                    Row(
                      children: [
                        Icon(
                          Icons.category,
                          size: 12.sp,
                          color: AppTheme.textTertiary,
                        ),
                        SizedBox(width: 4.w),
                        Text(
                          issue.category ?? 'General',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.textTertiary,
                          ),
                        ),
                        
                        SizedBox(width: 12.w),
                        
                        Icon(
                          Icons.flag,
                          size: 12.sp,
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
                      ],
                    ),
                  ],
                ),
              ),
              
              // Status badge
              Container(
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  issue.status?.toUpperCase() ?? 'UNKNOWN',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 8.sp,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
}
