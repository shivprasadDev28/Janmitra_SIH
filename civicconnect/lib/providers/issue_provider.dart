import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';

import '../models/issue_model.dart';
import '../services/supabase_service.dart';

class IssueProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  
  List<Issue> _issues = [];
  List<Issue> _myIssues = [];
  bool _isLoading = false;
  String? _errorMessage;
  
  List<Issue> get issues => _issues;
  List<Issue> get myIssues => _myIssues;
  List<Issue> get allIssues => _issues; // Alias for admin use
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  
  // Load all issues (admin method)
  Future<void> loadAllIssues() async {
    await fetchIssues();
  }

  // Fetch all issues
  Future<void> fetchIssues() async {
    try {
      _setLoading(true);
      _clearError();
      
      final snapshot = await _firestore
          .collection('issues')
          .orderBy('createdAt', descending: true)
          .get();
      
      _issues = snapshot.docs
          .map((doc) => Issue.fromFirestore(doc))
          .toList();
      
      // Load upvote data from app_users collection
      try {
        final upvotesSnapshot = await _firestore
            .collection('app_users')
            .where('type', isEqualTo: 'upvote')
            .get();
        
        // Group upvotes by issue ID
        final Map<String, List<String>> upvotesByIssue = {};
        for (final doc in upvotesSnapshot.docs) {
          final data = doc.data();
          final issueId = data['issueId'] as String?;
          final userId = data['userId'] as String?;
          
          if (issueId != null && userId != null) {
            upvotesByIssue.putIfAbsent(issueId, () => []).add(userId);
          }
        }
        
        // Update issues with upvote data
        for (int i = 0; i < _issues.length; i++) {
          final issue = _issues[i];
          final upvotedBy = upvotesByIssue[issue.id] ?? [];
          final upvoteCount = upvotedBy.length;
          
          _issues[i] = issue.copyWith(
            upvoteCount: upvoteCount,
            upvotedBy: upvotedBy,
          );
        }
      } catch (e) {
        // If there's an error loading upvotes, keep the original data
        print('Error loading upvotes: $e');
      }
      
      // Sort issues by upvote count (highest first), then by creation date
      _issues.sort((a, b) {
        if (a.upvoteCount != b.upvoteCount) {
          return b.upvoteCount.compareTo(a.upvoteCount);
        }
        return b.createdAt.compareTo(a.createdAt);
      });
      
      notifyListeners();
    } catch (e) {
      _setError('Failed to fetch issues. Please try again.');
    } finally {
      _setLoading(false);
    }
  }
  
  // Fetch user's issues by user email
  Future<void> fetchMyIssuesByEmail(String userEmail) async {
    try {
      _setLoading(true);
      _clearError();
      
      // Use a simpler query without orderBy to avoid index requirement
      final snapshot = await _firestore
          .collection('issues')
          .where('userEmail', isEqualTo: userEmail)
          .get();
      
      _myIssues = snapshot.docs
          .map((doc) => Issue.fromFirestore(doc))
          .toList();
      
      // Sort by createdAt in memory instead of database
      _myIssues.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      notifyListeners();
    } catch (e) {
      _setError('Failed to fetch your issues. Please try again.');
    } finally {
      _setLoading(false);
    }
  }

  // Fetch user's issues (legacy method for backward compatibility)
  Future<void> fetchMyIssues(String userId) async {
    try {
      _setLoading(true);
      _clearError();
      
      final snapshot = await _firestore
          .collection('issues')
          .where('reportedBy', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();
      
      _myIssues = snapshot.docs
          .map((doc) => Issue.fromFirestore(doc))
          .toList();
      
      notifyListeners();
    } catch (e) {
      _setError('Failed to fetch your issues. Please try again.');
    } finally {
      _setLoading(false);
    }
  }
  
  // Report new issue
  Future<bool> reportIssue({
    required String title,
    required String description,
    required String category,
    required double latitude,
    required double longitude,
    required String address,
    required File? image,
    required String reportedBy,
    required String userEmail,
    String priority = 'medium',
  }) async {
    try {
      _setLoading(true);
      _clearError();
      
      String? imageUrl;
      
      // Upload image if provided
      if (image != null) {
        try {
          print('Starting image upload...');
          imageUrl = await _uploadImage(image).timeout(
            const Duration(seconds: 60), // Increased timeout to 60 seconds
            onTimeout: () {
              throw Exception('Image upload timed out after 60 seconds');
            },
          );
          print('Image upload successful: $imageUrl');
        } catch (e) {
          print('Image upload failed: $e');
          
          // Try to upload without image if image upload fails
          if (e.toString().contains('timeout') || e.toString().contains('network')) {
            print('Retrying without image due to upload failure...');
            imageUrl = null; // Continue without image
          } else {
            _setError('Failed to upload image: ${e.toString()}');
            return false;
          }
        }
      }
      
      // Create issue document
      final issueData = {
        'title': title,
        'description': description,
        'category': category,
        'latitude': latitude,
        'longitude': longitude,
        'address': address,
        'imageUrl': imageUrl,
        'reportedBy': reportedBy,
        'userEmail': userEmail,
        'priority': priority,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      
      
      print('Creating issue document...');
      final docRef = await _firestore.collection('issues').add(issueData).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Database operation timed out after 15 seconds');
        },
      );
      print('Issue document created: ${docRef.id}');
      
      // Add to local list
      final newIssue = Issue(
        id: docRef.id,
        title: title,
        description: description,
        category: category,
        latitude: latitude,
        longitude: longitude,
        address: address,
        imageUrl: imageUrl,
        reportedBy: reportedBy,
        userEmail: userEmail,
        priority: priority,
        status: 'pending',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      
      _issues.insert(0, newIssue);
      _myIssues.insert(0, newIssue);
      
      notifyListeners();
      print('Issue reported successfully');
      return true;
    } catch (e) {
      print('Error reporting issue: $e');
      _setError('Failed to report issue: ${e.toString()}');
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  // Update issue status
  Future<bool> updateIssueStatus(String issueId, String status) async {
    try {
      _setLoading(true);
      _clearError();
      
      await _firestore.collection('issues').doc(issueId).update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      // Update local lists
      _updateLocalIssue(issueId, status);
      
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Failed to update issue status. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Admin: Update issue details
  Future<bool> updateIssue(
    String issueId, {
    required String title,
    required String description,
    required String address,
    required String status,
    required String category,
    required String priority,
  }) async {
    try {
      _setLoading(true);
      _clearError();
      
      await _firestore.collection('issues').doc(issueId).update({
        'title': title,
        'description': description,
        'address': address,
        'status': status,
        'category': category,
        'priority': priority,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      // Update local lists
      _updateLocalIssueDetails(issueId, title, description, address, status, category, priority);
      
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Failed to update issue. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Admin: Delete issue
  Future<bool> deleteIssue(String issueId) async {
    try {
      _setLoading(true);
      _clearError();
      
      await _firestore.collection('issues').doc(issueId).delete();
      
      // Remove from local lists
      _removeLocalIssue(issueId);
      
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Failed to delete issue. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Admin: Upload after photo for resolved issue
  Future<bool> uploadAfterPhoto(String issueId, File afterPhoto) async {
    try {
      _setLoading(true);
      _clearError();
      
      // Upload after photo
      final afterPhotoUrl = await _uploadImage(afterPhoto);
      
      // Update issue with after photo URL
      await _firestore.collection('issues').doc(issueId).update({
        'afterImageUrl': afterPhotoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      // Update local lists
      _updateLocalIssueAfterPhoto(issueId, afterPhotoUrl);
      
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Failed to upload after photo. Please try again.');
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  // Get issue by ID
  Future<Issue?> getIssueById(String issueId) async {
    try {
      final doc = await _firestore.collection('issues').doc(issueId).get();
      
      if (doc.exists) {
        return Issue.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      _setError('Failed to fetch issue details.');
      return null;
    }
  }
  

  // Upload image to Supabase Storage (Free alternative)
  Future<String> _uploadImage(File image) async {
    try {
      print('Preparing Supabase image upload...');
      
      // Try connection test, but don't fail if it doesn't work
      try {
        final connectionOk = await SupabaseService.testConnection();
        if (connectionOk) {
          print('Supabase connection test successful');
        } else {
          print('Supabase connection test failed, but continuing with upload...');
        }
      } catch (e) {
        print('Connection test failed, but continuing with upload: $e');
      }
      
      // Try permissions test, but don't fail if it doesn't work
      try {
        final permissionsOk = await SupabaseService.testStoragePermissions();
        if (permissionsOk) {
          print('Supabase Storage permissions test successful');
        } else {
          print('Storage permissions test failed, but continuing with upload...');
        }
      } catch (e) {
        print('Permissions test failed, but continuing with upload: $e');
      }
      
      print('Attempting direct Supabase upload...');
      
      // Upload image using Supabase (direct approach)
      final imageUrl = await SupabaseService.uploadImage(image, folder: 'issues');
      
      print('Supabase upload successful: $imageUrl');
      return imageUrl;
    } catch (e) {
      print('Supabase image upload error: $e');
      
      // Provide more specific error messages
      if (e.toString().contains('bucket-not-found')) {
        throw Exception('Supabase Storage bucket not found. Please create the "issue-images" bucket in your Supabase dashboard.');
      } else if (e.toString().contains('permission-denied')) {
        throw Exception('Permission denied. Please check your Supabase Storage policies.');
      } else if (e.toString().contains('network')) {
        throw Exception('Network error. Please check your internet connection.');
      } else if (e.toString().contains('storage')) {
        throw Exception('Supabase Storage error. Please check your internet connection.');
      } else {
        throw Exception('Failed to upload image to Supabase: ${e.toString()}');
      }
    }
  }
  
  // Update issue in local lists
  void _updateLocalIssue(String issueId, String status) {
    // Update in all issues list
    final issueIndex = _issues.indexWhere((issue) => issue.id == issueId);
    if (issueIndex != -1) {
      _issues[issueIndex] = _issues[issueIndex].copyWith(
        status: status,
        updatedAt: DateTime.now(),
      );
    }
    
    // Update in my issues list
    final myIssueIndex = _myIssues.indexWhere((issue) => issue.id == issueId);
    if (myIssueIndex != -1) {
      _myIssues[myIssueIndex] = _myIssues[myIssueIndex].copyWith(
        status: status,
        updatedAt: DateTime.now(),
      );
    }
  }

  // Update issue details in local lists
  void _updateLocalIssueDetails(
    String issueId,
    String title,
    String description,
    String address,
    String status,
    String category,
    String priority,
  ) {
    // Update in all issues list
    final issueIndex = _issues.indexWhere((issue) => issue.id == issueId);
    if (issueIndex != -1) {
      _issues[issueIndex] = _issues[issueIndex].copyWith(
        title: title,
        description: description,
        address: address,
        status: status,
        category: category,
        priority: priority,
        updatedAt: DateTime.now(),
      );
    }
    
    // Update in my issues list
    final myIssueIndex = _myIssues.indexWhere((issue) => issue.id == issueId);
    if (myIssueIndex != -1) {
      _myIssues[myIssueIndex] = _myIssues[myIssueIndex].copyWith(
        title: title,
        description: description,
        address: address,
        status: status,
        category: category,
        priority: priority,
        updatedAt: DateTime.now(),
      );
    }
  }

  // Remove issue from local lists
  void _removeLocalIssue(String issueId) {
    // Remove from all issues list
    _issues.removeWhere((issue) => issue.id == issueId);
    
    // Remove from my issues list
    _myIssues.removeWhere((issue) => issue.id == issueId);
  }

  // Update after photo in local lists
  void _updateLocalIssueAfterPhoto(String issueId, String afterPhotoUrl) {
    // Update in all issues list
    final issueIndex = _issues.indexWhere((issue) => issue.id == issueId);
    if (issueIndex != -1) {
      _issues[issueIndex] = _issues[issueIndex].copyWith(
        afterImageUrl: afterPhotoUrl,
        updatedAt: DateTime.now(),
      );
    }
    
    // Update in my issues list
    final myIssueIndex = _myIssues.indexWhere((issue) => issue.id == issueId);
    if (myIssueIndex != -1) {
      _myIssues[myIssueIndex] = _myIssues[myIssueIndex].copyWith(
        afterImageUrl: afterPhotoUrl,
        updatedAt: DateTime.now(),
      );
    }
  }
  
  // Filter issues by status
  List<Issue> getIssuesByStatus(String status) {
    return _issues.where((issue) => issue.status == status).toList();
  }
  
  // Filter issues by category
  List<Issue> getIssuesByCategory(String category) {
    return _issues.where((issue) => issue.category == category).toList();
  }
  
  // Get issues by priority
  List<Issue> getIssuesByPriority(String priority) {
    return _issues.where((issue) => issue.priority == priority).toList();
  }
  
  // Search issues
  List<Issue> searchIssues(String query) {
    if (query.isEmpty) return _issues;
    
    return _issues.where((issue) {
      return issue.title.toLowerCase().contains(query.toLowerCase()) ||
             issue.description.toLowerCase().contains(query.toLowerCase()) ||
             issue.address.toLowerCase().contains(query.toLowerCase());
    }).toList();
  }
  
  // Get statistics
  Map<String, int> getStatistics() {
    final total = _issues.length;
    final pending = _issues.where((issue) => issue.status == 'pending').length;
    final inProgress = _issues.where((issue) => issue.status == 'in-progress').length;
    final resolved = _issues.where((issue) => issue.status == 'resolved').length;
    
    return {
      'total': total,
      'pending': pending,
      'inProgress': inProgress,
      'resolved': resolved,
    };
  }
  
  // Upvote an issue (using app_users collection for upvotes)
  Future<void> upvoteIssue(String issueId, String userId) async {
    try {
      _setLoading(true);
      _clearError();
      
      // Check if user has already upvoted by checking app_users collection
      final upvoteQuery = await _firestore
          .collection('app_users')
          .where('type', isEqualTo: 'upvote')
          .where('issueId', isEqualTo: issueId)
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();
      
      if (upvoteQuery.docs.isNotEmpty) {
        _setError('You have already upvoted this issue');
        return;
      }
      
      // Add upvote to app_users collection
      await _firestore.collection('app_users').add({
        'type': 'upvote',
        'issueId': issueId,
        'userId': userId,
        'upvotedAt': Timestamp.fromDate(DateTime.now()),
      });
      
      // Update local state by incrementing count and adding user
      final currentIssue = _issues.firstWhere((issue) => issue.id == issueId);
      final newUpvoteCount = currentIssue.upvoteCount + 1;
      final newUpvotedBy = List<String>.from(currentIssue.upvotedBy)..add(userId);
      
      _updateLocalIssueUpvote(issueId, newUpvoteCount, newUpvotedBy);
      
      notifyListeners();
    } catch (e) {
      _setError('Failed to upvote issue: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }
  
  // Remove upvote from an issue (using app_users collection for upvotes)
  Future<void> removeUpvote(String issueId, String userId) async {
    try {
      _setLoading(true);
      _clearError();
      
      // Find the upvote document in app_users collection
      final upvoteQuery = await _firestore
          .collection('app_users')
          .where('type', isEqualTo: 'upvote')
          .where('issueId', isEqualTo: issueId)
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();
      
      if (upvoteQuery.docs.isEmpty) {
        _setError('You have not upvoted this issue');
        return;
      }
      
      // Remove upvote from app_users collection
      await _firestore.collection('app_users').doc(upvoteQuery.docs.first.id).delete();
      
      // Update local state by decrementing count and removing user
      final currentIssue = _issues.firstWhere((issue) => issue.id == issueId);
      final newUpvoteCount = currentIssue.upvoteCount - 1;
      final newUpvotedBy = List<String>.from(currentIssue.upvotedBy)..remove(userId);
      
      _updateLocalIssueUpvote(issueId, newUpvoteCount, newUpvotedBy);
      
      notifyListeners();
    } catch (e) {
      _setError('Failed to remove upvote: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }
  
  // Toggle upvote (upvote if not upvoted, remove if already upvoted)
  Future<void> toggleUpvote(String issueId, String userId) async {
    try {
      _setLoading(true);
      _clearError();
      
      // Get the current issue
      final issueDoc = await _firestore.collection('issues').doc(issueId).get();
      if (!issueDoc.exists) {
        _setError('Issue not found');
        return;
      }
      
      final issue = Issue.fromFirestore(issueDoc);
      
      if (issue.hasUserUpvoted(userId)) {
        await removeUpvote(issueId, userId);
      } else {
        await upvoteIssue(issueId, userId);
      }
    } catch (e) {
      _setError('Failed to toggle upvote: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }
  
  // Update local issue upvote data
  void _updateLocalIssueUpvote(String issueId, int newUpvoteCount, List<String> newUpvotedBy) {
    // Update in main issues list
    final issueIndex = _issues.indexWhere((issue) => issue.id == issueId);
    if (issueIndex != -1) {
      _issues[issueIndex] = _issues[issueIndex].copyWith(
        upvoteCount: newUpvoteCount,
        upvotedBy: newUpvotedBy,
      );
    }
    
    // Update in my issues list
    final myIssueIndex = _myIssues.indexWhere((issue) => issue.id == issueId);
    if (myIssueIndex != -1) {
      _myIssues[myIssueIndex] = _myIssues[myIssueIndex].copyWith(
        upvoteCount: newUpvoteCount,
        upvotedBy: newUpvotedBy,
      );
    }
    
    // Re-sort issues by upvote count (highest first), then by creation date
    _issues.sort((a, b) {
      if (a.upvoteCount != b.upvoteCount) {
        return b.upvoteCount.compareTo(a.upvoteCount);
      }
      return b.createdAt.compareTo(a.createdAt);
    });
    
    // Re-sort my issues as well
    _myIssues.sort((a, b) {
      if (a.upvoteCount != b.upvoteCount) {
        return b.upvoteCount.compareTo(a.upvoteCount);
      }
      return b.createdAt.compareTo(a.createdAt);
    });
  }

  // Helper methods
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
  
  void _setError(String error) {
    _errorMessage = error;
    notifyListeners();
  }
  
  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
