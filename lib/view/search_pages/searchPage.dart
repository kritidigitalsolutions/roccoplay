import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:roccoplay/app/routes/app_routes.dart';
import 'package:roccoplay/view_model/auth_controller/auth_controller.dart';
import 'package:roccoplay/view_model/content_controller/content_controller.dart';
import 'package:roccoplay/view_model/home_controller/home_controller.dart';
import 'package:roccoplay/view_model/search_controller/search_controller.dart';

import '../../app/theme/app_colors.dart';
import '../../data/models/response_model/content_response_model/content_model.dart';
import '../../widgets/ad_widget/banner_ad_widget.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  late final AppSearchController controller;
  late final AuthController authController;
  late final ContentController contentController;

  final List<Map<String, String>> cast = const [
    {'name': 'Shahid Kapoor', 'image': 'assets/images/Shahid_Kapoor.jpg'},
    {'name': 'Saru khan', 'image': 'assets/images/srk.jpeg'},
    {'name': 'Alia bhatta', 'image': 'assets/images/alia.jpeg'},
    {'name': 'Katarina', 'image': 'assets/images/katarina.jpeg'},
    {'name': 'Salman', 'image': 'assets/images/salman.jpeg'},
    {'name': 'Ranvir', 'image': 'assets/images/ranvir.jpg'},
  ];

  List<ContentModel> _cachedTopSeries = [];
  late final HomeController homeController; // add this
  @override
  void initState() {
    super.initState();
    homeController = Get.isRegistered<HomeController>()
        ? Get.find<HomeController>()
        : Get.put(HomeController(), permanent: true);
    controller = Get.isRegistered<AppSearchController>()
        ? Get.find<AppSearchController>()
        : Get.put(AppSearchController(), permanent: true);
    authController = Get.find<AuthController>();
    contentController = Get.isRegistered<ContentController>()
        ? Get.find<ContentController>()
        : Get.put(ContentController(), permanent: true);

    _computeTopSeries();
  }

  void _computeTopSeries() {
    final List<ContentModel> topSeries = contentController.allContent
        .where(
          (item) => item.contentType == 'series' && item.isComingSoon == false,
        )
        .toList();

    topSeries.sort((a, b) {
      int likesA = contentController.contentLikes[a.id] ?? 0;
      int likesB = contentController.contentLikes[b.id] ?? 0;
      return likesB.compareTo(likesA);
    });

    _cachedTopSeries = topSeries;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Get.back();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final bool isWeb = constraints.maxWidth > 800;

              return Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: isWeb ? 800 : double.infinity,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        /// SEARCH BAR
                        Padding(
                          padding: const EdgeInsets.all(15),
                          child: Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.arrow_back, color: Colors.white),
                                onPressed: () => Get.back(),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: controller.searchController,
                                  onChanged: controller.updateSearchQuery,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: InputDecoration(
                                    hintText: "Search for movies, shows & more",
                                    hintStyle: const TextStyle(color: Colors.white54),
                                    filled: true,
                                    fillColor: Colors.grey[900],
                                    prefixIcon: const Icon(
                                      Icons.search,
                                      color: Colors.white,
                                    ),
                                    suffixIcon: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Obx(
                                          () =>
                                              controller.searchQuery.value.isNotEmpty
                                              ? IconButton(
                                                  icon: const Icon(
                                                    Icons.clear,
                                                    color: Colors.white,
                                                  ),
                                                  onPressed: controller.clearSearch,
                                                )
                                              : const SizedBox.shrink(),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.mic,
                                            color: Colors.white,
                                          ),
                                          onPressed: () async {
                                            final result = await Get.toNamed(
                                              AppRoutes.searchWithMic,
                                            );
                                            if (result != null && result is String) {
                                              controller.searchController.text =
                                                  result;
                                              controller.updateSearchQuery(result);
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        /// SEARCH RESULTS OR DEFAULT VIEW
                        const BannerAdWidget(),
                        Obx(
                          () => controller.searchQuery.value.isNotEmpty
                              ? _buildSearchResults(controller, authController)
                              : _buildDefaultSearchView(context, isWeb),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// 🔍 SEARCH RESULTS VIEW
  Widget _buildSearchResults(
    AppSearchController controller,
    AuthController authController,
  ) {
    if (controller.searchResults.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.only(top: 50),
          child: Text(
            "No results found",
            style: TextStyle(color: Colors.white54, fontSize: 16),
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: controller.searchResults.length,
      padding: const EdgeInsets.symmetric(horizontal: 15),
      itemBuilder: (context, index) {
        final item = controller.searchResults[index];
        return ListTile(
          onTap: () {
            Get.toNamed(AppRoutes.dramaDetails, arguments: item);
          },
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: Image.network(
              item.poster,
              width: 50,
              height: 70,
              fit: BoxFit.cover,
              cacheWidth: 100,
              errorBuilder: (context, error, stackTrace) => Image.asset(
                "assets/images/farzi.jpg",
                width: 50,
                height: 70,
                fit: BoxFit.cover,
              ),
            ),
          ),
          title: Text(
            item.title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: Text(
            "${item.releaseYear} • ${item.language}",
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
          trailing: const Icon(
            Icons.arrow_forward_ios,
            size: 14,
            color: Colors.grey,
          ),
        );
      },
    );
  }

  /// 🔥 DEFAULT VIEW (Top Series, Artists)
  Widget _buildDefaultSearchView(BuildContext context, bool isWeb) {
    if (_cachedTopSeries.isEmpty && contentController.allContent.isNotEmpty) {
      _computeTopSeries();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        /// TOP SERIES
        if (_cachedTopSeries.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 15),
            child: Text(
              "Top series",
              style: TextStyle(
                color: AppColors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(height: 15),

          RepaintBoundary(
            child: SizedBox(
              height: isWeb ? 260 : 200,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _cachedTopSeries.length,
                itemBuilder: (context, index) {
                  final item = _cachedTopSeries[index];
                  return Padding(
                    padding: const EdgeInsets.only(left: 15),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(5),
                      onTap: () {
                        Get.toNamed(AppRoutes.dramaDetails, arguments: item);
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: Image.network(
                          item.poster,
                          width: isWeb ? 180 : 140,
                          height: isWeb ? 260 : 200,
                          fit: BoxFit.cover,
                          cacheWidth: isWeb ? 360 : 280,
                          errorBuilder: (context, error, stackTrace) =>
                              Image.asset(
                                "assets/images/farzi.jpg",
                                width: isWeb ? 180 : 140,
                                height: isWeb ? 260 : 200,
                                fit: BoxFit.cover,
                              ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],

        const SizedBox(height: 25),

        /// TOP ARTISTS
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: InkWell(
            onTap: () {
              Get.toNamed(AppRoutes.artist);
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Text(
                  "Top Artists",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(width: 6),
                Icon(Icons.arrow_forward_ios, size: 16, color: Colors.white),
              ],
            ),
          ),
        ),

        const SizedBox(height: 15),

        RepaintBoundary(
          child: SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: cast.length,
              itemBuilder: (context, index) {
                return GestureDetector(
                  onTap: () {
                    Get.toNamed(
                      AppRoutes.castDetails,
                      arguments: {
                        'name': cast[index]['name']!,
                        'image': cast[index]['image']!,
                      },
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: Column(
                      children: [
                        Container(
                          width: 80,
                          height: 100,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            image: DecorationImage(
                              image: AssetImage(cast[index]['image']!),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 30),
      ],
    );
  }
}
