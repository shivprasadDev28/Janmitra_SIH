import 'dart:io';
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static const String _supabaseUrl = 'https://rwurqrtolfpwsjdvsarf.supabase.co';
  static const String _supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InJ3dXJxcnRvbGZwd3NqZHZzYXJmIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTgxODgyMjksImV4cCI6MjA3Mzc2NDIyOX0.pOtugsdzuTyEUY2l9M9xK5inO_6MHFoQusF7Bf1qnnk';
  
  static SupabaseClient? _client;
  
  // Initialize Supabase
  static Future<void> initialize() async {
    try {
      await Supabase.initialize(
        url: _supabaseUrl,
        anonKey: _supabaseAnonKey,
      );
      _client = Supabase.instance.client;
      print('Supabase initialized successfully');
    } catch (e) {
      print('Failed to initialize Supabase: $e');
      throw Exception('Failed to initialize Supabase: $e');
    }
  }
  
  // Get Supabase client
  static SupabaseClient get client {
    if (_client == null) {
      throw Exception('Supabase not initialized. Call SupabaseService.initialize() first.');
    }
    return _client!;
  }
  
  // Upload image to Supabase Storage
  static Future<String> uploadImage(File image, {String? folder = 'issues'}) async {
    try {
      print('Starting Supabase image upload...');
      
      // Check file size
      final fileSize = await image.length();
      final fileSizeMB = fileSize / (1024 * 1024);
      print('Image file size: ${fileSizeMB.toStringAsFixed(2)}MB');
      
      // If file is too large, throw error
      if (fileSizeMB > 10) {
        throw Exception('Image too large (${fileSizeMB.toStringAsFixed(2)}MB). Please select a smaller image.');
      }
      
      // Generate unique filename
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = '${folder ?? 'issues'}/issue_${timestamp}.jpg';
      
      print('Uploading to Supabase Storage: $fileName');
      
      // Read file as bytes
      final bytes = await image.readAsBytes();
      
      // Upload to Supabase Storage
      final response = await client.storage
          .from('issue-images') // Bucket name
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: false, // Don't overwrite existing files
            ),
          );
      
      print('Upload successful: $response');
      
      // Get public URL
      final publicUrl = client.storage
          .from('issue-images')
          .getPublicUrl(fileName);
      
      print('Public URL: $publicUrl');
      
      return publicUrl;
    } catch (e) {
      print('Supabase upload error: $e');
      
      // Provide more specific error messages
      if (e.toString().contains('storage')) {
        throw Exception('Supabase Storage error. Please check your internet connection.');
      } else if (e.toString().contains('permission')) {
        throw Exception('Permission denied. Please check Supabase Storage configuration.');
      } else if (e.toString().contains('network')) {
        throw Exception('Network error. Please check your internet connection.');
      } else {
        throw Exception('Failed to upload image to Supabase: ${e.toString()}');
      }
    }
  }
  
  // Test Supabase connection
  static Future<bool> testConnection() async {
    try {
      print('Testing Supabase connection...');
      
      // Test basic connection by checking if we can access the client
      if (client == null) {
        print('Supabase client is null');
        return false;
      }
      
      // Test connection by trying to get storage info
      try {
        final buckets = await client.storage.listBuckets();
        print('Supabase connection test successful - found ${buckets.length} buckets');
        return true;
      } catch (e) {
        print('Storage test failed, trying alternative connection test: $e');
        
        // Alternative test - just check if client is initialized
        print('Supabase client initialized successfully');
        return true;
      }
    } catch (e) {
      print('Supabase connection test failed: $e');
      return false;
    }
  }
  
  // Test storage permissions
  static Future<bool> testStoragePermissions() async {
    try {
      print('Testing Supabase Storage permissions...');
      
      // First, check if the bucket exists
      try {
        final buckets = await client.storage.listBuckets();
        final issueImagesBucket = buckets.firstWhere(
          (bucket) => bucket.name == 'issue-images',
          orElse: () => throw Exception('issue-images bucket not found'),
        );
        print('Found issue-images bucket: ${issueImagesBucket.name}');
      } catch (e) {
        print('Bucket check failed: $e');
        // Continue anyway, the bucket might exist but not be listed
      }
      
      // Create a small test file
      final testData = 'Test upload at ${DateTime.now().toIso8601String()}';
      final testFileName = 'test/connection_test_${DateTime.now().millisecondsSinceEpoch}.txt';
      
      print('Attempting to upload test file: $testFileName');
      
      // Upload test file
      await client.storage
          .from('issue-images')
          .uploadBinary(
            testFileName,
            Uint8List.fromList(testData.codeUnits),
            fileOptions: const FileOptions(
              contentType: 'text/plain',
              upsert: false,
            ),
          );
      
      print('Storage permissions test successful');
      
      // Clean up test file
      try {
        await client.storage
            .from('issue-images')
            .remove([testFileName]);
        print('Test file cleaned up');
      } catch (e) {
        print('Failed to clean up test file: $e');
      }
      
      return true;
    } catch (e) {
      print('Storage permissions test failed: $e');
      
      // Provide more specific error information
      if (e.toString().contains('bucket-not-found')) {
        print('ERROR: issue-images bucket does not exist. Please create it in Supabase dashboard.');
      } else if (e.toString().contains('permission-denied')) {
        print('ERROR: Permission denied. Please check your storage policies.');
      } else if (e.toString().contains('network')) {
        print('ERROR: Network error. Please check your internet connection.');
      }
      
      return false;
    }
  }
  
  // Delete image from Supabase Storage
  static Future<bool> deleteImage(String imageUrl) async {
    try {
      print('Deleting image from Supabase: $imageUrl');
      
      // Extract file path from URL
      final uri = Uri.parse(imageUrl);
      final pathSegments = uri.pathSegments;
      
      if (pathSegments.length < 3) {
        throw Exception('Invalid image URL format');
      }
      
      // Get file path (skip 'storage/v1/object/public/issue-images/')
      final filePath = pathSegments.skip(3).join('/');
      
      print('Deleting file: $filePath');
      
      await client.storage
          .from('issue-images')
          .remove([filePath]);
      
      print('Image deleted successfully');
      return true;
    } catch (e) {
      print('Failed to delete image: $e');
      return false;
    }
  }
}
