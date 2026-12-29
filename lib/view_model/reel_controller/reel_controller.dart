import 'package:get/get.dart';
import '../../data/models/response_model/reel_model.dart';
import '../../data/repositories/reel_repository.dart';
import '../../data/network/base_api_service.dart';

class ReelController extends GetxController {
  late final ReelRepository _repository;

  var reels = <ReelModel>[].obs;
  var isLoading = false.obs;
  var isMoreLoading = false.obs;
  var currentPage = 1;
  var hasMore = true;

  List<ReelModel> get reelsList => reels;

  @override
  void onInit() {
    super.onInit();
    _repository = ReelRepository(Get.find<BaseApiService>());
    fetchReels(isRefresh: true);
  }

  Future<void> fetchReels({bool refresh = false, bool isRefresh = false}) async {
    final bool actualRefresh = refresh || isRefresh;
    if (actualRefresh) {
      currentPage = 1;
      hasMore = true;
      isLoading.value = true;
    } else {
      if (!hasMore || isMoreLoading.value) return;
      isMoreLoading.value = true;
    }

    try {
      final result = await _repository.getReels(page: currentPage, limit: 10);
      List<ReelModel> fetched = result['reels'] ?? [];
      Map<String, dynamic> pagination = result['pagination'] ?? {};

      if (actualRefresh) {
        reels.assignAll(fetched);
      } else {
        reels.addAll(fetched);
      }

      hasMore = pagination['hasMore'] ?? (fetched.isNotEmpty);
      if (hasMore) {
        currentPage++;
      }
    } catch (e) {
      // Error handled
    } finally {
      isLoading.value = false;
      isMoreLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    await fetchReels(isRefresh: false);
  }

  Future<void> toggleLike(dynamic reelOrId) async {
    String id = reelOrId is ReelModel ? reelOrId.id : reelOrId.toString();
    try {
      final res = await _repository.toggleLike(id);
      if (res != null) {
        final reel = reels.firstWhereOrNull((r) => r.id == id);
        if (reel != null) {
          reel.isLiked = res['isLiked'];
          reel.likesCount = res['likesCount'];
          reels.refresh();
        }
      }
    } catch (e) {
      // Handle error
    }
  }

  Future<void> trackView(dynamic reelOrId) async {
    String id = reelOrId is ReelModel ? reelOrId.id : reelOrId.toString();
    final views = await _repository.trackView(id);
    if (views != null) {
      final reel = reels.firstWhereOrNull((r) => r.id == id);
      if (reel != null) {
        reel.viewsCount = views;
        reels.refresh();
      }
    }
  }

  Future<void> trackShare(String id) async {
    final shares = await _repository.trackShare(id);
    if (shares != null) {
      final reel = reels.firstWhereOrNull((r) => r.id == id);
      if (reel != null) {
        reel.sharesCount = shares;
        reels.refresh();
      }
    }
  }
}
