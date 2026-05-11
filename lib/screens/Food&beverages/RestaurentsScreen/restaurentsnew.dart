// ignore_for_file: deprecated_member_use
import 'package:flutter/services.dart';
import 'package:maamaas/Services/App_color_service/app_colours.dart';
import 'package:maamaas/Services/Auth_service/guest_Authservice.dart';
import 'package:maamaas/screens/Food&beverages/RestaurentsScreen/RestaurentsHelper.dart';
import '../../../Models/food/food_categries_model.dart';
import '../../../Models/food/restaurent_banner_model.dart';
import '../../../Models/promotions_model/promotions_model.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import '../../../Services/Auth_service/Subscription_authservice.dart';
import '../../../Services/Auth_service/food_authservice.dart';
import '../../../Services/Auth_service/promotion_services_Authservice.dart';
import '../../../Services/googleservices/Location_servces.dart';
import '../../../widgets/widgets/couponcards.dart';
import '../../Catering&Services/Caterings.dart';
import '../../screens/advertisements/Advideo.dart';
import '../../screens/advertisements/banneradvertisement.dart';
import '../../screens/notifications.dart';
import '../../screens/saved_address.dart';
import '../../skeleton/Restaurents_screen.dart';
import '../Menu/menu_screen.dart';
import '../distancehelpermethod.dart';

class _T {
  static const primary = Color(0xFFE23744);
  static const primaryLight = Color(0xFFFFECED);
  static const green = Color(0xFF1BA672);
  static const surface = Colors.white;
  static const bg = Color(0xFFF3F3F8);
  static const text = Color(0xFF1C1C1C);
  static const textMuted = Color(0xFF7C7C7C);
  static const textLight = Color(0xFFB0B0B0);
  static const border = Color(0xFFECECEC);
  static const cardRadius = 16.0;
}

class Restaurents extends StatefulWidget {
  final ScrollController scrollController;
  const Restaurents({super.key, required this.scrollController});

  @override
  _RestaurentsState createState() => _RestaurentsState();
}

class _RestaurentsState extends State<Restaurents> {
  // ── State ──────────────────────────────────────────────────────────────────
  String _currentLocation = 'Fetching location...';
  bool _updateAvailable = false;
  AppUpdateInfo? _updateInfo;
  String? selectedOrderType;
  bool _isBannerCollapsed = false;
  List<FoodCategory> categories = [];
  bool isCategoriesLoading = true;
  int selectedCategoryIndex = 0;
  List<int>? selectedCategoryVendorIds;
  String searchText = '';
  Timer? _debounce;
  bool _isLoggedIn = false;
  bool _isGuestLocationLoading = false;
  int _activeFilterIndex = -1;
  List<Campaign> homepageAds = [];
  bool _highlightOrderTabs = false;
  bool _showOrderTypeHint = false;
  final ValueNotifier<String?> selectedOrderTypeNotifier = ValueNotifier(null);

  final GlobalKey _orderTypeKey = GlobalKey();

  // ── Banner height ──────────────────────────────────────────────────────────
  double get _bannerHeight {
    final h = MediaQuery.of(context).size.height;
    return (h * 0.60).clamp(200.0, 300.0);
  }

  // ── Lifecycle ──────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    widget.scrollController.addListener(_onScroll);
    _checkLogin().then((_) {
      if (_isLoggedIn) {
        _loadLocationFromAPI();
      } else {
        _loadGuestLocation();
      }
    });
    if (kReleaseMode) _checkForUpdate();
    _fetchCategories();
    _checkLogin();
    _loadAds();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.scrollController.removeListener(_onScroll);
    selectedOrderTypeNotifier.dispose();
    super.dispose();
  }

  // ── Scroll listener ────────────────────────────────────────────────────────
  void _onScroll() {
    final collapseThreshold = _bannerHeight - kToolbarHeight - 4;
    final collapsed = widget.scrollController.offset > collapseThreshold;
    if (collapsed != _isBannerCollapsed && mounted) {
      setState(() => _isBannerCollapsed = collapsed);
    }
  }

  // ── Auth / Location ────────────────────────────────────────────────────────
  Future<void> _checkLogin() async {
    final v = await subscription_AuthService.isLoggedIn();
    if (mounted) setState(() => _isLoggedIn = v);
  }

  Future<void> _loadGuestLocation() async {
    setState(() => _isGuestLocationLoading = true);
    try {
      final r = await LocationService.getCurrentLocationWithAddress();
      if (!mounted) return;
      if (r != null) {
        final parts = [
          r.area,
          r.adminArea,
          r.city,
          r.state,
        ].where((e) => e != null && e.isNotEmpty).toList();
        final addr = parts.join(', ');
        setState(() {
          _currentLocation = (r.pincode != null && r.pincode!.isNotEmpty)
              ? '$addr - ${r.pincode}'
              : addr;
        });
      } else {
        setState(() => _currentLocation = 'Enable location');
      }
    } catch (e) {
      debugPrint('Guest location error: $e');
      if (mounted) setState(() => _currentLocation = 'Location unavailable');
    } finally {
      if (mounted) setState(() => _isGuestLocationLoading = false);
    }
  }

  void _loadLocationFromAPI() async {
    final loc = await subscription_AuthService.fetchCurrentLocation();
    if (!mounted) return;
    if (loc != null) {
      setState(() => _currentLocation = loc.address);
    } else {
      setState(() => _currentLocation = 'Fetching location...');
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _showUpdateLocationDialog(),
      );
    }
  }

  void _showUpdateLocationDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        title: Row(
          children: [
            const Icon(Icons.location_off, color: Colors.red),
            SizedBox(width: 8.w),
            Text('Location Required', style: TextStyle(fontSize: 16.sp)),
          ],
        ),
        content: Text(
          "We couldn't detect your location. Please update to continue.",
          style: TextStyle(fontSize: 13.sp),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _changeLocation();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _T.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Update Location'),
          ),
        ],
      ),
    );
  }

  void _changeLocation() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SavedAddress(
          onAddressSelected: (address) {
            setState(() {
              _currentLocation =
                  '${address.city}, ${address.state} - ${address.pincode}';

              print("Category: ${address.category}");
              print("Full Address: ${address.fullAddress}");
            });
          },
        ),
      ),
    );
  }

  // ── Data ───────────────────────────────────────────────────────────────────
  Future<void> _fetchCategories() async {
    setState(() => isCategoriesLoading = true);
    try {
      final res = await Authservice().fetchFoodCategories();
      if (!mounted) return;
      setState(() {
        categories = res;
        selectedCategoryIndex = 0;
        selectedCategoryVendorIds = null;
      });
    } catch (e) {
      debugPrint('Category error: $e');
      if (mounted) setState(() => categories = []);
    } finally {
      if (mounted) setState(() => isCategoriesLoading = false);
    }
  }

  Future<void> _loadAds() async {
    try {
      final result = await promotion_Authservice.fetchcampaign();
      final filtered = result
          .where(
            (c) =>
                c.status == Status.ACTIVE &&
                c.approvalStatus == ApprovalStatus.APPROVED &&
                c.addDisplayPosition == AddDisplayPosition.HOMEPAGE_BANNER &&
                c.medium == Medium.APP,
          )
          .toList();
      if (mounted) setState(() => homepageAds = filtered);
    } catch (e) {
      debugPrint('Ads error: $e');
    }
  }

  Future<void> _refreshAll() async {
    await Future.wait([_fetchCategories(), _loadAds()]);
    if (mounted) setState(() {});
  }

  // ── Update ─────────────────────────────────────────────────────────────────
  Future<void> _checkForUpdate() async {
    try {
      final info = await InAppUpdate.checkForUpdate();
      if (!mounted) return;
      setState(() {
        _updateInfo = info;
        _updateAvailable =
            info.updateAvailability == UpdateAvailability.updateAvailable;
      });
    } catch (e) {
      debugPrint('Update check failed: $e');
    }
  }

  void _startFlexibleUpdate() async {
    if (_updateInfo != null) {
      try {
        await InAppUpdate.performImmediateUpdate();
      } catch (e) {
        debugPrint('Update error: $e');
      }
    }
  }

  // ── Order type ─────────────────────────────────────────────────────────────

  String? _getApiOrderType() {
    if (selectedOrderType == null) return null;

    final raw = selectedOrderType!;
    final normalized = raw.toLowerCase().trim();

    final mapped = RestaurentsHelper.typeMapping[normalized];

    debugPrint("🧠 UI Type: '$raw'");
    debugPrint("🔁 Normalized: '$normalized'");
    debugPrint("📦 API Type: $mapped");

    return mapped;
  }

  // Future<void> _handleOrderTypeSelection(String type) async {
  //   setState(() => selectedOrderType = type);
  //   selectedOrderTypeNotifier.value = type;
  //   if (type == 'catering') return;
  //   final api = _getApiOrderType();
  //   if (api != null) await food_Authservice.createCart(api);
  // }

  Future<void> _handleOrderTypeSelection(String type) async {
    final cleanType = type.toLowerCase().trim();

    setState(() => selectedOrderType = cleanType);
    selectedOrderTypeNotifier.value = cleanType;

    final api = _getApiOrderType();

    if (api != null) {
      await food_Authservice.createCart(api);
    } else {
      debugPrint("❌ Mapping failed for: $cleanType");
    }
  }

  void _focusOrderTypeSelection() {
    final context = _orderTypeKey.currentContext;

    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
        alignment: 0.1, // 👈 keeps it slightly below top
      );
    }

    setState(() {
      _highlightOrderTabs = true;
      _showOrderTypeHint = true;
    });

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _highlightOrderTabs = false);
    });

    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _showOrderTypeHint = false);
    });
  }

  // ── Debounce search ────────────────────────────────────────────────────────
  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => searchText = value);
    });
  }

  // ══════════════════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // backgroundColor: _T.bg,
      backgroundColor: Colors.white,
      extendBodyBehindAppBar: false,
      body: RefreshIndicator(
        strokeWidth: 2,
        color: _T.primary,
        backgroundColor: _T.surface,
        onRefresh: _refreshAll,
        child: Stack(
          children: [
            CustomScrollView(
              controller: widget.scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverAppBar(
                  expandedHeight: _bannerHeight,
                  collapsedHeight: kToolbarHeight,
                  pinned: true,
                  elevation: 0,
                  scrolledUnderElevation: 0,

                  backgroundColor: _isBannerCollapsed
                      ? _T.surface
                      : Colors.transparent,

                  systemOverlayStyle: _isBannerCollapsed
                      ? SystemUiOverlayStyle.dark
                      : SystemUiOverlayStyle.light,
                  automaticallyImplyLeading: false,

                  title: _isBannerCollapsed ? _buildCollapsedBar() : null,
                  flexibleSpace: FlexibleSpaceBar(
                    collapseMode: CollapseMode.pin,
                    background: _buildHeroBanner(),
                  ),
                ),

                // ── 2. Sticky search bar ────────────────────────────────
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _StickyDelegate(
                    height: 76.h, // ✅ FIXED
                    child: Container(
                      color: _T.surface,
                      child: Column(
                        children: [
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 16.w,
                              vertical: 10.h,
                            ),
                            child: SizedBox(
                              width: double.infinity,
                              child: _SearchBar(onChanged: _onSearchChanged),
                            ),
                          ),
                          // Divider(height: 1, color: _T.border),
                        ],
                      ),
                    ),
                  ),
                ),
                // SliverToBoxAdapter(child: SizedBox(height: 8.h)),

                // ── 3. Coupon offers ────────────────────────────────────
                SliverToBoxAdapter(child: CouponsOffersSection()),

                // SliverToBoxAdapter(child: SizedBox(height: 8.h)),

                // ── 4. Divider ──────────────────────────────────────────
                // SliverToBoxAdapter(child: _Divider()),

                // ── 5. Food categories ──────────────────────────────────
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _StickyDelegate(
                    height: 100.h,
                    child: Container(
                      color: _T.surface,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsets.fromLTRB(16.w, 12.h, 0, 8.h),
                            child: Text(
                              "What's on your mind?",
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w700,
                                color: _T.text,
                              ),
                            ),
                          ),
                          Expanded(child: _buildFoodCategories()),
                        ],
                      ),
                    ),
                  ),
                ),

                // SliverToBoxAdapter(child: _Divider()),

                // ── 6. Order type tabs (sticky) ─────────────────────────
                SliverPersistentHeader(
                  key: _orderTypeKey,
                  pinned: false,
                  delegate: _StickyDelegate(
                    height: _showOrderTypeHint ? 88.h : 62.h,
                    child: Container(
                      color: _T.surface,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 16.w,
                              vertical: 10.h,
                            ),
                            child: _buildOrderTypeTabs(),
                          ),
                          if (_showOrderTypeHint)
                            AnimatedOpacity(
                              duration: const Duration(milliseconds: 300),
                              opacity: _showOrderTypeHint ? 1 : 0,
                              child: Padding(
                                padding: EdgeInsets.only(bottom: 6.h),
                                child: Text(
                                  '👆 Please select an order type',
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    color: Colors.red.shade600,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          // Divider(height: 1, color: _T.border),
                        ],
                      ),
                    ),
                  ),
                ),

                // ── 7. Filter chips ─────────────────────────────────────
                // SliverPersistentHeader(
                //   pinned: false,
                //   delegate: _StickyDelegate(
                //     height: 50.h,
                //     child: Container(
                //       color: _T.surface,
                //       child: _buildFilterChips(),
                //     ),
                //   ),
                // ),
                //
                // SliverToBoxAdapter(child: SizedBox(height: 4.h)),
                //
                // // ── 8. Offer filter strip ───────────────────────────────
                // SliverToBoxAdapter(child: _buildOfferStrip()),

                // ── 9. Restaurant list header ───────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 20.h, 16.w, 4.h),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Restaurants Near You',
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w700,
                            color: _T.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── 10. Restaurant cards ────────────────────────────────
                SliverToBoxAdapter(child: _buildRestaurantList()),

                SliverToBoxAdapter(child: SizedBox(height: 32.h)),
              ],
            ),

            // ── Update banner ───────────────────────────────────────────
            if (_updateAvailable)
              Positioned(
                left: 16.w,
                right: 16.w,
                bottom: 16.h,
                child: SafeArea(child: _buildUpdateBanner()),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroBanner() {
    return SizedBox.expand(
      child: Stack(
        fit: StackFit.expand,
        children: [
          /// 🔹 Background (Ad / Video)
          _isLoggedIn
              ? (homepageAds.isEmpty
                    ? Container(color: const Color(0xFFCCCCCC))
                    : BannerAdvertisement(
                        ads: homepageAds,
                        height: _bannerHeight,
                      ))
              : const VideoPreviewContainer(),

          /// 🔹 Gradient overlay
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x99000000), // slightly stronger for readability
                  Color(0x33000000),
                  Colors.transparent,
                ],
              ),
            ),
          ),

          /// 🔹 Top Content (SafeArea prevents notch overlap)
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),

                  /// 📍 Location + Notification Row
                  Row(
                    children: [
                      Expanded(
                        child: _buildLocationContent(
                          isDark: false, // white text
                          isExpanded: true, // bigger UI
                        ),
                      ),

                      /// 🔔 Notification Icon
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => NotificationScreen(),
                            ),
                          );
                        },
                        child: Container(
                          width: 36.w,
                          height: 36.w,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.notifications_none_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // SizedBox(height: 14.h),
                  //
                  // /// 🔍 Search Bar
                  // _BannerSearchBar(onChanged: _onSearchChanged),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollapsedBar() {
    return Row(
      children: [
        /// 📍 Location Section
        Expanded(
          child: _buildLocationContent(
            isDark: true, // dark text
            isExpanded: false, // compact UI
          ),
        ),

        SizedBox(width: 8.w),

        /// 🔔 Notification Icon
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => NotificationScreen()),
            );
          },
          child: Container(
            width: 36.w,
            height: 36.w,
            decoration: BoxDecoration(
              color: _T.primary.withOpacity(0.1), // better visibility
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              color: _T.primary,
              size: 20,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLocationContent({
    required bool isDark,
    required bool isExpanded,
  }) {
    return _isLoggedIn
        ? _buildAppBarContent(isDark: isDark, isExpanded: isExpanded)
        : _buildGuestAppBar(isDark: isDark, isExpanded: isExpanded);
  }

  Widget _buildAppBarContent({required bool isDark, required bool isExpanded}) {
    final color = isDark ? _T.text : Colors.white;
    final subColor = isDark ? _T.textMuted : Colors.white70;

    return GestureDetector(
      onTap: _changeLocation,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            Icons.location_on_rounded,
            color: color,
            size: isExpanded ? 18 : 16,
          ),
          SizedBox(width: isExpanded ? 6.w : 4.w),

          Expanded(
            child:
                // Column(
                //   crossAxisAlignment: CrossAxisAlignment.start,
                //   mainAxisSize: MainAxisSize.min,
                //   children: [
                // /// 👇 Show only in expanded (Hero)
                // if (isExpanded)
                //   Text(
                //     'Delivering to',
                //     style: TextStyle(fontSize: 10.sp, color: subColor),
                //   ),
                Text(
                  _currentLocation,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: isExpanded ? 14.sp : 13.sp,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
            //   ],
            // ),
          ),

          Icon(
            Icons.keyboard_arrow_down_rounded,
            color: color,
            size: isExpanded ? 18 : 20,
          ),
        ],
      ),
    );
  }

  Widget _buildGuestAppBar({required bool isDark, required bool isExpanded}) {
    final color = isDark ? _T.text : Colors.white;
    final subColor = isDark ? _T.textMuted : Colors.white70;

    return GestureDetector(
      onTap: () {
        // Navigate to login or location picker
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          /// 👇 Show title only in expanded (banner)
          if (isExpanded)
            Text(
              "Current Location",
              style: TextStyle(
                fontSize: 11.sp,
                fontWeight: FontWeight.w800,
                color: subColor,
              ),
            ),

          if (isExpanded) SizedBox(height: 2.h),

          /// 🔄 Loading State
          if (_isGuestLocationLoading)
            Row(
              children: [
                SizedBox(
                  width: isExpanded ? 14.w : 12.w,
                  height: isExpanded ? 14.w : 12.w,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: color,
                  ),
                ),
                SizedBox(width: 6.w),
                Text(
                  "Fetching location...",
                  style: TextStyle(
                    fontSize: isExpanded ? 12.sp : 11.sp,
                    color: color,
                  ),
                ),
              ],
            )
          /// 📍 Location State
          else
            Row(
              children: [
                Expanded(
                  child: Text(
                    _currentLocation.isNotEmpty
                        ? _currentLocation
                        : "Select Location",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: isExpanded ? 13.sp : 12.sp,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),

                SizedBox(width: 4.w),

                Icon(
                  Icons.location_on_rounded,
                  color: color,
                  size: isExpanded ? 18 : 16,
                ),
              ],
            ),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // FOOD CATEGORIES
  // ══════════════════════════════════════════════════════════════════════════

  Widget _buildFoodCategories() {
    if (isCategoriesLoading) return const CategorySkeleton();
    if (categories.isEmpty) {
      return Center(
        child: Text(
          'No categories available',
          style: TextStyle(fontSize: 12.sp, color: _T.textMuted),
        ),
      );
    }

    final bool hasMore = categories.length > 10;
    final int visibleCount = hasMore ? 10 : categories.length;
    const double dia = 48.0;

    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      itemCount: visibleCount + 1 + (hasMore ? 1 : 0),
      separatorBuilder: (_, __) => SizedBox(width: 14.w),
      itemBuilder: (context, index) {
        final isAll = index == 0;
        final isViewAll = hasMore && index == visibleCount + 1;
        final isSelected = selectedCategoryIndex == index;

        if (isViewAll) {
          return _CategoryItem(
            dia: dia,
            isSelected: false,
            label: 'More',
            onTap: _showAllCategoriesBottomSheet,
            child: const Icon(
              Icons.grid_view_rounded,
              size: 22,
              color: _T.textMuted,
            ),
          );
        }

        final item = isAll ? null : categories[index - 1];
        return _CategoryItem(
          dia: dia,
          isSelected: isSelected,
          label: isAll ? 'All' : item!.name,
          child: isAll
              ? Icon(
                  Icons.grid_view_rounded,
                  size: 22,
                  color: isSelected ? AppColors.primary : _T.textMuted,
                )
              : (item!.image != null
                    ? Image.network(
                        item.image!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.fastfood, size: 22),
                      )
                    : const Icon(Icons.fastfood, size: 22)),
          onTap: () => setState(() {
            selectedCategoryIndex = index;
            selectedCategoryVendorIds = isAll ? null : item!.vendorIds;
          }),
        );
      },
    );
  }

  void _showAllCategoriesBottomSheet() {
    showModalBottomSheet(
      backgroundColor: _T.surface,
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) {
        final remaining = categories.skip(10).toList();
        final sheetH = MediaQuery.of(ctx).size.height * 0.6;
        return SafeArea(
          child: Container(
            height: sheetH,
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'All Categories',
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () => Navigator.pop(ctx),
                      borderRadius: BorderRadius.circular(20.r),
                      child: Container(
                        padding: EdgeInsets.all(6.w),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          // color: _T.bg,
                          color: Colors.white,
                        ),
                        child: Icon(Icons.close, size: 20.sp, color: _T.text),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16.h),
                Expanded(
                  child: GridView.builder(
                    itemCount: remaining.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      crossAxisSpacing: 12.w,
                      mainAxisSpacing: 12.h,
                      childAspectRatio: 0.75,
                    ),
                    itemBuilder: (_, i) {
                      final item = remaining[i];
                      return InkWell(
                        onTap: () {
                          Navigator.pop(ctx);
                          setState(() {
                            selectedCategoryIndex =
                                categories.indexOf(item) + 1;
                            selectedCategoryVendorIds = item.vendorIds;
                          });
                        },
                        child: Column(
                          children: [
                            Container(
                              width: 56.h,
                              height: 56.h,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _T.bg,
                              ),
                              child: ClipOval(
                                child: item.image != null
                                    ? Image.network(
                                        item.image!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(Icons.fastfood),
                                      )
                                    : const Icon(Icons.fastfood),
                              ),
                            ),
                            SizedBox(height: 6.h),
                            Text(
                              item.name,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // ORDER TYPE TABS
  // ══════════════════════════════════════════════════════════════════════════

  Widget _buildOrderTypeTabs() {
    return ValueListenableBuilder<String?>(
      valueListenable: selectedOrderTypeNotifier,
      builder: (_, selected, __) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: _highlightOrderTabs
              ? BoxDecoration(
                  border: Border.all(color: Colors.red, width: 1.5),
                  borderRadius: BorderRadius.circular(12.r),
                )
              : null,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: RestaurentsHelper.orderTabs.map((tab) {
                final type = tab['type'] as String;
                final isSelected = selected == type;

                return GestureDetector(
                  onTap: () => _handleOrderTypeSelection(type),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeInOut,
                    margin: EdgeInsets.only(right: 8.w),
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w, // 👈 important for scroll look
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : _T.surface,
                      borderRadius: BorderRadius.circular(10.r),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : _T.border,
                        width: isSelected ? 0 : 1.5,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: _T.primary.withOpacity(0.28),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : [],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min, // 👈 important
                      children: [
                        Icon(
                          tab['icon'] as IconData,
                          size: 16.sp,
                          color: isSelected ? Colors.white : _T.textMuted,
                        ),
                        SizedBox(width: 6.w),
                        Text(
                          tab['label'] as String,
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? Colors.white : _T.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // FILTER CHIPS
  // ══════════════════════════════════════════════════════════════════════════

  Widget _buildFilterChips() {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      itemCount: RestaurentsHelper.filters.length,
      separatorBuilder: (_, __) => SizedBox(width: 8.w),
      itemBuilder: (_, i) {
        final f = RestaurentsHelper.filters[i];
        final isSelected = _activeFilterIndex == i;
        return GestureDetector(
          onTap: () {
            setState(() => _activeFilterIndex = isSelected ? -1 : i);
            if (f['label'] == 'Filters') _openFilterBottomSheet();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: isSelected ? _T.text : _T.surface,
              borderRadius: BorderRadius.circular(8.r),
              border: Border.all(
                color: isSelected ? _T.text : _T.border,
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  f['icon'] as IconData,
                  size: 14.sp,
                  color: isSelected ? Colors.white : _T.textMuted,
                ),
                SizedBox(width: 5.w),
                Text(
                  f['label'] as String,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : _T.textMuted,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Offer strip ───────────────────────────────────────────────────────────
  Widget _buildOfferStrip() {
    return SizedBox(
      height: 68.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        itemCount: RestaurentsHelper.offers.length,
        separatorBuilder: (_, __) => SizedBox(width: 10.w),
        itemBuilder: (_, i) {
          final o = RestaurentsHelper.offers[i];
          return Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(o['c1'] as int), Color(o['c2'] as int)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  o['title'] as String,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  o['sub'] as String,
                  style: TextStyle(
                    fontSize: 10.sp,
                    color: Colors.white70,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── Restaurant list ───────────────────────────────────────────────────────
  Widget _buildRestaurantList() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: selectedOrderType == 'catering'
          ? CateringsPage(key: const ValueKey('catering'))
          : NearbyRestaurentBannersWidget(
              key: ValueKey(
                '${_getApiOrderType()}-${selectedCategoryVendorIds?.join(',')}-$searchText',
              ),
              orderType: _getApiOrderType(),
              categoryVendorIds: selectedCategoryVendorIds,
              searchQuery: searchText,
              onOrderTypeRequired: _focusOrderTypeSelection,
            ),
    );
  }

  // ── Update banner ─────────────────────────────────────────────────────────
  Widget _buildUpdateBanner() {
    return Container(
      decoration: BoxDecoration(
        color: _T.surface,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20.r,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: _T.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.all(14.w),
            child: Row(
              children: [
                Container(
                  width: 44.r,
                  height: 44.r,
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: const Icon(
                    Icons.system_update_rounded,
                    color: Colors.red,
                    size: 24,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    'New Update Available',
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: _T.border),
          TextButton(
            onPressed: _startFlexibleUpdate,
            style: TextButton.styleFrom(
              minimumSize: Size.fromHeight(48.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(16.r),
                  bottomRight: Radius.circular(16.r),
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'UPDATE NOW',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                    color: Colors.red,
                  ),
                ),
                SizedBox(width: 8.w),
                const Icon(Icons.download_rounded, color: Colors.red, size: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Filter bottom sheet ───────────────────────────────────────────────────
  void _openFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.92,
        child: Container(
          decoration: BoxDecoration(
            color: _T.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
          ),
          child: const FilterBottomSheet(),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// CATEGORY ITEM  (small, reusable)
// ══════════════════════════════════════════════════════════════════════════════
class _CategoryItem extends StatelessWidget {
  final double dia;
  final bool isSelected;
  final String label;
  final Widget child;
  final VoidCallback onTap;

  const _CategoryItem({
    required this.dia,
    required this.isSelected,
    required this.label,
    required this.child,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: dia,
            height: dia,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSelected ? _T.primaryLight : _T.bg,
              border: isSelected
                  ? Border.all(color: AppColors.primary, width: 2)
                  : null,
            ),
            child: ClipOval(child: child),
          ),
          SizedBox(height: 4.h),
          SizedBox(
            width: dia + 8,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.sp,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? AppColors.primary : _T.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// SEARCH BAR  (white, used inside the sticky header)
// ══════════════════════════════════════════════════════════════════════════════
class _SearchBar extends StatelessWidget {
  final ValueChanged<String> onChanged;

  const _SearchBar({required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44.h,
      width: double.infinity,
      child: TextField(
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: TextStyle(
          fontSize: 14.sp,
          color: _T.text,
          fontWeight: FontWeight.w500,
        ),
        cursorColor: _T.primary,

        decoration: InputDecoration(
          hintText: 'Search restaurants, cuisines...',

          // ✅ Makes it look like a container
          filled: true,
          fillColor: _T.bg,

          // ✅ Rounded border like container
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: BorderSide(color: _T.border, width: 1.5),
          ),

          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: BorderSide(color: _T.border, width: 1.5),
          ),

          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: BorderSide(color: _T.primary, width: 1.5),
          ),

          // ✅ Icon inside field
          prefixIcon: Icon(
            Icons.search_rounded,
            color: _T.textLight,
            size: 20.sp,
          ),

          // spacing fix
          contentPadding: EdgeInsets.symmetric(vertical: 0),

          hintStyle: TextStyle(color: _T.textLight, fontSize: 13.sp),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// NEARBY RESTAURANTS WIDGET
// ══════════════════════════════════════════════════════════════════════════════
class NearbyRestaurentBannersWidget extends StatefulWidget {
  final String? orderType;
  final List<int>? categoryVendorIds;
  final String? searchQuery;
  final VoidCallback? onOrderTypeRequired;

  const NearbyRestaurentBannersWidget({
    super.key,
    this.orderType,
    this.categoryVendorIds,
    this.searchQuery,
    this.onOrderTypeRequired,
  });

  @override
  State<NearbyRestaurentBannersWidget> createState() =>
      _NearbyRestaurentBannersWidgetState();
}

class _NearbyRestaurentBannersWidgetState
    extends State<NearbyRestaurentBannersWidget> {
  late Future<List<Restaurent_Banner>> _future;

  @override
  void initState() {
    super.initState();
    _future = Authservice().fetchnearbyresturents();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Restaurent_Banner>>(
      future: _future,
      builder: (_, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const RestaurantsSkeleton();
        }
        if (snap.hasError) {
          return _state(Icons.error_outline, 'Error loading restaurants');
        }
        if (!snap.hasData || snap.data!.isEmpty) {
          return _state(Icons.location_off, 'No nearby restaurants');
        }

        final filtered = snap.data!.where((b) {
          final matchType =
              widget.orderType == null ||
              b.orderTypes.contains(widget.orderType);
          final matchCat =
              widget.categoryVendorIds == null ||
              widget.categoryVendorIds!.contains(b.vendorId);
          final matchSearch =
              (widget.searchQuery ?? '').trim().isEmpty ||
              b.companyName.toLowerCase().contains(
                widget.searchQuery!.toLowerCase(),
              );
          return matchType && matchCat && matchSearch;
        }).toList();

        if (filtered.isEmpty) {
          return _state(Icons.search_off, 'No restaurants match your filter');
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          itemCount: filtered.length,
          separatorBuilder: (_, __) => SizedBox(height: 14.h),
          itemBuilder: (_, i) => _RestaurantCard(
            banner: filtered[i],
            orderType: widget.orderType,
            onOrderTypeRequired: widget.onOrderTypeRequired,
          ),
        );
      },
    );
  }

  Widget _state(IconData icon, String msg) {
    return SizedBox(
      height: 200.h,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 38.sp, color: _T.textLight),
            SizedBox(height: 10.h),
            Text(
              msg,
              style: TextStyle(fontSize: 13.sp, color: _T.textMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// RESTAURANT CARD
// ══════════════════════════════════════════════════════════════════════════════
class _RestaurantCard extends StatelessWidget {
  final Restaurent_Banner banner;
  final String? orderType;
  final VoidCallback? onOrderTypeRequired;

  const _RestaurantCard({
    required this.banner,
    this.orderType,
    this.onOrderTypeRequired,
  });

  @override
  Widget build(BuildContext context) {
    final double screenH = MediaQuery.of(context).size.height;
    final double cardH = (screenH * 0.28).clamp(200.0, 260.0);
    final double imgH = cardH * 0.58;

    return GestureDetector(
      onTap: () {
        if (orderType == null) {
          onOrderTypeRequired?.call();
          return;
        }
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MenuScreen(vendorId: banner.vendorId),
          ),
        );
      },
      child: Container(
        height: cardH,
        decoration: BoxDecoration(
          color: _T.surface,
          borderRadius: BorderRadius.circular(_T.cardRadius.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.07),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Image ──────────────────────────────────────────────────
            SizedBox(
              height: imgH,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(_T.cardRadius.r),
                    ),
                    child: banner.companyBanner.isNotEmpty
                        ? Image.network(
                            banner.companyBanner,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _placeholder(),
                          )
                        : _placeholder(),
                  ),
                  // Gradient overlay
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    height: imgH * 0.5,
                    child: ClipRRect(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(_T.cardRadius.r),
                      ),
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0x66000000)],
                          ),
                        ),
                      ),
                    ),
                  ),

                  if ((banner.ratings) >= 4.0)
                    Positioned(
                      top: 8.h,
                      left: 10.w,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star_rounded,
                              color: _T.primary,
                              size: 11.sp,
                            ),
                            SizedBox(width: 3.w),
                            Text(
                              'Top Rated',
                              style: TextStyle(
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w700,
                                color: _T.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // ── Info ───────────────────────────────────────────────────
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Name + rating
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            banner.companyName.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700,
                              color: _T.text,
                            ),
                          ),
                        ),
                        if ((banner.ratings) > 0) ...[
                          SizedBox(width: 8.w),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 6.w,
                              vertical: 3.h,
                            ),
                            decoration: BoxDecoration(
                              color: _T.green,
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  color: Colors.white,
                                  size: 11,
                                ),
                                SizedBox(width: 2.w),
                                Text(
                                  banner.ratings.toString(),
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),

                    // Cuisine type + distance
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            banner.type,
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: _T.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        _dot(),
                        Text(
                          Distancehelpermethod.formatDistance(banner.distance),
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: _T.textMuted,
                          ),
                        ),
                        if (banner.position.isNotEmpty) ...[
                          _dot(),
                          Flexible(
                            child: Text(
                              '${banner.position[0].toUpperCase()}'
                              '${banner.position.substring(1).toLowerCase()}',
                              style: TextStyle(
                                fontSize: 11.sp,
                                color: const Color(0xFF6C63FF),
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),

                    // Address
                    Text(
                      '${banner.addressLine}, ${banner.city}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.sp, color: _T.textLight),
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

  Widget _dot() => Padding(
    padding: EdgeInsets.symmetric(horizontal: 5.w),
    child: Container(
      width: 3,
      height: 3,
      decoration: const BoxDecoration(
        color: _T.textLight,
        shape: BoxShape.circle,
      ),
    ),
  );

  Widget _placeholder() => Container(
    color: _T.bg,
    child: Center(
      child: Icon(Icons.restaurant_rounded, size: 32.sp, color: _T.textLight),
    ),
  );
}

// ══════════════════════════════════════════════════════════════════════════════
// STICKY SLIVER DELEGATE
// ══════════════════════════════════════════════════════════════════════════════
class _StickyDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final Widget child;

  const _StickyDelegate({required this.height, required this.child});

  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext ctx, double shrink, bool overlaps) =>
      SizedBox.expand(child: child);

  @override
  bool shouldRebuild(covariant _StickyDelegate old) =>
      height != old.height || child != old.child;
}

// ══════════════════════════════════════════════════════════════════════════════
// FILTER BOTTOM SHEET
// ══════════════════════════════════════════════════════════════════════════════
class FilterBottomSheet extends StatefulWidget {
  final int initialTab;
  const FilterBottomSheet({super.key, this.initialTab = 0});

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  int _sel = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _header(),
        Expanded(
          child: Row(
            children: [
              _leftMenu(),
              Expanded(child: _rightContent()),
            ],
          ),
        ),
        _footer(),
      ],
    );
  }

  Widget _header() => Padding(
    padding: EdgeInsets.all(16.w),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Filters & Sorting',
          style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w700),
        ),
        GestureDetector(
          onTap: () => setState(() => _sel = 0),
          child: Text(
            'Clear all',
            style: TextStyle(
              fontSize: 13.sp,
              color: _T.green,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _leftMenu() => Container(
    width: 90.w,
    color: _T.bg,
    child: ListView.builder(
      itemCount: RestaurentsHelper.menu.length,
      itemBuilder: (_, i) {
        final sel = _sel == i;
        return InkWell(
          onTap: () => setState(() => _sel = i),
          child: Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: sel ? _T.surface : Colors.transparent,
              border: Border(
                left: BorderSide(
                  color: sel ? _T.primary : Colors.transparent,
                  width: 3,
                ),
              ),
            ),
            child: Text(
              RestaurentsHelper.menu[i],
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: sel ? FontWeight.w700 : FontWeight.w400,
                color: sel ? _T.text : _T.textMuted,
              ),
            ),
          ),
        );
      },
    ),
  );

  Widget _rightContent() {
    switch (_sel) {
      case 0:
        return _panel('Time', [
          _chip(Icons.schedule_rounded, 'Schedule'),
          _chip(Icons.flash_on_rounded, 'Near & Fast'),
        ]);
      case 1:
        return _panel('Restaurant Rating', [
          _chip(Icons.star_rounded, 'Rated 3.5+'),
          _chip(Icons.star_rounded, 'Rated 4.0+'),
        ]);
      case 2:
        return _panel('Offers', [
          _chip(Icons.local_offer_rounded, 'Buy 1 Get 1'),
          _chip(Icons.percent_rounded, 'Deals of the Day'),
        ]);
      case 3:
        return _panel('Dish Price', [
          _chip(Icons.currency_rupee_rounded, 'Under ₹150'),
          _chip(Icons.currency_rupee_rounded, 'Under ₹250'),
          _chip(Icons.currency_rupee_rounded, 'Under ₹500'),
        ]);
      case 4:
        return _panel('Trust Markers', [
          _chip(Icons.verified_rounded, 'Hygiene Rated'),
          _chip(Icons.verified_user_rounded, 'Trusted Seller'),
        ]);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _panel(String title, List<Widget> chips) => Padding(
    padding: EdgeInsets.all(16.w),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
        ),
        SizedBox(height: 14.h),
        Wrap(spacing: 10.w, runSpacing: 10.h, children: chips),
      ],
    ),
  );

  Widget _chip(IconData icon, String label) => Container(
    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
    decoration: BoxDecoration(
      border: Border.all(color: _T.border, width: 1.5),
      borderRadius: BorderRadius.circular(10.r),
      color: _T.surface,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14.sp, color: _T.green),
        SizedBox(width: 6.w),
        Text(
          label,
          style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w500),
        ),
      ],
    ),
  );

  Widget _footer() => Padding(
    padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 20.h),
    child: Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: _T.border),
              padding: EdgeInsets.symmetric(vertical: 12.h),
            ),
            child: const Text('Close'),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: _T.primary,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(vertical: 12.h),
            ),
            child: const Text('Show results'),
          ),
        ),
      ],
    ),
  );
}

// ══════════════════════════════════════════════════════════════════════════════
// SEARCH BAR HEADER DELEGATE  (kept for external compatibility)
// ══════════════════════════════════════════════════════════════════════════════
class SearchBarHeaderDelegate extends SliverPersistentHeaderDelegate {
  final ValueChanged<String> onSearchChanged;
  final VoidCallback? onFilterPressed;
  final double height;

  const SearchBarHeaderDelegate({
    required this.onSearchChanged,
    required this.height,
    this.onFilterPressed,
  });

  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext ctx, double shrink, bool overlaps) {
    return Container(
      color: _T.surface,
      padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 10.h),
      child: _SearchBar(onChanged: onSearchChanged),
    );
  }

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate old) => true;
}
