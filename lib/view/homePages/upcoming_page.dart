import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:roccoplay/app/routes/app_routes.dart';
import 'package:roccoplay/app/theme/app_colors.dart';
import 'package:roccoplay/utils/custom_snackbar.dart';
import 'package:roccoplay/view_model/content_controller/content_controller.dart';
import '../../widgets/ad_widget/banner_ad_widget.dart';

class UpcomingPage extends StatelessWidget {
  const UpcomingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final ContentController contentController = Get.find<ContentController>();

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  const Text(
                    "Upcoming",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.buttonColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.buttonColor.withOpacity(0.5)),
                    ),
                    child: const Text(
                      "Coming Soon",
                      style: TextStyle(
                        color: AppColors.buttonColor,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const BannerAdWidget(),
            const SizedBox(height: 10),
            Expanded(
              child: Obx(() {
                final upcomingList = contentController.comingSoonContent;
                if (upcomingList.isEmpty) {
                  return const Center(
                    child: Text(
                      "No upcoming content right now.",
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: upcomingList.length,
                  itemBuilder: (context, index) {
                    final item = upcomingList[index];
                    final imageUrl = item.banner.isNotEmpty ? item.banner : item.poster;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF14141E),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          Get.toNamed(AppRoutes.dramaDetails, arguments: item);
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(12),
                                topRight: Radius.circular(12),
                              ),
                              child: Image.network(
                                imageUrl,
                                width: double.infinity,
                                height: 180,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  width: double.infinity,
                                  height: 180,
                                  color: Colors.grey[900],
                                  child: const Icon(Icons.broken_image, color: Colors.white54, size: 40),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: AppColors.buttonColor.withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          item.releaseDate != null && item.releaseDate!.isNotEmpty
                                              ? "Releasing: ${item.releaseDate}"
                                              : "Coming Soon",
                                          style: const TextStyle(
                                            color: AppColors.buttonColor,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      InkWell(
                                        onTap: () {
                                          CustomSnackbar.show(
                                            title: "Reminder Set",
                                            message: "You will be notified when ${item.title} releases!",
                                            isError: false,
                                          );
                                        },
                                        child: const Row(
                                          children: [
                                            Icon(Icons.notifications_active_outlined, size: 14, color: AppColors.buttonColor),
                                            SizedBox(width: 4),
                                            Text(
                                              "Remind Me",
                                              style: TextStyle(
                                                color: AppColors.buttonColor,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    item.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    item.description,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
