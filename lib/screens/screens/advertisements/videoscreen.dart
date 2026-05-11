import 'package:maamaas/Services/App_color_service/app_colours.dart';
import '../../../Services/Auth_service/promotion_services_Authservice.dart';
import '../../../Models/promotions_model/promotions_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:share_plus/share_plus.dart';
import '../../../widgets/signinrequired.dart';
import 'package:flutter/material.dart';
import '../../foodmainscreen.dart';
import 'enquiryscreen.dart';
import 'dart:async';
import 'dart:io';

class ReelsScreen extends StatefulWidget {
  const ReelsScreen({super.key});

  @override
  ReelsScreenState createState() => ReelsScreenState();
}

class ReelsScreenState extends State<ReelsScreen> {
  final PageController _pageController = PageController();
  final Map<int, VideoPlayerController> _videoControllers = {};
  final Map<int, int> _imageDisplayTime = {};

  Timer? _autoScrollTimer;

  List<Campaign> campaigns = [];
  bool isLoading = true;
  int _currentPage = 0;

  Interest? _selectedInterest; // null = ALL
  // List<Interest> _allInterests = Interest.values;
  List<Interest> _allInterests = [];

  final Map<int, int> _watchDuration = {};
  DateTime? _videoStartTime;
  // final Set<int> _likedVideos = {};
  final Set<int> _sentCampaignAnalytics = {};
  final Set<int> _likedCampaigns = {};

  final Map<Interest, IconData> _interestIcons = {
    Interest.JOBS: Icons.work,
    Interest.FOOD: Icons.fastfood,
    Interest.EDUCATION: Icons.school,
    Interest.OFFERS: Icons.local_offer,
    Interest.REAL_ESTATE: Icons.home_work,
    Interest.ONLINE_COURSES: Icons.menu_book,
    Interest.BAKERY: Icons.cake,
    Interest.HEALTH: Icons.health_and_safety,
    Interest.TRAVEL: Icons.flight,
    Interest.ENTERTAINMENT: Icons.movie,
  };

  @override
  void initState() {
    super.initState();
    _fetchCampaigns();
  }

  @override
  void deactivate() {
    pauseAllVideos();
    super.deactivate();
  }

  void pauseAllVideos() {
    for (final controller in _videoControllers.values) {
      if (controller.value.isPlaying) {
        controller.pause();
      }
    }
  }

  void resumeCurrentVideo() {
    final controller = _videoControllers[_currentPage];
    if (controller != null && !controller.value.isPlaying) {
      controller.play();
    }
  }

  Future<void> _fetchCampaigns() async {
    if (!mounted) return;

    setState(() => isLoading = true);

    _autoScrollTimer?.cancel();
    _imageDisplayTime.clear();
    _videoControllers.forEach((_, c) => c.dispose());
    _videoControllers.clear();
    _currentPage = 0;

    if (_pageController.hasClients) {
      _pageController.jumpToPage(0);
    }

    try {
      final result = await promotion_Authservice.fetchcampaign();

      /// ✅ STEP 1: FILTER ONLY BASE CONDITIONS (NOT INTEREST)
      final baseCampaigns = result.where((campaign) {
        return campaign.addDisplayPosition == AddDisplayPosition.ADD_SCREEN &&
            campaign.medium == Medium.APP;
      }).toList();

      /// ✅ STEP 2: EXTRACT ALL INTERESTS FROM FULL DATA
      final Set<Interest> interestSet = {};
      for (final campaign in baseCampaigns) {
        if (campaign.interests != null) {
          interestSet.addAll(campaign.interests!);
        }
      }
      _allInterests = interestSet.toList();

      /// ✅ STEP 3: APPLY INTEREST FILTER SEPARATELY
      campaigns = baseCampaigns.where((campaign) {
        if (_selectedInterest != null) {
          return campaign.interests?.contains(_selectedInterest) ?? false;
        }
        return true;
      }).toList();

      // ✅ CORRECT PLACE
      if (campaigns.isNotEmpty) {
        _videoStartTime = DateTime.now();
      }

      _likedCampaigns.clear();

      for (final campaign in campaigns) {
        final id = campaign.campaignId;

        if (campaign.likedByCurrentUser == true) {
          _likedCampaigns.add(id);
        }
      }

      // final Set<Interest> interestSet = {};

      for (final campaign in campaigns) {
        if (campaign.interests != null) {
          interestSet.addAll(campaign.interests!);
        }
      }

      _allInterests = interestSet.toList();

      if (campaigns.isNotEmpty &&
          (campaigns.first.mediaType ?? '').toLowerCase() == "video") {
        await _initializeVideo(0);
      }

      _startAutoScrollTimer();
    } catch (e) {
      debugPrint("❌ Campaign API Error: $e");
    }

    if (mounted) {
      setState(() => isLoading = false);
    }
  }

  void _startAutoScrollTimer() {
    _autoScrollTimer?.cancel();

    _autoScrollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      if (campaigns.isEmpty) return;
      if (_currentPage >= campaigns.length) return;

      final campaign = campaigns[_currentPage];

      if ((campaign.mediaType ?? '').toLowerCase() == "image") {
        final elapsed = _getPlaybackTime();
        if (elapsed >= 5) {
          _nextPage();
        }
      }
    });
  }

  num _getPlaybackTime() {
    if (campaigns.isEmpty || _currentPage >= campaigns.length) {
      return 0;
    }

    final campaign = campaigns[_currentPage];

    if ((campaign.mediaType ?? '').toLowerCase() == 'video') {
      final controller = _videoControllers[_currentPage];
      return controller?.value.position.inSeconds ?? 0;
    }

    // ✅ IMAGE LOGIC
    _imageDisplayTime[_currentPage] =
        (_imageDisplayTime[_currentPage] ?? 0) + 1;

    final seconds = _imageDisplayTime[_currentPage]!;

    // 🔥 TRIGGER ANALYTICS at 4 sec
    if (seconds == 4) {
      _sendAnalytics(_currentPage);
    }

    return seconds;
  }

  void _nextPage() {
    if (_currentPage < campaigns.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _pageController.jumpToPage(0);
    }
  }

  Future<void> _initializeVideo(int index) async {
    final url = campaigns[index].imageUrl ?? '';

    if (!isVideo(url)) return;
    if (_videoControllers.containsKey(index)) return;

    final controller = VideoPlayerController.networkUrl(Uri.parse(url));

    await controller.initialize();
    controller
      ..setLooping(false)
      ..play();

    _videoControllers[index] = controller;
    setState(() {});
  }

  void _pauseVideo(int index) {
    final controller = _videoControllers[index];
    if (controller != null) {
      controller.pause();
      controller.seekTo(Duration.zero);
    }
  }

  int _calculateWatchDuration(int index) {
    if (_videoStartTime == null) return 0;

    final seconds = DateTime.now().difference(_videoStartTime!).inSeconds;

    _watchDuration[index] = seconds;
    return seconds;
  }

  double _calculateScrollDepth(int index) {
    final controller = _videoControllers[index];

    if (controller == null || !controller.value.isInitialized) {
      return 0;
    }

    final total = controller.value.duration.inSeconds;
    final watched = controller.value.position.inSeconds;

    if (total == 0) return 0;

    return (watched / total) * 100;
  }

  double _calculateImageScrollDepth(int index) {
    final watched = _imageDisplayTime[index] ?? 0;
    return (watched / 5) * 100;
  }

  Future<Map<String, dynamic>> _buildPayload(int campaignId) async {
    final prefs = await SharedPreferences.getInstance();
    final customerId = prefs.getString('customerId');
    String deviceType;

    if (Platform.isAndroid) {
      deviceType = "ANDROID";
    } else if (Platform.isIOS) {
      deviceType = "IOS";
    } else {
      deviceType = "UNKNOWN";
    }

    return {
      "campaignId": campaignId,
      "customerId": customerId,
      "deviceType": deviceType,
    };
  }

  Future<void> _sendAnalytics(int index) async {
    if (campaigns.isEmpty || index >= campaigns.length) return;

    final campaign = campaigns[index];

    if (_sentCampaignAnalytics.contains(campaign.campaignId)) return;

    // ✅ Immediately update UI (IMPORTANT)
    setState(() {
      campaign.viewedByCurrentUser = true;
      campaign.viewsCount = (campaign.viewsCount ?? 0) + 1;
    });

    final isVideoMedia = isVideo(campaign.imageUrl);

    final duration = _calculateWatchDuration(index);

    final scrollDepth = isVideoMedia
        ? _calculateScrollDepth(index)
        : _calculateImageScrollDepth(index);

    final payload = await _buildPayload(campaign.campaignId);

    payload.addAll({
      "distanceKm": 0,
      "durationSeconds": duration,
      "scrollDepthPercent": scrollDepth.clamp(0, 100).toInt(),
    });

    try {
      await promotion_Authservice.sendViewAnalytics(payload);

      _sentCampaignAnalytics.add(campaign.campaignId);

      debugPrint("✅ Analytics Sent: $payload");
    } catch (e) {
      debugPrint("❌ Analytics Error: $e");
    }
  }

  @override
  void dispose() {
    _sendAnalytics(_currentPage); // send last viewed reel

    _autoScrollTimer?.cancel();
    for (final c in _videoControllers.values) {
      c.dispose();
    }
    _videoControllers.clear();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: _buildCategoryBar(),
      body: AuthGuard(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : campaigns.isEmpty
            ? _buildEmptyState() // 👈 ADD THIS
            : PageView.builder(
                scrollDirection: Axis.vertical,
                controller: _pageController,
                itemCount: campaigns.length,
                onPageChanged: (index) async {
                  // ✅ Send analytics for previous item
                  await _sendAnalytics(_currentPage);

                  _pauseVideo(_currentPage);

                  _currentPage = index;

                  // ✅ Reset timer
                  _videoStartTime = DateTime.now();

                  await _initializeVideo(index);
                },
                itemBuilder: (_, index) =>
                    _buildMediaItem(campaigns[index], index),
              ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.hourglass_empty, size: 60, color: Colors.grey),
          const SizedBox(height: 12),
          const Text(
            "No campaigns available",
            style: TextStyle(
              fontSize: 18,
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Please check back later",
            style: TextStyle(fontSize: 14, color: Colors.white54),
          ),
          const SizedBox(height: 20),

          /// 🔄 Retry Button (Optional)
          ElevatedButton(
            onPressed: _fetchCampaigns,
            child: const Text("Retry"),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildCategoryBar() {
    return AppBar(
      backgroundColor: Colors.white,
      toolbarHeight: 90,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: Colors.black,
          size: 20,
        ),
        onPressed: () => Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => MainScreenfood()),
          (r) => false,
        ),
      ),
      title: SizedBox(
        height: 70,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            // ALL button
            _buildInterestItem(null, "All"),

            // Dynamic Enum buttons
            ..._allInterests.map((interest) {
              return _buildInterestItem(
                interest,
                interest.name.replaceAll("_", " "),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildInterestItem(Interest? interest, String title) {
    final bool selected = _selectedInterest == interest;

    return GestureDetector(
      onTap: () {
        setState(() => _selectedInterest = interest);
        _fetchCampaigns();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: selected
                  ? AppColors.primary
                  : Colors.grey.shade300,
              child: interest == null
                  ? const Icon(Icons.apps, color: Colors.black)
                  : Icon(
                      _interestIcons[interest] ?? Icons.category,
                      color: Colors.black,
                    ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: selected ? AppColors.primary : Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool isVideo(String? url) {
    if (url == null) return false;
    return url.toLowerCase().endsWith(".mp4") ||
        url.toLowerCase().contains(".mp4?");
  }

  Widget _buildMediaItem(Campaign campaign, int index) {
    final url = campaign.imageUrl ?? '';
    final video = isVideo(url);
    return Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: video
              ? _buildVideo(campaign, index)
              : Image.network(
                  url,
                  fit: BoxFit.contain,
                  width: double.infinity,
                  height: double.infinity,
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Icon(Icons.broken_image, size: 50),
                    );
                  },
                ),
        ),
        // 🔹 RIGHT ACTION BUTTONS
        Positioned(
          right: 16,
          bottom: 160,
          child: Column(
            children: [
              /// ❤️ LIKE
              Column(
                children: [
                  IconButton(
                    icon: Icon(
                      (campaign.likedByCurrentUser == true ||
                              _likedCampaigns.contains(campaign.campaignId))
                          ? Icons.favorite
                          : Icons.favorite_border,
                      color:
                          (campaign.likedByCurrentUser == true ||
                              _likedCampaigns.contains(campaign.campaignId))
                          ? Colors.red
                          : Colors.white,
                      size: 32,
                    ),
                    onPressed: () async {
                      // 🚫 Already liked → block API
                      if (campaign.likedByCurrentUser == true) {
                        debugPrint("🚫 Already liked");
                        return;
                      }

                      final payload = await _buildPayload(campaign.campaignId);

                      try {
                        await promotion_Authservice.sendLikeAnalytics(payload);

                        setState(() {
                          campaign.likedByCurrentUser = true;
                          campaign.likesCount = (campaign.likesCount ?? 0) + 1;
                        });
                      } catch (e) {
                        debugPrint("❌ Like API Error: $e");
                      }
                    },
                  ),
                  Text(
                    "${campaign.likesCount ?? 0}",
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              /// 👁 VIEWS
              // Column(
              //   children: [
              //     Icon(
              //       Icons.remove_red_eye,
              //       color: campaign.viewedByCurrentUser == true
              //           ? Colors
              //                 .green // 👈 highlighted
              //           : Colors.white,
              //       size: 28,
              //     ),
              //     const SizedBox(height: 4),
              //     Text(
              //       "${campaign.viewsCount ?? 0}",
              //       style: const TextStyle(color: Colors.white, fontSize: 12),
              //     ),
              //   ],
              // ),

              // const SizedBox(height: 16),

              /// 🔁 SHARE
              Column(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.share,
                      color: Colors.white,
                      size: 30,
                    ),
                    onPressed: () async {
                      String appLink;

                      if (Platform.isAndroid) {
                        appLink =
                        "https://play.google.com/store/apps/details?id=com.maamaas.app";
                      } else if (Platform.isIOS) {
                        appLink =
                        "https://apps.apple.com/us/app/maamaas/id6759244693"; // replace with your App Store ID
                      } else {
                        appLink = "https://maamaas.com"; // fallback (web/desktop)
                      }

                      final campaignLink =
                          "https://maamaas.com/campaign?id=${campaign.campaignId}";

                      final message =
                          "🔥 Check this campaign!\n\n"
                          "📲 Download App: $appLink\n"
                          "🔗 View Campaign: $campaignLink";

                      await Share.share(message);

                      final payload = await _buildPayload(campaign.campaignId);
                      await promotion_Authservice.sendShareAnalytics(payload);

                      setState(() {
                        campaigns[index].sharesCount =
                            (campaigns[index].sharesCount ?? 0) + 1;
                      });
                    },
                  ),
                  Text(
                    "${campaign.sharesCount ?? 0}",
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),

              // const SizedBox(height: 16),

              /// 🔖 SAVE
              /// 🔖 SAVE
              // Column(
              //   children: [
              //     IconButton(
              //       icon: Icon(
              //         _savedVideos.contains(index)
              //             ? Icons.bookmark
              //             : Icons.bookmark_border,
              //         color: Colors.white,
              //         size: 28,
              //       ),
              //       onPressed: () async {
              //         final payload = await _buildPayload(campaign.campaignId);
              //
              //         await promotion_Authservice.sendSaveAnalytics(payload);
              //
              //         setState(() {
              //           if (_savedVideos.contains(index)) {
              //             _savedVideos.remove(index);
              //             campaigns[index].savesCount =
              //                 (campaigns[index].savesCount ?? 1) - 1;
              //           } else {
              //             _savedVideos.add(index);
              //             campaigns[index].savesCount =
              //                 (campaigns[index].savesCount ?? 0) + 1;
              //           }
              //         });
              //       },
              //     ),
              //     Text(
              //       "${campaign.savesCount ?? 0}",
              //       style: const TextStyle(color: Colors.white, fontSize: 12),
              //     ),
              //   ],
              // ),
            ],
          ),
        ),

        // 🔹 CAMPAIGN INFO (Name + Description)
        Positioned(
          left: 16,
          right: 16,
          bottom: 40,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// Campaign Name
              Text(
                campaign.campaignName ?? '',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 6),

              /// Description
              Text(
                campaign.description ?? '',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
          ),
        ),

        // 🔹 ENQUIRY BUTTON
        if (campaign.goal == Goal.LEADS)
          Positioned(
            left: 16,
            right: 90,
            bottom: 120,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const EnquiryFormScreen()),
              ),
              child: const Text(
                "Get Enquiry",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildVideo(Campaign campaign, int index) {
    final controller = _videoControllers[index];

    if (controller == null || !controller.value.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }

    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: controller.value.size.width,
        height: controller.value.size.height,
        child: VideoPlayer(controller),
      ),
    );
  }
}
