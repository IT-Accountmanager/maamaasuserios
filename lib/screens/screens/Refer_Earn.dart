import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:share_plus/share_plus.dart';
import '../../Models/subscrptions/user_account.dart';
import '../../Services/Auth_service/Subscription_authservice.dart';
import '../../Services/scaffoldmessenger/messenger.dart';
import 'package:maamaas/Services/App_color_service/app_colours.dart';
class ReferEarn extends StatefulWidget {
  const ReferEarn({super.key});

  @override
  State<ReferEarn> createState() => _ReferEarnState();
}

class _ReferEarnState extends State<ReferEarn> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: Text('Refer &Earn')),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w),
            child: ReferEarnTab(),
          ),
        ),
      ),
    );
  }
}

class ReferEarnTab extends StatefulWidget {
  const ReferEarnTab({super.key});

  @override
  State<ReferEarnTab> createState() => _ReferEarnTabState();
}

class _ReferEarnTabState extends State<ReferEarnTab> {
  late Future<UserAccount?> _futureProfile;

  @override
  void initState() {
    super.initState();
    _futureProfile = subscription_AuthService.getAccount();
  }

  Widget _buildActionButton(
    IconData icon,
    String label,
    String referralCode, {
    bool isPrimary = false,
  }) {
    return ElevatedButton.icon(
      onPressed: () {
        if (label == "Copy Code") {
          Clipboard.setData(ClipboardData(text: referralCode));
          AppAlert.success(context, "✅ Referral code copied: $referralCode");
        } else if (label == "Share") {
          String appLink = "";

          if (Platform.isAndroid) {
            appLink =
                "https://play.google.com/store/apps/details?id=com.maamaas.app";
          } else if (Platform.isIOS) {
            appLink = "https://apps.apple.com/us/app/maamaas/id6759244693";
          }

          final message =
              "🎉 Join Maamaas using my referral code: $referralCode\n\n"
              "📲 Download the app here: $appLink";

          Share.share(message);
        }
      },

      icon: Icon(icon, size: 18.sp),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: isPrimary ? const Color(0xFF6C63FF) : Colors.white,
        foregroundColor: isPrimary ? Colors.white : const Color(0xFF6C63FF),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10.r),
          side: BorderSide(
            color: isPrimary ? Colors.transparent : const Color(0xFF6C63FF),
          ),
        ),
        padding: EdgeInsets.symmetric(vertical: 12.h),
      ),
    );
  }

  Widget _buildStep(
    IconData icon,
    String title,
    String subtitle,
    int stepNumber,
  ) {
    return Container(
      margin: EdgeInsets.only(bottom: 16.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        // ignore: duplicate_ignore
        // ignore: deprecated_member_use
        color: AppColors.of(context).primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12.r),
        // ignore: duplicate_ignore
        // ignore: deprecated_member_use
        border: Border.all(color: AppColors.of(context).primary.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Container(
            width: 32.w,
            height: 32.w,
            decoration: BoxDecoration(
              color: const Color(0xFF6C63FF),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                stepNumber.toString(),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Icon(icon, size: 24.sp, color: const Color(0xFF6C63FF)),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF2D3748),
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12.sp, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserAccount?>(
      future: _futureProfile,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 40.w,
                  height: 40.w,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.of(context).primary,
                    ),
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  'Loading referral info...',
                  style: TextStyle(fontSize: 14.sp, color: Colors.grey[600]),
                ),
              ],
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data == null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 60.sp, color: Colors.grey[400]),
                SizedBox(height: 16.h),
                Text(
                  'Failed to load referral code',
                  style: TextStyle(fontSize: 16.sp, color: Colors.grey[600]),
                ),
              ],
            ),
          );
        }

        final referralCode = snapshot.data!.referralCode;

        return Column(
          children: [
            // Hero Section
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(24.w),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.of(context).primary, Color(0xFF4A44B5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20.r),
                // boxShadow: [
                //   BoxShadow(
                //     // ignore: duplicate_ignore
                //     // ignore: deprecated_member_use
                //     color: const Color(0xFFB15DC6).withOpacity(0.3),
                //     blurRadius: 20,
                //     offset: const Offset(0, 10),
                //   ),
                // ],
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.card_giftcard_rounded,
                    size: 40.sp,
                    color: Colors.white,
                  ),
                  SizedBox(height: 12.h),
                  Text(
                    "Refer & Earn Rewards",
                    style: TextStyle(
                      fontSize: 20.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    "Invite friends and get exclusive rewards when they sign up!",
                    style: TextStyle(
                      fontSize: 14.sp,
                      // ignore: duplicate_ignore
                      // ignore: deprecated_member_use
                      color: Colors.white.withOpacity(0.9),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            SizedBox(height: 24.h),

            // Referral Code Card
            Container(
              padding: EdgeInsets.all(20.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.r),
                boxShadow: [
                  BoxShadow(
                    // ignore: duplicate_ignore
                    // ignore: deprecated_member_use
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    "Your Referral Code",
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF2D3748),
                    ),
                  ),
                  SizedBox(height: 12.h),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      border: Border.all(
                        // ignore: duplicate_ignore
                        // ignore: deprecated_member_use
                        color: const Color(0xFF6C63FF).withOpacity(0.3),
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(12.r),
                      // ignore: duplicate_ignore
                      // ignore: deprecated_member_use
                      color: AppColors.of(context).primary.withOpacity(0.05),
                    ),
                    child: Center(
                      child: Text(
                        referralCode!,
                        style: TextStyle(
                          fontSize: 24.sp,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF6C63FF),
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Row(
                    children: [
                      Expanded(
                        child: _buildActionButton(
                          Icons.copy_rounded,
                          "Copy Code",
                          referralCode,
                          isPrimary: false,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: _buildActionButton(
                          Icons.share_rounded,
                          "Share",
                          referralCode,
                          isPrimary: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 24.h),

            // How it Works Section
            Container(
              padding: EdgeInsets.all(20.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.r),
                boxShadow: [
                  BoxShadow(
                    // ignore: duplicate_ignore
                    // ignore: deprecated_member_use
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "How it Works",
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF2D3748),
                    ),
                  ),
                  SizedBox(height: 16.h),
                  _buildStep(
                    Icons.person_add_alt_1_rounded,
                    "Share your referral code",
                    "Send your code to friends and family",
                    1,
                  ),
                  _buildStep(
                    Icons.how_to_reg_rounded,
                    "Friends sign up",
                    "They use your code when registering",
                    2,
                  ),
                  _buildStep(
                    Icons.card_giftcard_rounded,
                    "You earn rewards",
                    "Get exclusive rewards when they join",
                    3,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
