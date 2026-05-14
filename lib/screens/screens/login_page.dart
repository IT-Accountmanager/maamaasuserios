//
// import 'package:firebase_messaging/firebase_messaging.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter_screenutil/flutter_screenutil.dart';
// import 'package:maamaas/Services/App_color_service/app_colours.dart';
// import 'package:maamaas/screens/screens/signup_screen.dart';
// import 'package:permission_handler/permission_handler.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import '../../Services/Auth_service/Subscription_authservice.dart';
// import '../../Services/Auth_service/notification_service.dart';
// import '../../Services/scaffoldmessenger/messenger.dart';
// import '../../Services/googleservices/Location_servces.dart';
// import '../foodmainscreen.dart';
// import 'forgetpassword_screen.dart';
//
// // ── Design tokens ──────────────────────────────────────────────────────────────
// class _C {
//   static const bg = Color(0xFFF6F7FB);
//   static const surface = Color(0xFFFFFFFF);
//   static const brand = Color(0xFF4F46E5);
//   static const ink = Color(0xFF111827);
//   static const sub = Color(0xFF6B7280);
//   static const muted = Color(0xFFD1D5DB);
// }
//
// class LoginPage extends StatefulWidget {
//   const LoginPage({Key? key}) : super(key: key);
//
//   @override
//   State<LoginPage> createState() => _LoginPageState();
// }
//
// class _LoginPageState extends State<LoginPage>
//     with SingleTickerProviderStateMixin {
//   final _formKey = GlobalKey<FormState>();
//   final _emailCtrl = TextEditingController();
//   final _passCtrl = TextEditingController();
//   final _emailFocus = FocusNode();
//   final _passFocus = FocusNode();
//   final _fcm = FirebaseMessaging.instance;
//
//   bool _obscure = true;
//   bool _isLoading = false;
//
//   late AnimationController _animCtrl;
//   late Animation<double> _fadeAnim;
//   late Animation<Offset> _slideAnim;
//
//   @override
//   void initState() {
//     super.initState();
//     _animCtrl = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 600),
//     );
//     _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
//     _slideAnim = Tween<Offset>(
//       begin: const Offset(0, 0.06),
//       end: Offset.zero,
//     ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
//     _animCtrl.forward();
//   }
//
//   @override
//   void dispose() {
//     _animCtrl.dispose();
//     _emailCtrl.dispose();
//     _passCtrl.dispose();
//     _emailFocus.dispose();
//     _passFocus.dispose();
//     super.dispose();
//   }
//
//   Future<void> _handleLogin() async {
//     if (!_formKey.currentState!.validate()) return;
//     HapticFeedback.lightImpact();
//     setState(() => _isLoading = true);
//
//     try {
//       final result = await subscription_AuthService.login(
//         identifier: _emailCtrl.text.trim(),
//         password: _passCtrl.text.trim(),
//       );
//       if (!mounted) return;
//
//       if (result != 'success') {
//         AppAlert.error(context, result);
//         return;
//       }
//
//       final prefs = await SharedPreferences.getInstance();
//       await prefs.setBool('isLoggedIn', true);
//
//       // Location
//       try {
//         final location = await LocationService.getCurrentLocationWithAddress();
//         if (location != null) {
//           final ok = await subscription_AuthService.updateLocation(
//             latitude: location.latitude,
//             longitude: location.longitude,
//             address: location.fullAddress,
//             city: location.city,
//           );
//           if (ok) await prefs.setBool('locationSet', true);
//         }
//       } catch (_) {}
//
//       // FCM
//       final token = await _fcm.getToken();
//       if (token != null) await NotificationService.registerFcmToken(token);
//
//       await [Permission.location, Permission.notification].request();
//
//       if (!mounted) return;
//       Navigator.of(context).pushAndRemoveUntil(
//         MaterialPageRoute(builder: (_) => const MainScreenfood()),
//         (r) => false,
//       );
//     } catch (_) {
//       if (mounted) AppAlert.error(context, 'Something went wrong');
//     } finally {
//       if (mounted) setState(() => _isLoading = false);
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return AnnotatedRegion<SystemUiOverlayStyle>(
//       value: SystemUiOverlayStyle.dark,
//       child: Scaffold(
//         backgroundColor: _C.bg,
//         body: SafeArea(
//           child: Stack(
//             children: [
//               // ── Scrollable content ─────────────────────────────────
//               FadeTransition(
//                 opacity: _fadeAnim,
//                 child: SlideTransition(
//                   position: _slideAnim,
//                   child: SingleChildScrollView(
//                     physics: const BouncingScrollPhysics(),
//                     padding: EdgeInsets.symmetric(horizontal: 24.w),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.stretch,
//                       children: [
//                         SizedBox(height: 60.h),
//                         _buildBrand(),
//                         SizedBox(height: 32.h),
//                         _buildCard(),
//                         SizedBox(height: 32.h),
//                         _buildSignUpRow(),
//                         SizedBox(height: 40.h),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//
//               // ── Skip pill ──────────────────────────────────────────
//               Positioned(
//                 top: 12.h,
//                 right: 16.w,
//                 child: _SkipButton(
//                   onTap: () => Navigator.pushReplacement(
//                     context,
//                     MaterialPageRoute(builder: (_) => MainScreenfood()),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   // ── Brand block ────────────────────────────────────────────────────────────
//   Widget _buildBrand() {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//
//         Text(
//           'Welcome back',
//           style: TextStyle(
//             fontSize: 28.sp,
//             fontWeight: FontWeight.w800,
//             color: _C.ink,
//             letterSpacing: -0.6,
//             height: 1.15,
//           ),
//         ),
//         SizedBox(height: 6.h),
//         Text(
//           'Sign in to your Maamaas account',
//           style: TextStyle(fontSize: 14.sp, color: _C.sub, height: 1.4),
//         ),
//       ],
//     );
//   }
//
//   // ── Form card ──────────────────────────────────────────────────────────────
//   Widget _buildCard() {
//     return Container(
//       decoration: BoxDecoration(
//         color: _C.surface,
//         borderRadius: BorderRadius.circular(20.r),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.06),
//             blurRadius: 20,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       padding: EdgeInsets.all(24.w),
//       child: Form(
//         key: _formKey,
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.stretch,
//           children: [
//             _InputField(
//               label: 'Phone / Email',
//               hint: 'Enter phone or email',
//               icon: Icons.person_outline_rounded,
//               controller: _emailCtrl,
//               focusNode: _emailFocus,
//               nextFocus: _passFocus,
//               keyboardType: TextInputType.emailAddress,
//               validator: (v) {
//                 if (v == null || v.isEmpty) return 'This field is required';
//                 final email = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
//                 final phone = RegExp(r'^[6-9]\d{9}$');
//                 if (!email.hasMatch(v) && !phone.hasMatch(v)) {
//                   return 'Enter a valid email or phone number';
//                 }
//                 return null;
//               },
//             ),
//             SizedBox(height: 14.h),
//             _PasswordField(
//               controller: _passCtrl,
//               focusNode: _passFocus,
//               obscure: _obscure,
//               onToggle: () => setState(() => _obscure = !_obscure),
//             ),
//             SizedBox(height: 10.h),
//             _ForgotLink(
//               onTap: () => Navigator.push(
//                 context,
//                 MaterialPageRoute(builder: (_) => ForgetPasswordScreen()),
//               ),
//             ),
//             SizedBox(height: 22.h),
//             _LoginButton(isLoading: _isLoading, onPressed: _handleLogin),
//           ],
//         ),
//       ),
//     );
//   }
//
//   // ── Sign-up row ────────────────────────────────────────────────────────────
//   Widget _buildSignUpRow() {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.center,
//       children: [
//         Text(
//           "Don't have an account?  ",
//           style: TextStyle(fontSize: 13.sp, color: _C.sub),
//         ),
//         GestureDetector(
//           onTap: () => Navigator.push(
//             context,
//             MaterialPageRoute(builder: (_) => Signup()),
//           ),
//           child: Text(
//             'Create one',
//             style: TextStyle(
//               fontSize: 13.sp,
//               color: AppColors.primary,
//               fontWeight: FontWeight.w700,
//             ),
//           ),
//         ),
//       ],
//     );
//   }
// }
//
// // ── Skip button ────────────────────────────────────────────────────────────────
// class _SkipButton extends StatelessWidget {
//   final VoidCallback onTap;
//   const _SkipButton({required this.onTap});
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: onTap,
//       child: Container(
//         padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 7.h),
//         decoration: BoxDecoration(
//           color: _C.surface,
//           borderRadius: BorderRadius.circular(20.r),
//           border: Border.all(color: _C.muted),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withOpacity(0.04),
//               blurRadius: 8,
//               offset: const Offset(0, 2),
//             ),
//           ],
//         ),
//         child: Text(
//           'Skip',
//           style: TextStyle(
//             fontSize: 13.sp,
//             fontWeight: FontWeight.w600,
//             color: _C.ink,
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// // ── Generic input field ────────────────────────────────────────────────────────
// class _InputField extends StatefulWidget {
//   final String label;
//   final String hint;
//   final IconData icon;
//   final TextEditingController controller;
//   final FocusNode focusNode;
//   final FocusNode? nextFocus;
//   final TextInputType keyboardType;
//   final String? Function(String?) validator;
//
//   const _InputField({
//     required this.label,
//     required this.hint,
//     required this.icon,
//     required this.controller,
//     required this.focusNode,
//     this.nextFocus,
//     required this.keyboardType,
//     required this.validator,
//   });
//
//   @override
//   State<_InputField> createState() => _InputFieldState();
// }
//
// class _InputFieldState extends State<_InputField> {
//   bool _focused = false;
//
//   @override
//   void initState() {
//     super.initState();
//     widget.focusNode.addListener(() {
//       if (mounted) setState(() => _focused = widget.focusNode.hasFocus);
//     });
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           widget.label,
//           style: TextStyle(
//             fontSize: 13.sp,
//             fontWeight: FontWeight.w600,
//             color: _C.ink,
//           ),
//         ),
//         SizedBox(height: 6.h),
//         AnimatedContainer(
//           duration: const Duration(milliseconds: 180),
//           decoration: BoxDecoration(
//             color: _focused ? AppColors.primary : _C.bg,
//             borderRadius: BorderRadius.circular(12.r),
//             border: Border.all(
//               color: _focused ? AppColors.primary : _C.muted,
//               width: _focused ? 1.5 : 1,
//             ),
//           ),
//           child: TextFormField(
//             controller: widget.controller,
//             focusNode: widget.focusNode,
//             keyboardType: widget.keyboardType,
//             textInputAction: widget.nextFocus != null
//                 ? TextInputAction.next
//                 : TextInputAction.done,
//             onFieldSubmitted: (_) {
//               if (widget.nextFocus != null) {
//                 FocusScope.of(context).requestFocus(widget.nextFocus);
//               }
//             },
//             style: TextStyle(fontSize: 14.sp, color: _C.ink),
//             decoration: InputDecoration(
//               hintText: widget.hint,
//               hintStyle: TextStyle(fontSize: 14.sp, color: _C.muted),
//               prefixIcon: Icon(
//                 widget.icon,
//                 size: 18.sp,
//                 color: _focused ? AppColors.primary : _C.muted,
//               ),
//               border: InputBorder.none,
//               contentPadding: EdgeInsets.symmetric(
//                 horizontal: 16.w,
//                 vertical: 14.h,
//               ),
//             ),
//             validator: widget.validator,
//           ),
//         ),
//       ],
//     );
//   }
// }
//
// // ── Password field ─────────────────────────────────────────────────────────────
// class _PasswordField extends StatefulWidget {
//   final TextEditingController controller;
//   final FocusNode focusNode;
//   final bool obscure;
//   final VoidCallback onToggle;
//
//   const _PasswordField({
//     required this.controller,
//     required this.focusNode,
//     required this.obscure,
//     required this.onToggle,
//   });
//
//   @override
//   State<_PasswordField> createState() => _PasswordFieldState();
// }
//
// class _PasswordFieldState extends State<_PasswordField> {
//   bool _focused = false;
//
//   @override
//   void initState() {
//     super.initState();
//     widget.focusNode.addListener(() {
//       if (mounted) setState(() => _focused = widget.focusNode.hasFocus);
//     });
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           'Password',
//           style: TextStyle(
//             fontSize: 13.sp,
//             fontWeight: FontWeight.w600,
//             color: _C.ink,
//           ),
//         ),
//         SizedBox(height: 6.h),
//         AnimatedContainer(
//           duration: const Duration(milliseconds: 180),
//           decoration: BoxDecoration(
//             color: _focused ? AppColors.primary : _C.bg,
//             borderRadius: BorderRadius.circular(12.r),
//             border: Border.all(
//               color: _focused ? AppColors.primary : _C.muted,
//               width: _focused ? 1.5 : 1,
//             ),
//           ),
//           child: TextFormField(
//             controller: widget.controller,
//             focusNode: widget.focusNode,
//             obscureText: widget.obscure,
//             textInputAction: TextInputAction.done,
//             style: TextStyle(fontSize: 14.sp, color: _C.ink),
//             decoration: InputDecoration(
//               hintText: 'Enter your password',
//               hintStyle: TextStyle(fontSize: 14.sp, color: _C.muted),
//               prefixIcon: Icon(
//                 Icons.lock_outline_rounded,
//                 size: 18.sp,
//                 color: _focused ? AppColors.primary : _C.muted,
//               ),
//               suffixIcon: GestureDetector(
//                 onTap: widget.onToggle,
//                 child: Padding(
//                   padding: EdgeInsets.only(right: 4.w),
//                   child: Icon(
//                     widget.obscure
//                         ? Icons.visibility_off_outlined
//                         : Icons.visibility_outlined,
//                     size: 18.sp,
//                     color: _C.muted,
//                   ),
//                 ),
//               ),
//               border: InputBorder.none,
//               contentPadding: EdgeInsets.symmetric(
//                 horizontal: 16.w,
//                 vertical: 14.h,
//               ),
//             ),
//             validator: (v) {
//               if (v == null || v.isEmpty) return 'Password is required';
//               return null;
//             },
//           ),
//         ),
//       ],
//     );
//   }
// }
//
// // ── Forgot password link ───────────────────────────────────────────────────────
// class _ForgotLink extends StatelessWidget {
//   final VoidCallback onTap;
//   const _ForgotLink({required this.onTap});
//
//   @override
//   Widget build(BuildContext context) {
//     return Align(
//       alignment: Alignment.centerRight,
//       child: GestureDetector(
//         onTap: onTap,
//         child: Text(
//           'Forgot password?',
//           style: TextStyle(
//             fontSize: 13.sp,
//             color: AppColors.primary,
//             fontWeight: FontWeight.w600,
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// // ── Login button ───────────────────────────────────────────────────────────────
// class _LoginButton extends StatelessWidget {
//   final bool isLoading;
//   final VoidCallback onPressed;
//
//   const _LoginButton({required this.isLoading, required this.onPressed});
//
//   @override
//   Widget build(BuildContext context) {
//     return SizedBox(
//       height: 50.h,
//       child: ElevatedButton(
//         onPressed: isLoading ? null : onPressed,
//         style: ElevatedButton.styleFrom(
//           backgroundColor: AppColors.primary,
//           foregroundColor: Colors.white,
//           disabledBackgroundColor: _C.brand.withOpacity(0.5),
//           elevation: 0,
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(12.r),
//           ),
//         ),
//         child: AnimatedSwitcher(
//           duration: const Duration(milliseconds: 200),
//           child: isLoading
//               ? SizedBox(
//                   key: const ValueKey('loader'),
//                   width: 20.r,
//                   height: 20.r,
//                   child: const CircularProgressIndicator(
//                     color: Colors.white,
//                     strokeWidth: 2,
//                   ),
//                 )
//               : Text(
//                   key: const ValueKey('label'),
//                   'Sign In',
//                   style: TextStyle(
//                     fontSize: 15.sp,
//                     fontWeight: FontWeight.w700,
//                     letterSpacing: 0.2,
//                   ),
//                 ),
//         ),
//       ),
//     );
//   }
// }


import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:maamaas/screens/screens/signup_screen.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../Services/Auth_service/Subscription_authservice.dart';
import '../../Services/Auth_service/notification_service.dart';
import '../../Services/scaffoldmessenger/messenger.dart';
import '../../Services/googleservices/Location_servces.dart';
import '../foodmainscreen.dart';
import 'forgetpassword_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool _obscureText = true;
  bool _isLoading = false;

  // Colors
  final Color _primaryColor = const Color(0xFF6C63FF);
  final Color _backgroundColor = const Color(0xFFF8F9FA);
  final Color _cardColor = Colors.white;
  final Color _textColor = const Color(0xFF2D3748);
  final fcm = FirebaseMessaging.instance;

  void initState() {
    super.initState();
  }

  Future<void> registerTokenAfterLogin() async {
    final prefs = await SharedPreferences.getInstance();

    String? token = prefs.getString('fcm_token');

    token ??= await FirebaseMessaging.instance.getToken();

    if (token != null) {
      await NotificationService.registerFcmToken(token);
      // await prefs.remove('fcm_token'); // optional cleanup
    }
  }

  // void _handleLogin() async {
  //   setState(() => _isLoading = true);
  //
  //   try {
  //     final result = await subscription_AuthService.login(
  //       identifier: emailController.text.trim(),
  //       password: passwordController.text.trim(),
  //     );
  //
  //     if (!mounted) return;
  //
  //     if (result != "success") {
  //       AppAlert.error(context, result);
  //       return;
  //     }
  //
  //     /// ✅ LOGIN SUCCESS
  //     final prefs = await SharedPreferences.getInstance();
  //     await prefs.setBool('isLoggedIn', true);
  //
  //     /// 🔥 STEP 1: Get Location Immediately
  //     try {
  //       final location = await LocationService.getCurrentLocationWithAddress();
  //
  //       if (location != null) {
  //         final success = await subscription_AuthService.updateLocation(
  //           latitude: location.latitude,
  //           longitude: location.longitude,
  //           address: location.fullAddress,
  //           city: location.city,
  //         );
  //
  //         if (success) {
  //           await prefs.setBool('locationSet', true);
  //         }
  //       }
  //     } catch (e) {
  //       debugPrint("Location update failed after login: $e");
  //     }
  //
  //     /// 🔥 STEP 2: Register FCM
  //     final fcmToken = await fcm.getToken();
  //     if (fcmToken != null) {
  //       await NotificationService.registerFcmToken(fcmToken);
  //     }
  //
  //     /// 🔐 Permissions
  //     await requestAllPermissions();
  //
  //     if (!mounted) return;
  //
  //     /// 🚀 Navigate
  //     Navigator.of(context).pushAndRemoveUntil(
  //       MaterialPageRoute(builder: (_) => const MainScreenfood()),
  //       (route) => false,
  //     );
  //   } catch (e) {
  //     debugPrint("Login flow error: $e");
  //     if (mounted) {
  //       AppAlert.error(context, "Something went wrong");
  //     }
  //   } finally {
  //     if (mounted) {
  //       setState(() => _isLoading = false);
  //     }
  //   }
  // }

  void _handleLogin() async {
    setState(() => _isLoading = true);

    try {
      final result = await subscription_AuthService.login(
        identifier: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      if (!mounted) return;

      if (result != "success") {
        AppAlert.error(context, result);
        return;
      }

      /// ✅ SAVE LOGIN STATE
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', true);

      /// 🚀 NAVIGATE IMMEDIATELY (IMPORTANT)
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainScreenfood()),
            (route) => false,
      );

      /// 🔥 RUN EVERYTHING ELSE IN BACKGROUND
      unawaited(_postLoginTasks());
    } catch (e) {
      debugPrint("Login flow error: $e");

      if (mounted) {
        AppAlert.error(context, "Something went wrong");
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _postLoginTasks() async {
    try {
      /// 📍 Location (NON-BLOCKING)
      try {
        final location = await LocationService.getCurrentLocationWithAddress()
            .timeout(const Duration(seconds: 8));

        if (location != null) {
          await subscription_AuthService.updateLocation(
            latitude: location.latitude,
            longitude: location.longitude,
            address: location.fullAddress,
            city: location.city,
          );
        }
      } catch (e) {
        debugPrint("Background location failed: $e");
      }

      /// 🔔 FCM
      try {
        final fcmToken = await FirebaseMessaging.instance.getToken();
        if (fcmToken != null) {
          await NotificationService.registerFcmToken(fcmToken);
        }
      } catch (e) {
        debugPrint("Background FCM failed: $e");
      }

      /// 🔐 Permissions
      try {
        await [Permission.location, Permission.notification].request();
      } catch (e) {
        debugPrint("Permission request failed: $e");
      }
    } catch (e) {
      debugPrint("Post login task failed: $e");
    }
  }

  Future<bool> requestAllPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.location,
      Permission.notification,
    ].request();

    bool granted = statuses.values.every((status) => status.isGranted);
    return granted;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SafeArea(
        child: SizedBox.expand(
          // ✅ full screen
          child: Stack(
            children: [
              // Main scrollable content
              SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: 20.h),
                      _buildHeader(),
                      SizedBox(height: 20.h),

                      // Login Card
                      Container(
                        decoration: BoxDecoration(
                          color: _cardColor,
                          borderRadius: BorderRadius.circular(20.r),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(24.w),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildEmailField(),
                                SizedBox(height: 16.h),
                                _buildPasswordField(),
                                SizedBox(height: 8.h),
                                _buildForgotPassword(),
                                SizedBox(height: 24.h),
                                _buildLoginButton(),
                                SizedBox(height: 20.h),
                                _buildSignUpRedirect(),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 40.h),
                    ],
                  ),
                ),
              ),

              // Skip button at top-right
              Positioned(
                top: 16.h, // add some top spacing
                right: 16.w, // spacing from right
                child: SafeArea(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[300], // light grey background
                      borderRadius: BorderRadius.circular(20.r), // pill shape
                    ),
                    child: TextButton(
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (_) => MainScreenfood()),
                        );
                      },
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 5.h,
                        ),
                        minimumSize: Size(0, 0), // shrink to fit content
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        "Skip",
                        style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.w600,
                          fontSize: 14.sp,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        SizedBox(height: 40.h),
        // Logo Container
        Container(
          width: 100.w,
          height: 100.h,
          decoration: BoxDecoration(
            color: _primaryColor,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                // ignore: deprecated_member_use
                color: _primaryColor.withOpacity(0.3),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Icon(Icons.person, color: Colors.white, size: 40.sp),
        ),
        SizedBox(height: 20.h),
        Text(
          "Welcome Back!",
          style: TextStyle(
            fontSize: 28.sp,
            fontWeight: FontWeight.bold,
            color: _textColor,
          ),
        ),
        SizedBox(height: 8.h),
        Text(
          "Sign in to access your account",
          style: TextStyle(fontSize: 14.sp, color: Colors.grey[600]),
        ),
      ],
    );
  }

  Widget _buildEmailField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Phone Number",
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w500,
            color: _textColor,
          ),
        ),
        SizedBox(height: 6.h),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: TextFormField(
            controller: emailController,
            style: TextStyle(fontSize: 14.sp, color: _textColor),
            decoration: InputDecoration(
              hintText: "phone number",
              hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14.sp),
              border: InputBorder.none,
              prefixIcon: Icon(
                Icons.email_outlined,
                color: _primaryColor,
                size: 20.sp,
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16.w,
                vertical: 14.h,
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return "Email or Phone number is required";
              }
              final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
              final phoneRegex = RegExp(r'^[6-9]\d{9}$');
              if (!emailRegex.hasMatch(value) && !phoneRegex.hasMatch(value)) {
                return "Enter a valid email or phone number";
              }
              return null;
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Password",
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w500,
            color: _textColor,
          ),
        ),
        SizedBox(height: 6.h),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: TextFormField(
            controller: passwordController,
            obscureText: _obscureText,
            style: TextStyle(fontSize: 14.sp, color: _textColor),
            decoration: InputDecoration(
              hintText: "Enter your password",
              hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14.sp),
              border: InputBorder.none,
              prefixIcon: Icon(
                Icons.lock_outline,
                color: _primaryColor,
                size: 20.sp,
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureText ? Icons.visibility_off : Icons.visibility,
                  color: Colors.grey[500],
                  size: 20.sp,
                ),
                onPressed: () {
                  setState(() => _obscureText = !_obscureText);
                },
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16.w,
                vertical: 14.h,
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return "Password is required";
              }
              return null;
            },
          ),
        ),
      ],
    );
  }

  Widget _buildForgotPassword() {
    return Align(
      alignment: Alignment.centerRight,
      child: GestureDetector(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => ForgetPasswordScreen()),
          );
        },
        child: Text(
          "Forgot Password?",
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
            color: _primaryColor,
          ),
        ),
      ),
    );
  }

  Widget _buildLoginButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isLoading
            ? null
            : () {
          if (_formKey.currentState!.validate()) {
            _handleLogin();
          }
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryColor,
          foregroundColor: Colors.white,
          elevation: 4,
          // ignore: deprecated_member_use
          shadowColor: _primaryColor.withOpacity(0.3),
          padding: EdgeInsets.symmetric(vertical: 16.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
          ),
        ),
        child: _isLoading
            ? SizedBox(
          height: 20.h,
          width: 20.h,
          child: CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 2,
          ),
        )
            : Text(
          "Sign In",
          style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildSignUpRedirect() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Don't have an account? ",
          style: TextStyle(fontSize: 14.sp, color: Colors.grey[600]),
        ),
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => Signup()),
            );
          },
          child: Text(
            "Sign Up",
            style: TextStyle(
              fontSize: 14.sp,
              color: _primaryColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
