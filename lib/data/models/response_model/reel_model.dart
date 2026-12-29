class ReelRedirectModel {
  final String type;
  final String buttonText;
  final String actionUrl;
  final String contentId;
  final String contentTitle;
  final String contentPoster;
  final String contentBanner;
  final String slug;
  final String contentType;

  ReelRedirectModel({
    required this.type,
    required this.buttonText,
    required this.actionUrl,
    required this.contentId,
    required this.contentTitle,
    required this.contentPoster,
    required this.contentBanner,
    required this.slug,
    required this.contentType,
  });

  factory ReelRedirectModel.fromJson(Map<String, dynamic> json) {
    return ReelRedirectModel(
      type: json['type'] ?? '',
      buttonText: json['buttonText'] ?? 'Watch',
      actionUrl: json['actionUrl'] ?? '',
      contentId: json['contentId'] ?? '',
      contentTitle: json['contentTitle'] ?? '',
      contentPoster: json['contentPoster'] ?? '',
      contentBanner: json['contentBanner'] ?? '',
      slug: json['slug'] ?? '',
      contentType: json['contentType'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'buttonText': buttonText,
      'actionUrl': actionUrl,
      'contentId': contentId,
      'contentTitle': contentTitle,
      'contentPoster': contentPoster,
      'contentBanner': contentBanner,
      'slug': slug,
      'contentType': contentType,
    };
  }
}

class ReelModel {
  final String id;
  final String title;
  final String description;
  final String videoUrl;
  final String thumbnailUrl;
  final int duration;
  final List<String> tags;
  int viewsCount;
  int likesCount;
  int sharesCount;
  bool isLiked;
  final ReelRedirectModel? redirect;
  final String createdAt;
  final bool isYoutube;
  final String videoType;
  final String youtubeId;
  final String embedUrl;

  ReelModel({
    required this.id,
    required this.title,
    required this.description,
    required this.videoUrl,
    required this.thumbnailUrl,
    required this.duration,
    required this.tags,
    required this.viewsCount,
    required this.likesCount,
    required this.sharesCount,
    required this.isLiked,
    this.redirect,
    required this.createdAt,
    required this.isYoutube,
    required this.videoType,
    required this.youtubeId,
    required this.embedUrl,
  });

  bool get isYouTubeVideo {
    if (isYoutube || videoType.toLowerCase() == 'youtube' || youtubeId.isNotEmpty) {
      return true;
    }
    if (videoUrl.isEmpty) return false;
    final url = videoUrl.trim().toLowerCase();
    if (url.contains('youtube.com') ||
        url.contains('youtu.be') ||
        url.contains('youtube-nocookie.com')) {
      return true;
    }
    if (url.length == 11 && !url.contains('.') && !url.contains('/') && !url.contains(' ')) {
      return true;
    }
    return false;
  }

  String? getParsedYouTubeId() {
    if (youtubeId.isNotEmpty) return youtubeId;
    if (videoUrl.isEmpty) return null;
    try {
      String url = videoUrl.trim();
      if (url.length == 11 && !url.contains('.') && !url.contains('/') && !url.contains(' ')) {
        return url;
      }
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        url = 'https://$url';
      }
      final uri = Uri.parse(url);
      final host = uri.host.toLowerCase();

      if (host.contains('youtube.com') || host.contains('youtu.be') || host.contains('youtube-nocookie.com')) {
        if (host.contains('youtu.be')) {
          return uri.pathSegments.isNotEmpty ? uri.pathSegments[0] : null;
        }
        for (final segment in ['shorts', 'embed', 'live', 'v']) {
          if (uri.pathSegments.contains(segment)) {
            final index = uri.pathSegments.indexOf(segment);
            if (index + 1 < uri.pathSegments.length) {
              return uri.pathSegments[index + 1];
            }
          }
        }
        if (uri.queryParameters.containsKey('v')) {
          return uri.queryParameters['v'];
        }
        for (final segment in uri.pathSegments) {
          if (segment.length == 11) return segment;
        }
      }
    } catch (_) {}
    return null;
  }

  factory ReelModel.fromJson(Map<String, dynamic> json) {
    final stats = json['stats'] ?? {};
    return ReelModel(
      id: json['id'] ?? json['_id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      videoUrl: json['videoUrl'] ?? '',
      thumbnailUrl: json['thumbnailUrl'] ?? '',
      duration: json['duration'] ?? 0,
      tags: List<String>.from(json['tags'] ?? []),
      viewsCount: json['viewsCount'] ?? stats['views'] ?? 0,
      likesCount: json['likesCount'] ?? stats['likes'] ?? 0,
      sharesCount: json['sharesCount'] ?? stats['shares'] ?? 0,
      isLiked: json['isLiked'] ?? false,
      redirect: json['redirect'] != null
          ? ReelRedirectModel.fromJson(json['redirect'])
          : null,
      createdAt: json['createdAt'] ?? '',
      isYoutube: json['isYoutube'] ?? json['isYouTube'] ?? false,
      videoType: json['videoType'] ?? '',
      youtubeId: json['youtubeId'] ?? '',
      embedUrl: json['embedUrl'] ?? '',
    );
  }
}
