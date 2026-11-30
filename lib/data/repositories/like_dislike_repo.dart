import '../network/base_api_service.dart';
import '../../utils/constants.dart';

class InteractionRepository {
  final BaseApiService apiProvider;

  InteractionRepository(this.apiProvider);

  Future<Map<String, dynamic>?> toggleInteraction({
    required String contentId,
    required String contentType,
    required String type,
    String? action,
    bool? isLiked,
  }) async {
    try {
      final Map<String, dynamic> body = {
        "contentId": contentId,
        "contentType": contentType,
        "type": type,
      };
      if (action != null && action.isNotEmpty) {
        body["action"] = action;
      }
      if (isLiked != null) {
        body["isLiked"] = isLiked;
      }
      final response = await apiProvider.postApi(
        AppConstants.toggleInteraction,
        body,
      );

      return response as Map<String, dynamic>?;

    } catch (e) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> getInteractionStats(String contentId) async {
    try {
      final response = await apiProvider.getApi(
        "${AppConstants.interactionStats}/$contentId",
      );
      return response;
    } catch (e) {
      return null;
    }
  }
}
