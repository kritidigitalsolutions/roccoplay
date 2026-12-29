import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:roccoplay/utils/service/meta_event_service.dart';
import 'package:roccoplay/utils/service/firebase_analytics_service.dart';
import '../../data/models/response_model/plan_response/plan_model.dart';
import '../../data/network/base_api_service.dart';
import '../../data/repositories/premium_repository.dart';
import '../../utils/constants.dart';
import '../../utils/custom_snackbar.dart';
import '../auth_controller/auth_controller.dart';
import '../../widgets/ad_widget/app_open_ad_helper.dart';

class PremiumController extends GetxController {
  late final PremiumRepository _repository;
  final AuthController _authController = Get.find<AuthController>();
  
  // 🛒 In-App Purchase variables
  final InAppPurchase _inAppPurchase = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _iapSubscription;
  var storeProducts = <String, ProductDetails>{}.obs;

  var selectedPlanIndex = 0.obs;
  // Use AuthController's isLoggedIn status instead of local copy
  RxBool get isUserLoggedIn => _authController.isLoggedIn;

  var currentPlatform = (kIsWeb ? "website" : "hinge").obs; // Auto-detect platform

  var selectedPrice = "0".obs;
  var isLoading = true.obs;
  var isSubscribing = false.obs;
  var isRedeeming = false.obs;
  var isApplyingPromo = false.obs;

  // 🔹 Independent Plan Expansion State Tracking
  final RxSet<String> expandedPlanIds = <String>{}.obs;

  bool isPlanExpanded(String planId) {
    return expandedPlanIds.contains(planId);
  }

  void togglePlanExpansion(String planId) {
    if (expandedPlanIds.contains(planId)) {
      expandedPlanIds.remove(planId);
    } else {
      expandedPlanIds.add(planId);
    }
  }

  void setPlanExpanded(String planId, bool expanded) {
    if (expanded) {
      expandedPlanIds.add(planId);
    } else {
      expandedPlanIds.remove(planId);
    }
  }
  
  // Separate lists for App and Website plans
  var appPlans = <PlanModel>[].obs;
  var webPlans = <PlanModel>[].obs;
  
  // Computed property to get plans for current platform
  List<PlanModel> get plans {
    final current = currentPlatform.value;
    if (current == "website") {
      return webPlans.where((p) => p.platform == "website").toList();
    } else {
      // Show plans that are NOT website plans (hinge, app, android, etc.)
      return appPlans.where((p) => p.platform != "website").toList();
    }
  }

  // Promo Code State
  var appliedPromoCode = "".obs;
  var originalPrice = 0.0.obs;
  var discountedPrice = 0.0.obs;
  var isPromoApplied = false.obs;

  // Subscription Status Data
  var appSubscriptionData = Rxn<Map<String, dynamic>>();
  var webSubscriptionData = Rxn<Map<String, dynamic>>();
  
  // Computed property for current subscription data
  Rxn<Map<String, dynamic>> get subscriptionData => 
      currentPlatform.value == "website" ? webSubscriptionData : appSubscriptionData;

  var isLoadingStatus = false.obs;
  var isLoadingGateways = false.obs;
  var paymentGateways = Rxn<Map<String, dynamic>>();

  // ✅ Helper to check if ANY plan is active for current platform
  bool get hasActiveSubscription =>
      subscriptionData.value != null &&
      subscriptionData.value!['status'] == 'active';

  @override
  void onInit() {
    super.onInit();
    _repository = PremiumRepository(Get.find<BaseApiService>());

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      // 🛒 Initialize In-App Purchase Stream for iOS only
      final Stream<List<PurchaseDetails>> purchaseUpdated = _inAppPurchase.purchaseStream;
      _iapSubscription = purchaseUpdated.listen((purchaseDetailsList) {
        _handleIapPurchaseUpdates(purchaseDetailsList);
      }, onDone: () {
        _iapSubscription?.cancel();
      }, onError: (error) {
        debugPrint("❌ [IAP STREAM ERROR] $error");
      });
    }

    // Fetch plans for current platform only
    fetchAllPlans();
    fetchPaymentGateways();

    // Fetch status if logged in
    ever(isUserLoggedIn, (bool loggedIn) {
      if (loggedIn) {
        fetchAllSubscriptionStatus();
      } else {
        appSubscriptionData.value = null;
        webSubscriptionData.value = null;
      }
    });

    if (isUserLoggedIn.value) {
      fetchAllSubscriptionStatus();
    }
  }

  Future<void> fetchAllPlans() async {
    isLoading.value = true;
    await fetchPlans(currentPlatform.value);
    isLoading.value = false;
    if (plans.isNotEmpty) {
      selectPlan(0);
    }
  }

  Future<void> fetchPlans(String platform) async {
    try {
      debugPrint("🔍 [PLANS REQ] Fetching plans for platform: $platform");
      final response = await _repository.getPlans(platform: platform);
      debugPrint("📥 [PLANS RES] Response: $response");
      if (response != null && response['success'] == true) {
        final List<dynamic> data = response['plans'];
        final planList = data
            .map((e) => PlanModel.fromJson(e))
            .where((p) => platform == "website" ? p.platform == "website" : p.platform != "website")
            .toList();

        List<PlanModel> finalPlans = planList;

        // 🛒 Query IAP Store Products ONLY on iOS
        if (defaultTargetPlatform == TargetPlatform.iOS && platform != "website") {
          try {
            final bool available = await _inAppPurchase.isAvailable();
            if (available) {
              final Set<String> productIds = planList
                  .map((p) => p.productId.isNotEmpty ? p.productId : p.id)
                  .toSet();
              debugPrint("🛒 [IAP QUERY] Querying product IDs: $productIds");
              final ProductDetailsResponse productDetailsResponse =
                  await _inAppPurchase.queryProductDetails(productIds);

              if (productDetailsResponse.error == null &&
                  productDetailsResponse.productDetails.isNotEmpty) {
                final storeMap = {
                  for (var p in productDetailsResponse.productDetails) p.id: p
                };
                storeProducts.assignAll(storeMap);

                // ✅ Filter and update prices from store (converting USD to INR at ~83 rate)
                finalPlans = planList.where((plan) {
                  final key = plan.productId.isNotEmpty ? plan.productId : plan.id;
                  return storeMap.containsKey(key);
                }).map((plan) {
                  final key = plan.productId.isNotEmpty ? plan.productId : plan.id;
                  final productDetails = storeMap[key]!;
                  final double inrPrice = productDetails.rawPrice * 83.0; // Convert USD to INR
                  return plan.copyWith(
                    name: productDetails.title,
                    price: inrPrice,
                  );
                }).toList();

                debugPrint("✅ [IAP FILTERED PLANS] Showing ${finalPlans.length} plans available in store.");
              } else {
                debugPrint("⚠️ [IAP QUERY] No products returned from store (Simulator or Sandbox not linked). Falling back to backend plans for testing.");
                finalPlans = planList;
              }
            } else {
              debugPrint("⚠️ [IAP] Store not available. Falling back to backend plans.");
              finalPlans = planList;
            }
          } catch (e) {
            debugPrint("⚠️ [IAP EXCEPTION] $e");
            finalPlans = planList;
          }
        }

        if (platform == "website") {
          webPlans.assignAll(planList);
        } else {
          appPlans.assignAll(finalPlans);
        }
      }
    } catch (e) {
      debugPrint("⚠️ [PLANS ERR] $e");
    }
  }

  Future<void> fetchPaymentGateways() async {
    try {
      isLoadingGateways.value = true;
      debugPrint("🔍 [GATEWAYS REQ] Fetching payment gateways");
      final apiService = Get.find<BaseApiService>();
      final response = await apiService.getApi(AppConstants.paymentGateways);
      debugPrint("📥 [GATEWAYS RES] Response: $response");
      if (response != null && response['success'] == true) {
        paymentGateways.value = Map<String, dynamic>.from(response);
      }
    } catch (e) {
      debugPrint("⚠️ [GATEWAYS ERR] $e");
    } finally {
      isLoadingGateways.value = false;
    }
  }

  void switchPlatform(String platform) {
    if (currentPlatform.value == platform) return;
    currentPlatform.value = platform;
    selectPlan(0);
  }

  void selectPlan(int index) {
    selectedPlanIndex.value = index;
    isPromoApplied.value = false;
    appliedPromoCode.value = "";
    if (index < plans.length) {
      originalPrice.value = plans[index].price;
      discountedPrice.value = originalPrice.value;
      selectedPrice.value = "₹${plans[index].price.toStringAsFixed(0)}";
    }
  }

  Future<void> fetchAllSubscriptionStatus() async {
    if (!isUserLoggedIn.value) return;
    isLoadingStatus.value = true;
    await fetchSubscriptionStatus(currentPlatform.value);
    isLoadingStatus.value = false;
  }

  Future<void> fetchSubscriptionStatus(String platform) async {
    try {
      debugPrint("🔍 [SUBSCRIPTION STATUS REQ] Platform: $platform");
      final response = await _repository.getSubscriptionStatus(platform: platform);
      debugPrint("📥 [SUBSCRIPTION STATUS RES] Response: $response");
      if (response != null && response['success'] == true) {
        if (platform == "website") {
          webSubscriptionData.value = response['subscription'];
        } else {
          appSubscriptionData.value = response['subscription'];
        }
        debugPrint("📌 [SUBSCRIPTION DATA] Active Status: $hasActiveSubscription, Subscription: ${subscriptionData.value}");
      }
    } catch (e) {
      debugPrint("⚠️ [SUBSCRIPTION STATUS ERR] $e");
    }
  }

  /// 🔹 Start Payment Process (Triggered when user clicks Continue via In-App Purchase)
  Future<void> startPayment(String planId) async {
    debugPrint("💳 [START PAYMENT] planId: $planId");
    if (hasActiveSubscription) {
      CustomSnackbar.show(title: "Info", message: "Already Purchased");
      return;
    }

    try {
      AppOpenAdHelper.suppressed = true;
      if (Get.isBottomSheetOpen == true) Get.back();

      isSubscribing.value = true;

      final plan = plans.firstWhereOrNull((p) => p.id == planId || p.productId == planId);
      final productId = plan != null && plan.productId.isNotEmpty ? plan.productId : planId;
      final productDetails = storeProducts[productId];

      if (productDetails != null) {
        debugPrint("🛒 [IAP BUY] Initiating store purchase for productId: $productId");
        final PurchaseParam purchaseParam = PurchaseParam(productDetails: productDetails);
        await _inAppPurchase.buyNonConsumable(purchaseParam: purchaseParam);
      } else {
        debugPrint("❌ [IAP BUY ERROR] ProductDetails not found in store cache for $productId.");
        CustomSnackbar.show(
          title: "Error",
          message: "Product not found in App Store",
          isError: true,
        );
        isSubscribing.value = false;
        AppOpenAdHelper.suppressed = false;
      }
    } catch (e) {
      debugPrint("❌ [START PAYMENT EXCEPTION] $e");
      isSubscribing.value = false;
      AppOpenAdHelper.suppressed = false;
      CustomSnackbar.show(
        title: "Purchase Failed",
        message: e.toString(),
        isError: true,
      );
    }
  }

  /// 🔹 Apply Code Logic
  Future<void> applyPromoCode(String promoCode) async {
    if (plans.isEmpty || selectedPlanIndex.value >= plans.length) return;

    try {
      isApplyingPromo.value = true;
      String code = promoCode.toUpperCase();

      final RegExp regExp = RegExp(r'\d+');
      final match = regExp.firstMatch(code);

      if (match != null) {
        double numericValue = double.parse(match.group(0)!);
        isPromoApplied.value = true;
        appliedPromoCode.value = code;

        if (code.contains("VOUCH") || code.contains("FLAT")) {
          discountedPrice.value = originalPrice.value - numericValue;
          if (discountedPrice.value < 0) discountedPrice.value = 0;

          CustomSnackbar.show(
            title: "Success",
            message: "Voucher applied: ₹$numericValue Flat Off!",
            isSuccess: true,
          );
        } else {
          double discountAmount = (originalPrice.value * numericValue) / 100;
          discountedPrice.value = originalPrice.value - discountAmount;
          if (discountedPrice.value < 0) discountedPrice.value = 0;

          CustomSnackbar.show(
            title: "Success",
            message: "Promo applied: $numericValue% Discount Off!",
            isSuccess: true,
          );
        }

        selectedPrice.value = "₹${discountedPrice.value.toStringAsFixed(1)}";
      } else {
        CustomSnackbar.show(
          title: "Error",
          message: "Invalid Code Format",
          isError: true,
        );
      }
    } catch (e) {
      isPromoApplied.value = false;
      appliedPromoCode.value = "";
      discountedPrice.value = originalPrice.value;
      selectedPrice.value = "₹${originalPrice.value}";
    } finally {
      isApplyingPromo.value = false;
    }
  }

  Future<void> subscribeToPlan(String planId, {String? promoCode}) async {
    await startPayment(planId);
  }

  Future<void> redeemVoucher(String code) async {
    try {
      isRedeeming.value = true;
      final response = await _repository.redeemVoucher(code);
      if (response != null && response['success'] == true) {
        final planId =
            response['planId'] ??
            response['plan_id'] ??
            response['data']?['planId'] ??
            'voucher_redeem';
        final double amount =
            double.tryParse((response['amount'] ?? 0.0).toString()) ?? 0.0;

        MetaEventService.instance.paymentComplete(
          planId: planId.toString(),
          amount: amount,
          currency: 'INR',
        );
        FirebaseAnalyticsService.instance.paymentComplete(
          planId: planId.toString(),
          amount: amount,
          currency: 'INR',
        );

        CustomSnackbar.show(
          title: "Success",
          message: "Redeemed successfully",
          isSuccess: true,
        );
        fetchSubscriptionStatus(currentPlatform.value);
      }
    } catch (e) {
      CustomSnackbar.show(
        title: "Error",
        message: "Something went wrong",
        isError: true,
      );
    } finally {
      isRedeeming.value = false;
    }
  }

  /// 🍏 Restore In-App Purchases (Mandatory for Apple HIG)
  Future<void> restorePurchases() async {
    try {
      isSubscribing.value = true;
      debugPrint("🍏 [IAP RESTORE] Restoring purchases...");
      await _inAppPurchase.restorePurchases();
      CustomSnackbar.show(
        title: "Restore Purchases",
        message: "Checking for previous purchases...",
        isSuccess: true,
      );
    } catch (e) {
      debugPrint("❌ [IAP RESTORE ERROR] $e");
      CustomSnackbar.show(
        title: "Restore Failed",
        message: e.toString(),
        isError: true,
      );
    } finally {
      isSubscribing.value = false;
    }
  }

  void _handleIapPurchaseUpdates(List<PurchaseDetails> purchaseDetailsList) async {
    for (var purchaseDetails in purchaseDetailsList) {
      if (purchaseDetails.status == PurchaseStatus.pending) {
        isSubscribing.value = true;
        debugPrint("⏳ [IAP] Purchase pending...");
      } else {
        if (purchaseDetails.status == PurchaseStatus.error) {
          isSubscribing.value = false;
          debugPrint("❌ [IAP ERROR] ${purchaseDetails.error?.message}");
          CustomSnackbar.show(
            title: "Purchase Failed",
            message: purchaseDetails.error?.message ?? "Something went wrong",
            isError: true,
          );
        } else if (purchaseDetails.status == PurchaseStatus.purchased ||
                   purchaseDetails.status == PurchaseStatus.restored) {
          debugPrint("✅ [IAP SUCCESS] ${purchaseDetails.productID}");
          await _verifyIapPurchase(purchaseDetails);
        }

        if (purchaseDetails.pendingCompletePurchase) {
          await _inAppPurchase.completePurchase(purchaseDetails);
        }
      }
    }
  }

  Future<void> _verifyIapPurchase(PurchaseDetails purchaseDetails) async {
    try {
      isSubscribing.value = true;
      final apiService = Get.find<BaseApiService>();
      
      final String signedTransaction = purchaseDetails.verificationData.serverVerificationData;
      debugPrint("🍎 [VERIFY APPLE IAP] Sending signedTransaction to server...");

      final verifyResponse = await apiService.postApi(
        AppConstants.verifyApplePayment,
        {
          "signedTransaction": signedTransaction,
        },
      );
      debugPrint("📥 [VERIFY APPLE IAP RES] Response: $verifyResponse");

      if (verifyResponse != null && verifyResponse['success'] == true) {
        await fetchSubscriptionStatus(currentPlatform.value);
        if (hasActiveSubscription) {
          CustomSnackbar.show(
            title: "Success",
            message: verifyResponse['message'] ?? "Purchase verified successfully!",
            isSuccess: true,
          );
        } else {
          CustomSnackbar.show(
            title: "Activation Failed",
            message: "Subscription could not be activated on server",
            isError: true,
          );
        }
      } else {
        CustomSnackbar.show(
          title: "Verification Failed",
          message: verifyResponse?['message'] ?? "Purchase verification failed",
          isError: true,
        );
      }
    } catch (e) {
      debugPrint("❌ [VERIFY APPLE IAP EXCEPTION] $e");
      CustomSnackbar.show(
        title: "Error",
        message: e.toString(),
        isError: true,
      );
    } finally {
      isSubscribing.value = false;
      AppOpenAdHelper.suppressed = false;
    }
  }

  @override
  void onClose() {
    _iapSubscription?.cancel();
    super.onClose();
  }

  String formatDate(String? dateStr) {
    if (dateStr == null) return "N/A";
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy').format(date);
    } catch (e) {
      return "N/A";
    }
  }
}
