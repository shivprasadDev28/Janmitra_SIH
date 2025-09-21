import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/app_theme.dart';
import '../../widgets/custom_button.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundSecondary,
      body: SafeArea(
        child: Consumer<AuthProvider>(
          builder: (context, authProvider, child) {
            return SingleChildScrollView(
              padding: EdgeInsets.all(16.w),
              child: Column(
                children: [
                  // Profile Header
                  _buildProfileHeader(context, authProvider),
                  
                  SizedBox(height: 24.h),
                  
                  // Profile Options
                  _buildProfileOptions(context),
                  
                  SizedBox(height: 24.h),
                  
                  // Logout Button
                  _buildLogoutButton(context, authProvider),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildProfileHeader(BuildContext context, AuthProvider authProvider) {
    final uid = authProvider.user?.uid;
    final email = authProvider.user?.email ?? authProvider.appUserId;
    return Container(
      padding: EdgeInsets.all(24.w),
      decoration: BoxDecoration(
        color: AppTheme.backgroundPrimary,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: AppTheme.shadowColor,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: StreamBuilder<Map<String, dynamic>?>(
        stream: uid != null
            ? FirebaseFirestore.instance
                .collection('users')
                .doc(uid)
                .snapshots()
                .map((doc) => doc.data())
            : (email != null
                ? FirebaseFirestore.instance
                    .collection('app_users')
                    .where('email', isEqualTo: email)
                    .limit(1)
                    .snapshots()
                    .map((q) => q.docs.isNotEmpty ? q.docs.first.data() : null)
                : Stream<Map<String, dynamic>?>.value(null)),
        builder: (context, snapshot) {
          final data = snapshot.data;
          final displayName = data != null && data['displayName'] is String && (data['displayName'] as String).isNotEmpty
              ? data['displayName'] as String
              : (authProvider.user?.displayName ?? (authProvider.user?.email?.split('@').first ?? 'User'));
          final emailText = authProvider.user?.email ?? authProvider.appUserId ?? '';
          return Column(
        children: [
          // Avatar
          CircleAvatar(
            radius: 40.r,
            backgroundColor: AppTheme.primaryColor,
            child: Text(
              (displayName.isNotEmpty ? displayName.substring(0, 1) : 'U').toUpperCase(),
              style: TextStyle(
                fontSize: 24.sp,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          
          SizedBox(height: 16.h),
          
          // Name (username from email if displayName missing)
          Text(
            displayName,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          
          SizedBox(height: 8.h),
          
          // Email
          Text(
            emailText,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      );
        },
      ),
    );
  }

  Widget _buildProfileOptions(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.backgroundPrimary,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: AppTheme.shadowColor,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildOptionTile(
            context,
            icon: Icons.person_outline,
            title: 'Edit Profile',
            onTap: () {
              context.go('/home/profile/edit');
            },
          ),
          
          _buildDivider(),
          
          _buildOptionTile(
            context,
            icon: Icons.notifications_outlined,
            title: 'Notifications',
            onTap: () {
              // Navigate to notifications settings
            },
          ),
          
          _buildDivider(),
          
          _buildOptionTile(
            context,
            icon: Icons.privacy_tip_outlined,
            title: 'Privacy Policy',
            onTap: () {
              // Navigate to privacy policy
            },
          ),
          
          _buildDivider(),
          
          _buildOptionTile(
            context,
            icon: Icons.help_outline,
            title: 'Help & Support',
            onTap: () {
              // Navigate to help & support
            },
          ),
          
          _buildDivider(),
          
          _buildOptionTile(
            context,
            icon: Icons.info_outline,
            title: 'About',
            onTap: () {
              // Navigate to about
            },
          ),
        ],
      ),
    );
  }

  Widget _buildOptionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: AppTheme.textPrimary,
        size: 24.sp,
      ),
      title: Text(
        title,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: AppTheme.textPrimary,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: AppTheme.textTertiary,
        size: 20.sp,
      ),
      onTap: onTap,
    );
  }

  Widget _buildDivider() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Divider(
        color: AppTheme.borderColor,
        height: 1,
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context, AuthProvider authProvider) {
    return CustomButton(
      text: 'Sign Out',
      onPressed: () async {
        await authProvider.signOut();
        if (context.mounted) {
          context.go('/login');
        }
      },
      variant: ButtonVariant.outlined,
      icon: Icons.logout,
    );
  }
}
