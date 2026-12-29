import '../models/response_model/reel_model.dart';
import '../network/base_api_service.dart';
import '../../utils/constants.dart';

class ReelRepository {
  final BaseApiService apiProvider;

  ReelRepository(this.apiProvider);

  Future<Map<String, dynamic>> getReels({int page = 1, int limit = 10}) async {
    try {
      final response = await apiProvider.getApi('${AppConstants.getReels}?page=$page&limit=$limit');
      if (response != null && response['success'] == true) {
        List<dynamic> reelsJson = response['reels'] ?? [];
        List<ReelModel> reels = reelsJson.map((e) => ReelModel.fromJson(e)).toList();
        Map<String, dynamic> pagination = response['pagination'] ?? {};
        return {
          'reels': reels,
          'pagination': pagination,
        };
      }
      return {'reels': <ReelModel>[], 'pagination': {}};
    } catch (e) {
      rethrow;
    }
  }

  Future<int?> trackView(String id) async {
    try {
      final response = await apiProvider.postApi(AppConstants.reelView(id), {});
      if (response != null && response['success'] == true) {
        return response['viewsCount'] as int?;
      }
    } catch (e) {
      // Ignore network errors on tracking
    }
    return null;
  }

  Future<Map<String, dynamic>?> toggleLike(String id, {String? userId}) async {
    try {
      final data = userId != null ? {'userId': userId, 'action': 'like'} : {'action': 'like'};
      final response = await apiProvider.postApi(AppConstants.reelLike(id), data);
      if (response != null && response['success'] == true) {
        return {
          'isLiked': response['isLiked'] ?? false,
          'likesCount': response['likesCount'] ?? 0,
        };
      }
    } catch (e) {
      rethrow;
    }
    return null;
  }

  Future<int?> trackShare(String id) async {
    try {
      final response = await apiProvider.postApi(AppConstants.reelShare(id), {});
      if (response != null && response['success'] == true) {
        return response['sharesCount'] as int?;
      }
    } catch (e) {
      // Ignore
    }
    return null;
  }
}
