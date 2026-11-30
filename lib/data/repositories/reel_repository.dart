import '../models/response_model/reel_model/reel_model.dart';
import '../network/base_api_service.dart';
import '../../utils/constants.dart';

class ReelRepository {
  final BaseApiService apiProvider;

  ReelRepository(this.apiProvider);

  Future<Map<String, dynamic>> getReels({int page = 1, int limit = 10}) async {
    try {
      final response = await apiProvider.getApi('${AppConstants.getReels}?page=$page&limit=$limit');
      if (response != null && response['success'] == true) {
        List<dynamic> data = response['reels'] ?? [];
        List<ReelModel> reels = data.map((item) => ReelModel.fromJson(item)).toList();
        return {
          'reels': reels,
          'pagination': response['pagination'] ?? {},
        };
      }
      return {'reels': <ReelModel>[], 'pagination': {}};
    } catch (e) {
      return {'reels': <ReelModel>[], 'pagination': {}};
    }
  }

  Future<ReelModel?> getReelDetail(String id) async {
    try {
      final response = await apiProvider.getApi(AppConstants.getReelDetail(id));
      if (response != null && response['success'] == true && response['reel'] != null) {
        return ReelModel.fromJson(response['reel']);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> trackView(String id) async {
    try {
      final response = await apiProvider.postApi(AppConstants.trackReelView(id), {});
      return response as Map<String, dynamic>?;
    } catch (e) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> toggleLike(String id, String? userId, {bool? isLiked}) async {
    try {
      final Map<String, dynamic> body = {"action": "toggle"};
      if (userId != null && userId.isNotEmpty) {
        body["userId"] = userId;
      }
      if (isLiked != null) {
        body["isLiked"] = isLiked;
      }
      final response = await apiProvider.postApi(
        AppConstants.toggleReelLike(id),
        body,
      );
      return response as Map<String, dynamic>?;
    } catch (e) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> trackShare(String id) async {
    try {
      final response = await apiProvider.postApi(AppConstants.trackReelShare(id), {});
      return response as Map<String, dynamic>?;
    } catch (e) {
      return null;
    }
  }
}
