import 'package:cloud_firestore/cloud_firestore.dart';

class Issue {
  final String id;
  final String title;
  final String description;
  final String category;
  final double latitude;
  final double longitude;
  final String address;
  final String? imageUrl;
  final String? afterImageUrl;
  final String reportedBy;
  final String userEmail;
  final String priority;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? assignedTo;
  final String? resolution;
  final DateTime? resolvedAt;
  
  const Issue({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.address,
    this.imageUrl,
    this.afterImageUrl,
    required this.reportedBy,
    required this.userEmail,
    required this.priority,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.assignedTo,
    this.resolution,
    this.resolvedAt,
  });
  
  // Create Issue from Firestore document
  factory Issue.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return Issue(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      category: data['category'] ?? '',
      latitude: (data['latitude'] ?? 0.0).toDouble(),
      longitude: (data['longitude'] ?? 0.0).toDouble(),
      address: data['address'] ?? '',
      imageUrl: data['imageUrl'],
      afterImageUrl: data['afterImageUrl'],
      reportedBy: data['reportedBy'] ?? '',
      userEmail: data['userEmail'] ?? '',
      priority: data['priority'] ?? 'medium',
      status: data['status'] ?? 'pending',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      assignedTo: data['assignedTo'],
      resolution: data['resolution'],
      resolvedAt: (data['resolvedAt'] as Timestamp?)?.toDate(),
    );
  }
  
  // Convert Issue to Map for Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'category': category,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'imageUrl': imageUrl,
      'afterImageUrl': afterImageUrl,
      'reportedBy': reportedBy,
      'userEmail': userEmail,
      'priority': priority,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'assignedTo': assignedTo,
      'resolution': resolution,
      'resolvedAt': resolvedAt != null ? Timestamp.fromDate(resolvedAt!) : null,
    };
  }
  
  // Create a copy of Issue with updated fields
  Issue copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    double? latitude,
    double? longitude,
    String? address,
    String? imageUrl,
    String? afterImageUrl,
    String? reportedBy,
    String? userEmail,
    String? priority,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? assignedTo,
    String? resolution,
    DateTime? resolvedAt,
  }) {
    return Issue(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      imageUrl: imageUrl ?? this.imageUrl,
      afterImageUrl: afterImageUrl ?? this.afterImageUrl,
      reportedBy: reportedBy ?? this.reportedBy,
      userEmail: userEmail ?? this.userEmail,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      assignedTo: assignedTo ?? this.assignedTo,
      resolution: resolution ?? this.resolution,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }
  
  // Get status display text
  String get statusDisplayText {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'in-progress':
        return 'In Progress';
      case 'resolved':
        return 'Resolved';
      case 'rejected':
        return 'Rejected';
      default:
        return 'Unknown';
    }
  }
  
  // Get priority display text
  String get priorityDisplayText {
    switch (priority) {
      case 'low':
        return 'Low';
      case 'medium':
        return 'Medium';
      case 'high':
        return 'High';
      case 'urgent':
        return 'Urgent';
      default:
        return 'Medium';
    }
  }
  
  // Get category display text
  String get categoryDisplayText {
    switch (category) {
      case 'infrastructure':
        return 'Infrastructure';
      case 'sanitation':
        return 'Sanitation';
      case 'utilities':
        return 'Utilities';
      case 'traffic':
        return 'Traffic';
      case 'safety':
        return 'Safety';
      case 'environment':
        return 'Environment';
      default:
        return 'Other';
    }
  }
  
  // Get status color
  String get statusColor {
    switch (status) {
      case 'pending':
        return '#F59E0B'; // Orange
      case 'in-progress':
        return '#3B82F6'; // Blue
      case 'resolved':
        return '#10B981'; // Green
      case 'rejected':
        return '#EF4444'; // Red
      default:
        return '#6B7280'; // Gray
    }
  }
  
  // Get priority color
  String get priorityColor {
    switch (priority) {
      case 'low':
        return '#10B981'; // Green
      case 'medium':
        return '#F59E0B'; // Orange
      case 'high':
        return '#EF4444'; // Red
      case 'urgent':
        return '#DC2626'; // Dark Red
      default:
        return '#6B7280'; // Gray
    }
  }
  
  // Check if issue is resolved
  bool get isResolved => status == 'resolved';
  
  // Check if issue is pending
  bool get isPending => status == 'pending';
  
  // Check if issue is in progress
  bool get isInProgress => status == 'in-progress';
  
  // Get time since creation
  Duration get timeSinceCreation => DateTime.now().difference(createdAt);
  
  // Get time since last update
  Duration get timeSinceUpdate => DateTime.now().difference(updatedAt);
  
  
  @override
  String toString() {
    return 'Issue(id: $id, title: $title, status: $status, priority: $priority)';
  }
  
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Issue && other.id == id;
  }
  
  @override
  int get hashCode => id.hashCode;
}
