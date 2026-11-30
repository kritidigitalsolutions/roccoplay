class AppConstants {
  // static const String baseUrl = 'http://192.168.1.37:8000/api';
  static const String baseUrl = 'https://api.roccoplay.in/api';

  // Auth Endpoints
  static const String sendOtp = '$baseUrl/auth/send-otp';
  static const String verifyOtp = '$baseUrl/auth/verify-otp';

  /// user profile
  static const String getProfile = '$baseUrl/user/profile';
  static const String createProfile = '$baseUrl/user/profile-info';

  /// fcm
  static const String updateFcmToken = '$baseUrl/notifications/fcm-token';

  /// notifications
  static const String getNotifications = '$baseUrl/notifications';
  static const String getUnreadNotificationCount =
      '$baseUrl/notifications/unread-count';
  static String getNotificationDetail(String id) =>
      '$baseUrl/notifications/$id';
  static String markNotificationRead(String id) =>
      '$baseUrl/notifications/$id/read';
  static const String markAllNotificationsRead =
      '$baseUrl/notifications/read-all';
  static String deleteNotification(String id) => '$baseUrl/notifications/$id';

  /// app popup
  static const String getActivePopup = '$baseUrl/app-popup/active?platform=app';
  static String actionCompletedPopup(String id) =>
      '$baseUrl/app-popup/$id/action-completed';

  /// legal
  static const String privacyPolicyUrl = '$baseUrl/legal/privacy-policy';
  static const String termsAndConditionsUrl = '$baseUrl/legal/terms-conditions';
  static const String refundPolicy = '$baseUrl/legal/refund-policy';
  static const String helpSupport = '$baseUrl/help';
  static const String supportNumber = '$baseUrl/help/support/number';
  static const String supportEmail = '$baseUrl/help/support/email';

  /// content
  static const String getAllContent = '$baseUrl/content';
  static const String getCategories = '$baseUrl/categories';
  static String getCategoryContentBySlug(String slug) =>
      '$baseUrl/categories/$slug/content';

  /// payment
  static const String createOrder = '$baseUrl/payment/create-order';
  static const String verifyPayment = '$baseUrl/payment/verify';
  static const String paymentGateways = '$baseUrl/payment/gateways';
  static const String initiateZaakpay = '$baseUrl/payment/zaakpay/initiate';
  static String zaakpayStatus(String orderId) =>
      '$baseUrl/payment/zaakpay/status/$orderId';
  static const String initiateHdfc = '$baseUrl/payment/hdfc/initiate';
  static String hdfcStatus(String orderId) =>
      '$baseUrl/payment/hdfc/status/$orderId';
  static const String initiateSabPaisa = '$baseUrl/payment/sabpaisa/initiate';
  static String sabPaisaStatus(String orderId) =>
      '$baseUrl/payment/sabpaisa/status/$orderId';

  /// watchlist
  static const String addWatchlist = '$baseUrl/watchlist';
  static const String getWatchlist = '$baseUrl/watchlist';
  static const String removeWatchlist = '$baseUrl/watchlist';

  /// interaction
  static const String toggleInteraction = '$baseUrl/interaction/toggle';
  static const String interactionStats = '$baseUrl/interaction/stats';

  /// review
  static const String rateApp = '$baseUrl/rating/rate';

  /// plans
  static const String planList = '$baseUrl/plan';
  static const String buyPlan = '$baseUrl/subscription/subscribe';
  static const String planCheck = '$baseUrl/subscription/status';
  static const String cancelPlan = '$baseUrl/subscription/status';

  /// company
  static const String companyInfo = '$baseUrl/companyInfo';

  /// reels
  static const String getReels = '$baseUrl/reels';
  static String getReelDetail(String id) => '$baseUrl/reels/$id';
  static String trackReelView(String id) => '$baseUrl/reels/$id/view';
  static String toggleReelLike(String id) => '$baseUrl/reels/$id/like';
  static String trackReelShare(String id) => '$baseUrl/reels/$id/share';

  /// voucher
  static const String redeemVoucher = '$baseUrl/voucher/redeem';
}
