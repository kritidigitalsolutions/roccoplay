import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:roccoplay/view_model/primium_controller/premium_controller.dart';
import 'package:roccoplay/widgets/ad_widget/native_ad_widget.dart';
import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../widgets/expendable_plan_card.dart';
import '../../utils/custom_snackbar.dart';

class GoPremiumPage extends StatelessWidget {
  const GoPremiumPage({super.key});

  @override
  Widget build(BuildContext context) {
    final PremiumController controller = Get.put(PremiumController());

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            bool isWeb = constraints.maxWidth > 800;
            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: isWeb ? 600 : double.infinity,
                ),
                child: Obx(() {
                  if (controller.isLoading.value) {
                    return const Center(
                      child: CircularProgressIndicator(color: Colors.pink),
                    );
                  }

                  return Column(
                    children: [
                      const SizedBox(height: 4),

                      /// 🔹 TOP COMPACT HEADER
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (Navigator.of(context).canPop())
                                  IconButton(
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    icon: const Icon(
                                      Icons.arrow_back_ios_new_rounded,
                                      color: AppColors.white,
                                      size: 20,
                                    ),
                                    onPressed: () => Navigator.of(context).pop(),
                                    tooltip: 'Back',
                                  ),
                                if (Navigator.of(context).canPop())
                                  const SizedBox(width: 12),
                                RichText(
                                  text: const TextSpan(
                                    children: [
                                      TextSpan(
                                        text: "Pla",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 26,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.5,
                                        ),
                                      ),
                                      TextSpan(
                                        text: "ns",
                                        style: TextStyle(
                                          color: AppColors.buttonColor,
                                          fontSize: 26,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              "Upgrade Your Plan for More Benefits",
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 0.1,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      /// 🔹 Main Scrollable Content Area (Plan Cards, Ad Container)
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.symmetric(horizontal: 15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [

                              /// 🔹 Expandable Plans
                              Obx(() {
                                if (controller.plans.isEmpty) {
                                  return const Center(
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(vertical: 40),
                                      child: Text(
                                        "No plans available",
                                        style: TextStyle(color: Colors.white),
                                      ),
                                    ),
                                  );
                                }

                                return Column(
                                  children: controller.plans.asMap().entries.map((entry) {
                                    final int index = entry.key;
                                    final plan = entry.value;
                                    final String planKey = plan.id.isNotEmpty
                                        ? plan.id
                                        : (plan.name.isNotEmpty
                                            ? plan.name
                                            : index.toString());

                                    return Obx(() {
                                      final bool isSelected =
                                          controller.selectedPlanIndex.value == index;
                                      final bool isExpanded =
                                          controller.isPlanExpanded(planKey);

                                      return ExpandablePlanCard(
                                        key: ValueKey('plan_$planKey'),
                                        title: plan.name,
                                        price: "₹${plan.price.toStringAsFixed(0)}",
                                        duration: "/ ${plan.duration} Days",
                                        features: plan.features,
                                        isHighlighted: isSelected,
                                        isExpanded: isExpanded,
                                        onExpansionChanged: () =>
                                            controller.togglePlanExpansion(planKey),
                                        onTap: () => controller.selectPlan(index),
                                      );
                                    });
                                  }).toList(),
                                );
                              }),

                              const SizedBox(height: 10),

                              /// 🔹 Native Ad Container
                              NativeAdWidget(
                                adType: TemplateType.small,
                                constraints: BoxConstraints(
                                  minWidth: 320,
                                  minHeight: 90,
                                  maxWidth: isWeb ? 600 : double.infinity,
                                  maxHeight: 120,
                                ),
                              ),

                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
                      ),

                      /// 🍏 Apple HIG Compliant Subscription Button
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 10.0),
                        child: SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: Obx(() {
                            if (controller.isSubscribing.value) {
                              return const Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.buttonColor,
                                ),
                              );
                            }

                            final bool hasActive = controller.hasActiveSubscription;
                            final bool isIOS = defaultTargetPlatform == TargetPlatform.iOS;

                            return ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isIOS
                                    ? (hasActive ? Colors.grey[300] : Colors.white)
                                    : (hasActive ? Colors.grey : AppColors.buttonColor),
                                foregroundColor: isIOS ? Colors.black : Colors.white,
                                elevation: isIOS ? 2 : 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: isIOS
                                      ? const BorderSide(color: Colors.black12, width: 1.0)
                                      : BorderSide.none,
                                ),
                              ),
                              onPressed: () {
                                if (!controller.isUserLoggedIn.value) {
                                  Get.toNamed(AppRoutes.signIn);
                                  return;
                                }

                                if (hasActive) {
                                  CustomSnackbar.show(
                                    title: "Info",
                                    message: "Already Purchased",
                                  );
                                } else {
                                  if (controller.plans.isNotEmpty) {
                                    final selectedPlan =
                                        controller.plans[controller
                                            .selectedPlanIndex
                                            .value];
                                    controller.subscribeToPlan(selectedPlan.id);
                                  }
                                }
                              },
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (isIOS && !hasActive && controller.isUserLoggedIn.value) ...[
                                    const Icon(Icons.apple, size: 24, color: Colors.black),
                                    const SizedBox(width: 8),
                                  ],
                                  Text(
                                    hasActive
                                        ? "Already Purchased"
                                        : (controller.isUserLoggedIn.value
                                              ? (isIOS
                                                    ? "Subscribe with Apple Pay"
                                                    : "Continue with ${controller.selectedPrice.value}")
                                              : "Sign In"),
                                    style: TextStyle(
                                      color: isIOS ? Colors.black : Colors.white,
                                      fontSize: isIOS ? 17 : 20,
                                      fontWeight: isIOS ? FontWeight.w600 : FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ),
                      ),

                      /// 🍏 Mandatory Apple Paywall Footer Links (Restore Purchases, Terms of Use, Privacy Policy)
                      if (defaultTargetPlatform == TargetPlatform.iOS)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(15, 0, 15, 20),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              GestureDetector(
                                onTap: () => controller.restorePurchases(),
                                child: const Text(
                                  "Restore Purchases",
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                              const Text("•", style: TextStyle(color: Colors.white38, fontSize: 12)),
                              GestureDetector(
                                onTap: () => Get.toNamed(AppRoutes.termsAndConditions),
                                child: const Text(
                                  "Terms of Use",
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                              const Text("•", style: TextStyle(color: Colors.white38, fontSize: 12)),
                              GestureDetector(
                                onTap: () => Get.toNamed(AppRoutes.privacyPolicy),
                                child: const Text(
                                  "Privacy Policy",
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  );
                }),
              ),
            );
          },
        ),
      ),
    );
  }
}
