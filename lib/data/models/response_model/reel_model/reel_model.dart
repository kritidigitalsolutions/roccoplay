class ReelRedirect {
  final String type;
  final String buttonText;
  final String actionUrl;
  final String contentId;
  final String contentTitle;
  final String contentPoster;
  final String contentBanner;
  final String slug;
  final String contentType;

  ReelRedirect({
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

  factory ReelRedirect.fromJson(Map<String, dynamic> json) {
    return ReelRedirect(
      type: json['type'] ?? '',
      buttonText: json['buttonText'] ?? 'Movie',
      actionUrl: json['actionUrl'] ?? '',
      contentId: json['contentId'] ?? '',
      contentTitle: json['contentTitle'] ?? '',
      contentPoster: json['contentPoster'] ?? '',
      contentBanner: json['contentBanner'] ?? '',
      slug: json['slug'] ?? '',
      contentType: json['contentType'] ?? 'movie',
    );
  }

  Map<String, dynamic> toJson() => {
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

class ReelModel {
  final String id;
  final String title;
  final String description;
  final String videoUrl;
  final String videoType;
  final String thumbnailUrl;
  final int duration;
  final List<String> tags;
  int viewsCount;
  int likesCount;
  int sharesCount;
  bool isLiked;
  final ReelRedirect? redirect;
  final String createdAt;
  final String? youtubeId;
  final String? embedUrl;
  final bool isYoutube;

  ReelModel({
    required this.id,
    required this.title,
    required this.description,
    required this.videoUrl,
    required this.videoType,
    required this.thumbnailUrl,
    required this.duration,
    required this.tags,
    required this.viewsCount,
    required this.likesCount,
    required this.sharesCount,
    required this.isLiked,
    this.redirect,
    required this.createdAt,
    this.youtubeId,
    this.embedUrl,
    this.isYoutube = false,
  });

  factory ReelModel.fromJson(Map<String, dynamic> json) {
    final stats = json['stats'] ?? {};
    final String url = (json['videoUrl'] ??
            json['video_url'] ??
            json['video'] ??
            json['url'] ??
            json['link'] ??
            json['youtubeUrl'] ??
            json['youtube_url'] ??
            '')
        .toString()
        .trim();
    final String? yId = json['youtubeId'] ?? json['youtube_id'] ?? json['ytId'];
    final String? eUrl = json['embedUrl'] ?? json['embed_url'];
    final bool isYt = json['isYoutube'] == true ||
        json['is_youtube'] == true ||
        json['videoType'] == 'youtube' ||
        json['type'] == 'youtube';

    final String? extractedId = yId ??
        extractYouTubeId(url) ??
        (eUrl != null ? extractYouTubeId(eUrl) : null);

    final bool isYtVideo = isYt ||
        extractedId != null ||
        url.contains('youtube.com') ||
        url.contains('youtu.be') ||
        url.contains('youtube-nocookie.com');

    final String type = json['videoType'] ?? (isYtVideo ? 'youtube' : 'mp4');

    String thumb = (json['thumbnailUrl'] ??
            json['thumbnail_url'] ??
            json['thumbnail'] ??
            json['poster'] ??
            json['cover'] ??
            '')
        .toString()
        .trim();

    // Auto-generate YouTube thumbnail if missing
    if (thumb.isEmpty && extractedId != null && extractedId.isNotEmpty) {
      thumb = 'https://img.youtube.com/vi/$extractedId/hqdefault.jpg';
    }

    return ReelModel(
      id: json['id'] ?? json['_id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      videoUrl: url,
      videoType: type,
      thumbnailUrl: thumb,
      duration: json['duration'] ?? 30,
      tags: List<String>.from(json['tags'] ?? []),
      viewsCount: json['viewsCount'] ?? stats['views'] ?? 0,
      likesCount: json['likesCount'] ?? stats['likes'] ?? 0,
      sharesCount: json['sharesCount'] ?? stats['shares'] ?? 0,
      isLiked: json['isLiked'] ?? json['liked'] ?? false,
      redirect: json['redirect'] != null ? ReelRedirect.fromJson(json['redirect']) : null,
      createdAt: json['createdAt'] ?? '',
      youtubeId: yId ?? extractedId,
      embedUrl: eUrl,
      isYoutube: isYtVideo,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'videoUrl': videoUrl,
        'videoType': videoType,
        'thumbnailUrl': thumbnailUrl,
        'duration': duration,
        'tags': tags,
        'viewsCount': viewsCount,
        'likesCount': likesCount,
        'sharesCount': sharesCount,
        'isLiked': isLiked,
        'redirect': redirect?.toJson(),
        'createdAt': createdAt,
        'youtubeId': youtubeId,
        'embedUrl': embedUrl,
        'isYoutube': isYoutube,
      };

  String? getParsedYouTubeId() {
    if (youtubeId != null && youtubeId!.isNotEmpty) {
      return youtubeId;
    }
    return extractYouTubeId(videoUrl) ?? (embedUrl != null ? extractYouTubeId(embedUrl!) : null);
  }

  bool get isYouTubeVideo {
    if (isYoutube || videoType.toLowerCase() == 'youtube') {
      return true;
    }
    if (youtubeId != null && youtubeId!.isNotEmpty) {
      return true;
    }
    if (videoUrl.contains('youtube.com') ||
        videoUrl.contains('youtu.be') ||
        videoUrl.contains('youtube-nocookie.com')) {
      return true;
    }
    return getParsedYouTubeId() != null;
  }
}

String? extractYouTubeId(String url) {
  if (url.isEmpty) return null;
  final cleanUrl = url.trim();

  // 1. RegExp matching YouTube shorts, watch, embed, live, v, youtu.be, etc.
  final RegExp regExp = RegExp(
    r'(?:youtube\.com\/(?:[^\/]+\/.+\/|(?:v|e(?:mbed)?|shorts|live)\/|.*[?&]v=)|youtu\.be\/)([^"&?\/\s]{11})',
    caseSensitive: false,
  );
  final Match? match = regExp.firstMatch(cleanUrl);
  if (match != null && match.groupCount >= 1) {
    return match.group(1);
  }

  // 2. Try parsing via Uri
  try {
    final uri = Uri.parse(cleanUrl);
    if (uri.host.contains('youtube.com') || uri.host.contains('youtu.be') || uri.host.contains('youtube-nocookie.com')) {
      if (uri.queryParameters.containsKey('v')) {
        final v = uri.queryParameters['v'];
        if (v != null && v.length >= 11) return v.substring(0, 11);
      }
      final segments = uri.pathSegments;
      if (segments.isNotEmpty) {
        for (int i = 0; i < segments.length; i++) {
          if ((segments[i] == 'shorts' || segments[i] == 'embed' || segments[i] == 'live' || segments[i] == 'v') &&
              i + 1 < segments.length) {
            final id = segments[i + 1];
            if (id.length >= 11) {
              return id.substring(0, 11);
            }
          }
        }
        if (segments.last.length >= 11) {
          return segments.last.substring(0, 11);
        }
      }
    }
  } catch (_) {}

  // 3. Raw 11-char ID check
  if (cleanUrl.length == 11 && !RegExp(r'[^a-zA-Z0-9_-]').hasMatch(cleanUrl)) {
    return cleanUrl;
  }

  return null;
}

