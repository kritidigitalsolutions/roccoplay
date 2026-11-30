import 'package:get/get.dart';
import '../../data/network/base_api_service.dart';
import '../../data/repositories/like_dislike_repo.dart';

class InteractionController extends GetxController {
  final InteractionRepository _repo = InteractionRepository(Get.find<BaseApiService>());

  var isLiked = false.obs;
  var isDisliked = false.obs;
  var isLoading = false.obs;

  /// 📊 Fetch Interaction Status (Like/Dislike)
  Future<void> fetchInteractionStatus(String contentId) async {
    try {
      final response = await _repo.getInteractionStats(contentId);
      if (response != null && response['userInteraction'] != null) {
        final interaction = response['userInteraction'].toString().toLowerCase();
        isLiked.value = interaction == 'like';
        isDisliked.value = interaction == 'dislike';
      } else {
        isLiked.value = false;
        isDisliked.value = false;
      }
    } catch (e) {
      // Error handled silently
    }
  }

  /// 👍 Toggle LIKE
  Future<void> toggleLike({
    required String contentId,
    required String contentType,
  }) async {
    if (isLoading.value) return;

    bool prevIsLiked = isLiked.value;
    bool prevIsDisliked = isDisliked.value;

    // If already liked, send unlike action/type so backend removes like instead of counting new like
    bool targetIsLiked = !prevIsLiked;
    String typeToSend = targetIsLiked ? "like" : "unlike";

    // Optimistic toggle: click once to like, click again to remove
    isLiked.value = targetIsLiked;
    if (targetIsLiked) {
      isDisliked.value = false;
    }

    isLoading.value = true;
    try {
      final response = await _repo.toggleInteraction(
        contentId: contentId,
        contentType: contentType,
        type: typeToSend,
        action: typeToSend,
        isLiked: targetIsLiked,
      );

      if (response != null) {
        if (response['isLiked'] != null && response['isLiked'] is bool) {
          isLiked.value = response['isLiked'];
        } else if (response['liked'] != null && response['liked'] is bool) {
          isLiked.value = response['liked'];
        } else if (response['message'] != null) {
          final message = response['message'].toString().toLowerCase();
          if (message.contains("removed") || message.contains("unliked") || message.contains("unlike")) {
            isLiked.value = false;
          } else if (message.contains("added") || message.contains("liked") || message.contains("like")) {
            isLiked.value = true;
            isDisliked.value = false;
          }
        }
        if (response['isDisliked'] != null && response['isDisliked'] is bool) {
          isDisliked.value = response['isDisliked'];
        }
      }
    } catch (e) {
      // Revert on error
      isLiked.value = prevIsLiked;
      isDisliked.value = prevIsDisliked;
    } finally {
      isLoading.value = false;
    }
  }

  /// 👎 Toggle DISLIKE
  Future<void> toggleDislike({
    required String contentId,
    required String contentType,
  }) async {
    if (isLoading.value) return;

    bool prevIsLiked = isLiked.value;
    bool prevIsDisliked = isDisliked.value;

    bool targetIsDisliked = !prevIsDisliked;
    String typeToSend = targetIsDisliked ? "dislike" : "undislike";

    // Optimistic toggle: click once to dislike, click again to remove
    isDisliked.value = targetIsDisliked;
    if (targetIsDisliked) {
      isLiked.value = false;
    }

    isLoading.value = true;
    try {
      final response = await _repo.toggleInteraction(
        contentId: contentId,
        contentType: contentType,
        type: typeToSend,
        action: typeToSend,
        isLiked: !targetIsDisliked,
      );

      if (response != null) {
        if (response['isDisliked'] != null && response['isDisliked'] is bool) {
          isDisliked.value = response['isDisliked'];
        } else if (response['message'] != null) {
          final message = response['message'].toString().toLowerCase();
          if (message.contains("removed") || message.contains("undisliked") || message.contains("unlike")) {
            isDisliked.value = false;
          } else if (message.contains("added") || message.contains("disliked")) {
            isDisliked.value = true;
            isLiked.value = false;
          }
        }
        if (response['isLiked'] != null && response['isLiked'] is bool) {
          isLiked.value = response['isLiked'];
        }
      }
    } catch (e) {
      // Revert on error
      isLiked.value = prevIsLiked;
      isDisliked.value = prevIsDisliked;
    } finally {
      isLoading.value = false;
    }
  }
}
