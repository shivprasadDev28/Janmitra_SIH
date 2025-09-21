import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:provider/provider.dart';

import '../../providers/issue_provider.dart';
import '../../providers/location_provider.dart';
import '../../models/issue_model.dart';
import '../../utils/app_theme.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  List<Marker> _markers = [];

  @override
  void initState() {
    super.initState();
    _initializeMap();
  }

  Future<void> _initializeMap() async {
    final locationProvider = context.read<LocationProvider>();
    final issueProvider = context.read<IssueProvider>();
    
    // Get current location
    final ok = await locationProvider.getCurrentLocation();
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location permission or services are required.')),
      );
    }
    
    // Fetch issues
    await issueProvider.fetchIssues();
    
    // Create markers
    _createMarkers(issueProvider.issues);
  }

  void _createMarkers(List<Issue> issues) {
    _markers = issues.map((issue) {
      return Marker(
        width: 50,
        height: 50,
        point: ll.LatLng(issue.latitude, issue.longitude),
        child: GestureDetector(
          onTap: () => _showIssueDetails(issue),
          child: Container(
            decoration: BoxDecoration(
              color: _getMarkerColor(issue.status),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white,
                width: 3,
              ),
              boxShadow: [
                BoxShadow(
                  color: _getMarkerColor(issue.status).withOpacity(0.4),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              _getMarkerIcon(issue.category),
              color: Colors.white,
              size: 24,
            ),
          ),
        ),
      );
    }).toList();
    setState(() {});
  }

  void _showIssueDetails(Issue issue) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        margin: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: AppTheme.lightSurface,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40.w,
              height: 4.h,
              margin: EdgeInsets.only(top: 12.h),
              decoration: BoxDecoration(
                color: AppTheme.textTertiary,
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(20.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 6.h,
                        ),
                        decoration: BoxDecoration(
                          color: _getMarkerColor(issue.status).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: _getMarkerColor(issue.status).withOpacity(0.3),
                          ),
                        ),
                        child: Text(
                          issue.statusDisplayText,
                          style: TextStyle(
                            color: _getMarkerColor(issue.status),
                            fontWeight: FontWeight.w600,
                            fontSize: 12.sp,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.location_on,
                        color: AppTheme.textTertiary,
                        size: 16.sp,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        '${issue.latitude.toStringAsFixed(4)}, ${issue.longitude.toStringAsFixed(4)}',
                        style: TextStyle(
                          color: AppTheme.textTertiary,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  Text(
                    issue.title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    issue.description,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 12.h),
                  Row(
                    children: [
                      Icon(
                        _getMarkerIcon(issue.category),
                        color: AppTheme.textTertiary,
                        size: 16.sp,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        issue.categoryDisplayText,
                        style: TextStyle(
                          color: AppTheme.textTertiary,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _formatTimeAgo(issue.createdAt),
                        style: TextStyle(
                          color: AppTheme.textTertiary,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16.h),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        // Navigate to issue details
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      child: const Text('View Details'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getMarkerIcon(String category) {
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

  Color _getMarkerColor(String status) {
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
        return AppTheme.primaryColor;
    }
  }

  Widget _buildLegendItem(String label, Color color) {
    return Padding(
      padding: EdgeInsets.only(bottom: 4.h),
      child: Row(
        children: [
          Container(
            width: 12.w,
            height: 12.w,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white,
                width: 1,
              ),
            ),
          ),
          SizedBox(width: 8.w),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.sp,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  void _showGPSStatusDialog(BuildContext context, Map<String, dynamic> status, LocationProvider locationProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.gps_fixed, color: AppTheme.primaryColor),
            SizedBox(width: 8.w),
            Text('GPS Status'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildStatusItem('Location Services', 
                status['locationServicesEnabled'] == true ? 'Enabled' : 'Disabled',
                status['locationServicesEnabled'] == true ? AppTheme.successColor : AppTheme.dangerColor),
              
              _buildStatusItem('Permission', 
                status['permission']?.toString() ?? 'Unknown',
                AppTheme.primaryColor),
              
              if (status['lastKnownPosition'] != null) ...[
                SizedBox(height: 8.h),
                Text('Last Known Position:', 
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.sp)),
                _buildStatusItem('Latitude', 
                  status['lastKnownPosition']['latitude']?.toStringAsFixed(6) ?? 'N/A',
                  AppTheme.textSecondary),
                _buildStatusItem('Longitude', 
                  status['lastKnownPosition']['longitude']?.toStringAsFixed(6) ?? 'N/A',
                  AppTheme.textSecondary),
                _buildStatusItem('Accuracy', 
                  '${status['lastKnownPosition']['accuracy']?.toStringAsFixed(0) ?? 'N/A'}m',
                  AppTheme.textSecondary),
                _buildStatusItem('Age', 
                  '${status['lastKnownPosition']['ageMinutes'] ?? 'N/A'} minutes ago',
                  AppTheme.textSecondary),
              ],
              
              if (status['currentPosition'] != null) ...[
                SizedBox(height: 8.h),
                Text('Current Position:', 
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.sp)),
                _buildStatusItem('Latitude', 
                  status['currentPosition']['latitude']?.toStringAsFixed(6) ?? 'N/A',
                  AppTheme.successColor),
                _buildStatusItem('Longitude', 
                  status['currentPosition']['longitude']?.toStringAsFixed(6) ?? 'N/A',
                  AppTheme.successColor),
                _buildStatusItem('Accuracy', 
                  '${status['currentPosition']['accuracy']?.toStringAsFixed(0) ?? 'N/A'}m',
                  AppTheme.successColor),
              ],
              
              if (status['currentPositionError'] != null) ...[
                SizedBox(height: 8.h),
                Text('Current Position Error:', 
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.sp, color: AppTheme.dangerColor)),
                Text(status['currentPositionError'], 
                  style: TextStyle(fontSize: 12.sp, color: AppTheme.dangerColor)),
              ],
              
              if (status['error'] != null) ...[
                SizedBox(height: 8.h),
                Text('General Error:', 
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.sp, color: AppTheme.dangerColor)),
                Text(status['error'], 
                  style: TextStyle(fontSize: 12.sp, color: AppTheme.dangerColor)),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Close'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              locationProvider.clearError();
              await locationProvider.tryGetLocation();
            },
            child: Text('Retry Location'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusItem(String label, String value, Color color) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2.h),
      child: Row(
        children: [
          SizedBox(
            width: 80.w,
            child: Text(
              '$label:',
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w500,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12.sp,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer2<LocationProvider, IssueProvider>(
        builder: (context, locationProvider, issueProvider, child) {
          if (locationProvider.isLoading || issueProvider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          // Always show map, even if location is not available
          final currentPosition = locationProvider.currentPosition;
          final centerLat = currentPosition?.latitude ?? 23.3441; // Default to Ranchi
          final centerLng = currentPosition?.longitude ?? 85.3096;

          return Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: ll.LatLng(centerLat, centerLng),
                  initialZoom: 14,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                    subdomains: const ['a', 'b', 'c'],
                    userAgentPackageName: 'com.example.civicconnect',
                  ),
                  MarkerLayer(markers: _markers),
                  // Add current location marker only if we have real location
                  if (currentPosition != null && locationProvider.locationPermissionGranted)
                    MarkerLayer(
                      markers: [
                        Marker(
                          width: 30,
                          height: 30,
                          point: ll.LatLng(centerLat, centerLng),
                          child: Container(
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.primaryColor.withOpacity(0.4),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.my_location,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              
              // Map controls
              Positioned(
                top: 50.h,
                right: 16.w,
                child: Column(
                  children: [
                    // Zoom in button
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.lightSurface,
                        borderRadius: BorderRadius.circular(12.r),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: IconButton(
                        onPressed: () {
                          _mapController.move(
                            _mapController.camera.center,
                            _mapController.camera.zoom + 1,
                          );
                        },
                        icon: Icon(
                          Icons.add,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    
                    SizedBox(height: 8.h),
                    
                    // Zoom out button
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.lightSurface,
                        borderRadius: BorderRadius.circular(12.r),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: IconButton(
                        onPressed: () {
                          _mapController.move(
                            _mapController.camera.center,
                            _mapController.camera.zoom - 1,
                          );
                        },
                        icon: Icon(
                          Icons.remove,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              
              // Center location button
              Positioned(
                bottom: 100.h,
                right: 16.w,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(12.r),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryColor.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: IconButton(
                    onPressed: () {
                      _mapController.move(
                        ll.LatLng(centerLat, centerLng),
                        16,
                      );
                    },
                    icon: Icon(
                      Icons.my_location,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              
              // Legend
              Positioned(
                bottom: 16.h,
                left: 16.w,
                child: Container(
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: AppTheme.lightSurface,
                    borderRadius: BorderRadius.circular(12.r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Status Legend',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12.sp,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      _buildLegendItem('Pending', AppTheme.accentColor),
                      _buildLegendItem('In Progress', AppTheme.secondaryColor),
                      _buildLegendItem('Resolved', AppTheme.successColor),
                      _buildLegendItem('Rejected', AppTheme.dangerColor),
                    ],
                  ),
                ),
              ),
              
              // Location status indicator
              if (locationProvider.errorMessage != null || locationProvider.isLoading)
                Positioned(
                  top: 50.h,
                  left: 16.w,
                  right: 16.w,
                  child: Container(
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      color: AppTheme.accentColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: AppTheme.accentColor.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        if (locationProvider.isLoading)
                          SizedBox(
                            width: 16.sp,
                            height: 16.sp,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.accentColor),
                            ),
                          )
                        else
                          Icon(
                            Icons.info_outline,
                            color: AppTheme.accentColor,
                            size: 16.sp,
                          ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Text(
                            locationProvider.isLoading 
                                ? 'Getting location...'
                                : locationProvider.errorMessage!,
                            style: TextStyle(
                              color: AppTheme.accentColor,
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (!locationProvider.isLoading)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed: () async {
                                  locationProvider.clearError();
                                  await locationProvider.tryGetLocation();
                                },
                                icon: Icon(
                                  Icons.refresh,
                                  color: AppTheme.accentColor,
                                  size: 16.sp,
                                ),
                              ),
                              IconButton(
                                onPressed: () async {
                                  // Show GPS status dialog
                                  final status = await locationProvider.checkGPSStatus();
                                  _showGPSStatusDialog(context, status, locationProvider);
                                },
                                icon: Icon(
                                  Icons.info,
                                  color: AppTheme.accentColor,
                                  size: 16.sp,
                                ),
                              ),
                            ],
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
}
