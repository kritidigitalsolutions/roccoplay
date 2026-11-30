import 'package:get/get.dart';
import '../../data/models/response_model/reel_model/reel_model.dart';
import '../../data/repositories/reel_repository.dart';
import '../../data/network/api_network_service.dart';

class ReelController extends GetxController {
  final ReelRepository _repository = ReelRepository(NetworkApiService());

  var isLoading = false.obs;
  var reelsList = <ReelModel>[].obs;
  var currentPage = 1;
  var hasMore = true;

  @override
  void onInit() {
    super.onInit();
    fetchReels();
  }

  Future<void> fetchReels({bool refresh = false}) async {
    if (refresh) {
      currentPage = 1;
      hasMore = true;
      reelsList.clear();
    }

    if (!hasMore || isLoading.value) return;

    try {
      isLoading.value = true;
      final result = await _repository.getReels(page: currentPage, limit: 10);
      List<ReelModel> fetched = result['reels'] ?? [];
      Map<String, dynamic> pagination = result['pagination'] ?? {};

      if (fetched.isNotEmpty) {
        reelsList.addAll(fetched);
        currentPage++;
      }

      hasMore = pagination['hasMore'] ?? (fetched.length >= 10);
    } catch (e) {
      // Error handled silently
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> trackView(String id) async {
    try {
      final response = await _repository.trackView(id);
      if (response != null && response['success'] == true) {
        final index = reelsList.indexWhere((r) => r.id == id);
        if (index != -1 && response['viewsCount'] != null) {
          reelsList[index].viewsCount = response['viewsCount'];
          reelsList.refresh();
        }
      }
    } catch (e) {
      // Error handled silently
    }
  }

  Future<void> toggleLike(String id) async {
    final index = reelsList.indexWhere((r) => r.id == id);
    if (index == -1) return;

    final reel = reelsList[index];
    bool prevIsLiked = reel.isLiked;
    int prevLikes = reel.likesCount;

    bool newIsLiked = !prevIsLiked;
    int newLikesCount = newIsLiked ? prevLikes + 1 : (prevLikes > 0 ? prevLikes - 1 : 0);

    // Optimistic update
    reel.isLiked = newIsLiked;
    reel.likesCount = newLikesCount;
    reelsList[index] = reel;
    reelsList.refresh();

    final response = await _repository.toggleLike(id, null, isLiked: newIsLiked);
    if (response != null && (response['success'] == true || response['status'] == true)) {
      bool resolvedIsLiked = newIsLiked;
      if (response['isLiked'] != null && response['isLiked'] is bool) {
        resolvedIsLiked = response['isLiked'];
      } else if (response['liked'] != null && response['liked'] is bool) {
        resolvedIsLiked = response['liked'];
      } else if (response['data'] != null &&
          response['data']['isLiked'] != null &&
          response['data']['isLiked'] is bool) {
        resolvedIsLiked = response['data']['isLiked'];
      } else if (response['reel'] != null &&
          response['reel']['isLiked'] != null &&
          response['reel']['isLiked'] is bool) {
        resolvedIsLiked = response['reel']['isLiked'];
      } else if (response['action'] != null) {
        final act = response['action'].toString().toLowerCase();
        if (act == 'liked' || act == 'like' || act == 'added') {
          resolvedIsLiked = true;
        } else if (act == 'unliked' || act == 'unlike' || act == 'removed') {
          resolvedIsLiked = false;
        }
      } else if (response['message'] != null) {
        final msg = response['message'].toString().toLowerCase();
        if (msg.contains('added') || msg.contains('liked')) {
          resolvedIsLiked = true;
        } else if (msg.contains('removed') || msg.contains('unliked')) {
          resolvedIsLiked = false;
        }
      }

      int resolvedLikesCount = newLikesCount;
      if (response['likesCount'] != null && response['likesCount'] is int) {
        resolvedLikesCount = response['likesCount'];
      } else if (response['likes'] != null && response['likes'] is int) {
        resolvedLikesCount = response['likes'];
      } else if (response['data'] != null && response['data']['likesCount'] != null) {
        resolvedLikesCount = response['data']['likesCount'];
      } else if (response['reel'] != null && response['reel']['likesCount'] != null) {
        resolvedLikesCount = response['reel']['likesCount'];
      } else if (response['stats'] != null && response['stats']['likes'] != null) {
        resolvedLikesCount = response['stats']['likes'];
      }

      reel.isLiked = resolvedIsLiked;
      reel.likesCount = resolvedLikesCount;
      reelsList[index] = reel;
      reelsList.refresh();
    } else {
      // Revert on failure
      reel.isLiked = prevIsLiked;
      reel.likesCount = prevLikes;
      reelsList[index] = reel;
      reelsList.refresh();
    }
  }

  Future<void> trackShare(String id) async {
    final index = reelsList.indexWhere((r) => r.id == id);
    if (index != -1) {
      reelsList[index].sharesCount++;
      reelsList.refresh();
    }
    await _repository.trackShare(id);
  }
}
