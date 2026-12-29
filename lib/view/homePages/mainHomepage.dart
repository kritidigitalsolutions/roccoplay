import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:roccoplay/utils/service/meta_event_service.dart';
import 'package:roccoplay/utils/service/firebase_analytics_service.dart';
import 'package:roccoplay/utils/service/web_reload_helper.dart';
import 'package:roccoplay/widgets/ad_widget/banner_ad_widget.dart';
import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../view_model/content_controller/content_controller.dart';
import '../../view_model/primium_controller/premium_controller.dart';
import '../navbar/bottomNavbar.dart';
import '../navbar/downloads.dart';
import 'auto_slider.dart';
import 'upcoming_page.dart';
import '../reels/reels_page.dart';
import '../../widgets/home_slider_section.dart';
import '../search_pages/searchPage.dart';
import 'top_10_list.dart';
import '../premium/goPremium.dart';
import '../profile/profilePage.dart';
import '../../view_model/home_controller/home_controller.dart';
import '../../view_model/auth_controller/auth_controller.dart';
import '../../utils/notification_service.dart';

class MainHomePage extends StatefulWidget {
  const MainHomePage({super.key});

  @override
  State<MainHomePage> createState() => _MainHomePageState();
}

class _MainHomePageState extends State<MainHomePage> {
  late final HomeController controller;
  late final AuthController authController;
  late final PremiumController premiumController;
  late final ContentController contentController;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    contentController = Get.put(ContentController());
    controller = Get.put(HomeController());
    authController = Get.find<AuthController>();
    premiumController = Get.find<PremiumController>();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.updateIndexFromRoute();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  bool _isRefreshing = false;

  Future<void> _handleLogoClick() async {
    if (kIsWeb) {
      performWebReload();
      return;
    }

    final bool wasAlreadyOnHome = controller.selectedIndex.value == 0;

    if (!wasAlreadyOnHome) {
      controller.onItemTapped(0);
      return;
    }

    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }

    if (_isRefreshing) return;
    _isRefreshing = true;

    try {
      List<Future> refreshTasks = [
        contentController.fetchContent(),
        contentController.fetchCategories(),
        controller.fetchCompanyInfo(),
      ];

      if (authController.isLoggedIn.value) {
        refreshTasks.add(authController.getProfile());
        refreshTasks.add(premiumController.fetchAllSubscriptionStatus());
      }

      await Future.wait(refreshTasks);
    } finally {
      _isRefreshing = false;
    }
  }

  Future<void> _launchStoreUrl(String url) async {
    if (url.isEmpty) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final notificationService = NotificationService.to;

    return LayoutBuilder(builder: (context, constraints) {
      bool isWeb = constraints.maxWidth > 800;

      return Obx(
        () => PopScope(
          canPop: controller.selectedIndex.value == 0,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            if (controller.selectedIndex.value != 0) {
              controller.onItemTapped(0);
            }
          },
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: Container(
              decoration: isWeb
                  ? const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFF0F0F1A),
                          AppColors.black,
                        ],
                      ),
                    )
                  : const BoxDecoration(color: AppColors.black),
              child: Column(
                children: [
                  if (isWeb) _buildWebTopNavbar(controller, authController, notificationService),
                  Expanded(
                    child: Stack(
                      children: [
                        SafeArea(
                          child: IndexedStack(
                            index: controller.selectedIndex.value,
                            children: [
                              _buildHomeContent(
                                context,
                                controller,
                                authController,
                                contentController,
                                premiumController,
                                notificationService,
                                isWeb,
                              ),
                              const UpcomingPage(),
                              const ReelsPage(),
                              const DownloadsPage(),
                              ProfilePage(
                                onLogout: () {
                                  MetaEventService.instance.logout();
                                  FirebaseAnalyticsService.instance.logout();
                                  controller.logout();
                                  authController.setLoginStatus(false);
                                },
                              ),
                            ],
                          ),
                        ),
                        if (!isWeb)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: CustomBottomNavbar(
                              selectedIndex: controller.selectedIndex.value,
                              onItemTapped: (index) {
                                if (index == 4 && !authController.isLoggedIn.value) {
                                  Get.toNamed(AppRoutes.signIn);
                                  return;
                                }
                                controller.onItemTapped(index);
                              },
                              isLoggedIn: authController.isLoggedIn.value,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildWebTopNavbar(
    HomeController controller,
    AuthController authController,
    NotificationService notificationService,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.9),
        border: const Border(bottom: BorderSide(color: Colors.white10, width: 1)),
      ),
      child: Row(
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: _handleLogoClick,
              child: Image.asset('assets/images/roccoplay_logo.png', height: 45),
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: () => Get.to(() => const SearchPage()),
            icon: const Icon(Icons.search, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 15),
          _notificationIcon(notificationService),
          const SizedBox(width: 20),
          Obx(() {
            bool isLoggedIn = authController.isLoggedIn.value;
            return IconButton(
              icon: Icon(
                isLoggedIn ? Icons.account_circle : Icons.login,
                color: Colors.white,
              ),
              onPressed: () {
                if (isLoggedIn) {
                  controller.selectedIndex.value = 4;
                } else {
                  Get.toNamed(AppRoutes.signIn);
                }
              },
            );
          }),
        ],
      ),
    );
  }

  Widget _notificationIcon(NotificationService notificationService) {
    return Obx(() {
      int unreadCount = notificationService.notifications
          .where((n) => n['isRead'] == false)
          .length;
      return Stack(
        children: [
          IconButton(
            onPressed: () => Get.toNamed(AppRoutes.notifications),
            icon: const Icon(
              Icons.notifications_outlined,
              color: Colors.white,
              size: 28,
            ),
          ),
          if (unreadCount > 0)
            Positioned(
              right: 8,
              top: 8,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                child: Text(
                  unreadCount > 9 ? '9+' : '$unreadCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      );
    });
  }

  Widget _buildHomeContent(
    BuildContext context,
    HomeController controller,
    AuthController authController,
    ContentController contentController,
    PremiumController premiumController,
    NotificationService notificationService,
    bool isWeb,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isWeb)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: _handleLogoClick,
                    child: Image.asset('assets/images/roccoplay_logo.png', height: 40),
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Get.to(() => const SearchPage()),
                      icon: const Icon(Icons.search, color: Colors.white, size: 28),
                    ),
                    const SizedBox(width: 4),
                    _notificationIcon(notificationService),
                  ],
                ),
              ],
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              List<Future> refreshTasks = [
                contentController.fetchContent(),
                contentController.fetchCategories(),
              ];

              if (authController.isLoggedIn.value) {
                refreshTasks.add(authController.getProfile());
                refreshTasks.add(premiumController.fetchAllSubscriptionStatus());
              }

              await Future.wait(refreshTasks);
            },
            color: AppColors.buttonColor,
            child: SingleChildScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  Obx(() {
                    if (contentController.isLoading.value &&
                        contentController.categories.isEmpty) {
                      return SizedBox(
                        height: MediaQuery.of(context).size.height * 0.6,
                        child: const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.buttonColor,
                          ),
                        ),
                      );
                    }

                    final catMap = contentController.categoryContentMap;
                    final visibleCategories = contentController.categories
                        .where((cat) => cat.slug != 'trending')
                        .where((cat) {
                          final items = catMap[cat.slug];
                          return items != null && items.isNotEmpty;
                        })
                        .toList();

                    bool nextIsHorizontal = false;
                    final List<Widget> categoryWidgets = [];

                    for (int i = 0; i < visibleCategories.length; i++) {
                      final category = visibleCategories[i];
                      final categoryContent = catMap[category.slug]!;

                      final cleanSlug = category.slug
                          .toLowerCase()
                          .replaceAll(RegExp(r'[-_\s]'), '');
                      final cleanName = category.name
                          .toLowerCase()
                          .replaceAll(RegExp(r'[-_\s]'), '');
                      final isTop10 = cleanSlug == 'top10' ||
                          cleanName == 'top10' ||
                          category.layout == 'top10';

                      final bool isHorizontal;
                      if (isTop10) {
                        isHorizontal = true;
                        nextIsHorizontal = false;
                      } else {
                        isHorizontal = nextIsHorizontal;
                        nextIsHorizontal = !nextIsHorizontal;
                      }

                      Widget categoryWidget;
                      if (isTop10) {
                        categoryWidget = RepaintBoundary(
                          child: Column(
                            children: [
                              Top10List(
                                title: category.name.isNotEmpty
                                    ? category.name
                                    : "Top 10",
                                content: categoryContent,
                                isSignedIn: authController.isLoggedIn.value,
                                isHorizontal: isHorizontal,
                              ),
                              const SizedBox(height: 20),
                            ],
                          ),
                        );
                      } else {
                        categoryWidget = RepaintBoundary(
                          child: Column(
                            children: [
                              HomeSliderSection(
                                title: category.name,
                                content: categoryContent,
                                isSignedIn: authController.isLoggedIn.value,
                                isHorizontal: isHorizontal,
                              ),
                              const SizedBox(height: 20),
                            ],
                          ),
                        );
                      }

                      categoryWidgets.add(categoryWidget);

                      if ((i + 1) % 2 == 0) {
                        categoryWidgets.add(
                          Center(
                            child: BannerAdWidget(
                              key: ValueKey('home_category_ad_$i'),
                            ),
                          ),
                        );
                        categoryWidgets.add(const SizedBox(height: 20));
                      }
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (contentController.trendingContent.isNotEmpty)
                          RepaintBoundary(
                            child: Column(
                              children: [
                                AutoSlider(
                                  content: contentController.trendingContent,
                                  isSignedIn: authController.isLoggedIn.value,
                                ),
                                const SizedBox(height: 20),
                              ],
                            ),
                          ),
                        ...categoryWidgets,
                      ],
                    );
                  }),
                  const SizedBox(height: 12),
                  _buildFooter(controller),
                  SizedBox(
                    height: isWeb
                        ? 40
                        : MediaQuery.of(context).padding.bottom + 90,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(HomeController controller) {
    return Obx(() {
      final info = controller.companyInfo.value;
      final addressList = [
        if (info != null) info['addressLine1'],
        if (info != null &&
            info['addressLine2'] != null &&
            info['addressLine2'] != "i don't have one")
          info['addressLine2'],
        if (info != null) info['city'],
        if (info != null) info['state'],
        if (info != null && info['country'] != null)
          "${info['country']} - ${info['postalCode'] ?? ''}",
      ];

      final address = addressList
          .where((e) => e != null && e.toString().trim().isNotEmpty)
          .join(", ");

      // final playStoreUrl = (info != null &&
      //         info['playStoreUrl'] != null &&
      //         info['playStoreUrl'].toString().isNotEmpty)
      //     ? info['playStoreUrl']
      //     : 'https://play.google.com/store/apps/details?id=com.roccoplay';

      // final appStoreUrl = (info != null &&
      //         info['appStoreUrl'] != null &&
      //         info['appStoreUrl'].toString().isNotEmpty)
      //     ? info['appStoreUrl']
      //     : 'https://apps.apple.com';

      return Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.symmetric(
          vertical: 20,
          horizontal: 16,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.03),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: _handleLogoClick,
                child: Image.asset(
                  'assets/images/roccoplay_logo.png',
                  height: 36,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "ROCCO PLAY",
              style: TextStyle(
                color: Colors.white70,
                fontSize: 15,
                letterSpacing: 1.5,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            if (address.isNotEmpty) ...[
              Text(
                address,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
            ],
            // Wrap(
            //   alignment: WrapAlignment.center,
            //   spacing: 12,
            //   runSpacing: 8,
            //   children: [
            //     if (playStoreUrl.isNotEmpty)
            //       GestureDetector(
            //         onTap: () => _launchStoreUrl(playStoreUrl),
            //         child: Image.asset(
            //           'assets/images/google_play.png',
            //           height: 38,
            //           errorBuilder: (_, __, ___) => Container(
            //             padding: const EdgeInsets.symmetric(
            //                 horizontal: 12, vertical: 8),
            //             decoration: BoxDecoration(
            //               color: Colors.white10,
            //               borderRadius: BorderRadius.circular(6),
            //             ),
            //             child: const Text("Get it on Google Play",
            //                 style: TextStyle(color: Colors.white, fontSize: 11)),
            //           ),
            //         ),
            //       ),
            //     if (appStoreUrl.isNotEmpty)
            //       GestureDetector(
            //         onTap: () => _launchStoreUrl(appStoreUrl),
            //         child: Image.asset(
            //           'assets/images/app_store.png',
            //           height: 38,
            //           errorBuilder: (_, __, ___) => Container(
            //             padding: const EdgeInsets.symmetric(
            //                 horizontal: 12, vertical: 8),
            //             decoration: BoxDecoration(
            //               color: Colors.white10,
            //               borderRadius: BorderRadius.circular(6),
            //             ),
            //             child: const Text("Download on App Store",
            //                 style: TextStyle(color: Colors.white, fontSize: 11)),
            //           ),
            //         ),
            //       ),
            //   ],
            // ),
            // const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 2,
              runSpacing: 4,
              children: [
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => Get.toNamed(AppRoutes.privacyPolicy),
                  child: const Text(
                    "Privacy Policy",
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
                const Text("•", style: TextStyle(color: Colors.white38, fontSize: 12)),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => Get.toNamed(AppRoutes.termsAndConditions),
                  child: const Text(
                    "Terms & Conditions",
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
                const Text("•", style: TextStyle(color: Colors.white38, fontSize: 12)),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => Get.toNamed(AppRoutes.refundPolicy),
                  child: const Text(
                    "Refund Policy",
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              "© ${DateTime.now().year} Rocco Play. All rights reserved.",
              style: const TextStyle(
                color: Colors.white38,
                fontSize: 11,
              ),
            ),
          ],
        ),
      );
    });
  }
}
