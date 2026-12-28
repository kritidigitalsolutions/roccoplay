import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:roccoplay/app/routes/app_routes.dart';
import 'package:roccoplay/app/theme/app_colors.dart';
import 'package:roccoplay/data/models/response_model/content_response_model/content_model.dart';
import 'package:roccoplay/data/models/response_model/reel_model/reel_model.dart';
import 'package:roccoplay/view_model/reel_controller/reel_controller.dart';
import 'package:roccoplay/view_model/content_controller/content_controller.dart';
import 'package:roccoplay/view_model/home_controller/home_controller.dart';
import 'package:roccoplay/utils/share_helper.dart';
import 'package:roccoplay/view_model/auth_controller/auth_controller.dart';
import 'package:roccoplay/utils/custom_snackbar.dart';
import 'package:roccoplay/utils/app_session.dart';
import 'package:flutter/rendering.dart';

class ReelsPage extends StatefulWidget {
  const ReelsPage({super.key});

  @override
  State<ReelsPage> createState() => _ReelsPageState();
}

class _ReelsPageState extends State<ReelsPage> {
  late final ReelController reelController;
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    reelController = Get.isRegistered<ReelController>()
        ? Get.find<ReelController>()
        : Get.put(ReelController());
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final HomeController? homeController = Get.isRegistered<HomeController>()
        ? Get.find<HomeController>()
        : null;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Obx(() {
        if (reelController.isLoading.value && reelController.reelsList.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.buttonColor),
          );
        }

        final reelsList = reelController.reelsList;

        if (reelsList.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.video_library_outlined, color: Colors.white54, size: 60),
                const SizedBox(height: 14),
                const Text(
                  "No reels available",
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.buttonColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  icon: const Icon(Icons.refresh, color: Colors.white, size: 18),
                  label: const Text("Refresh", style: TextStyle(color: Colors.white)),
                  onPressed: () => reelController.fetchReels(refresh: true),
                ),
              ],
            ),
          );
        }

        final bool isTabSelected = homeController == null || homeController.selectedIndex.value == 2;

        return RefreshIndicator(
          color: AppColors.buttonColor,
          backgroundColor: Colors.black,
          onRefresh: () async {
            await reelController.fetchReels(refresh: true);
          },
          child: PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            pageSnapping: false, // ye zaroori hai, warna custom physics nahi chalegi
            physics: const SensitivePageScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),
            ),
            allowImplicitScrolling: true,
            itemCount: reelsList.length,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
              });
              // Fetch more when reaching near the end
              if (index >= reelsList.length - 2 && reelController.hasMore) {
                reelController.fetchReels();
              }
            },
            itemBuilder: (context, index) {
              final reel = reelsList[index];
              final bool isActive = isTabSelected && (_currentIndex == index);
              return ReelItemWidget(
                key: ValueKey(reel.id), // video dusri reel me mix na ho
                reel: reel,
                isActive: isActive,
              );
            },
          ),
        );
      }),
    );
  }
}

class ReelItemWidget extends StatefulWidget {
  final ReelModel reel;
  final bool isActive;

  const ReelItemWidget({
    super.key,
    required this.reel,
    required this.isActive,
  });

  @override
  State<ReelItemWidget> createState() => _ReelItemWidgetState();
}

class _ReelItemWidgetState extends State<ReelItemWidget> {
  VideoPlayerController? _videoController;
  bool _isInitialized = false;
  bool _isPlaying = true;
  bool _isMuted = false;
  bool _viewCounted = false;
  late final ReelController _reelController;

  bool get _isLoggedIn =>
      (Get.isRegistered<AuthController>() &&
          Get.find<AuthController>().isLoggedIn.value) ||
      AppSession.getLogin();

  @override
  void initState() {
    super.initState();
    _reelController = Get.find<ReelController>();
    if (!widget.reel.isYouTubeVideo) {
      _initVideo();
    } else {
      if (widget.isActive) {
        _startViewTimer();
      }
    }
  }

  void _initVideo() async {
    final url = widget.reel.videoUrl;
    if (url.isEmpty || widget.reel.isYouTubeVideo) return;

    try {
      _videoController = VideoPlayerController.networkUrl(Uri.parse(url));
      await _videoController!.initialize();
      _videoController!.setLooping(true);
      if (widget.isActive) {
        await _videoController!.play();
        _isPlaying = true;
        _startViewTimer();
      }
      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (e) {
      debugPrint("Reel video error: $e");
    }
  }

  void _startViewTimer() {
    if (_viewCounted) return;
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted && widget.isActive && !_viewCounted) {
        _viewCounted = true;
        _reelController.trackView(widget.reel.id);
      }
    });
  }

  @override
  void didUpdateWidget(covariant ReelItemWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reel.isYouTubeVideo) {
      if (widget.isActive && !oldWidget.isActive) {
        _startViewTimer();
      }
      return;
    }

    if (_videoController != null && _isInitialized) {
      if (widget.isActive) {
        _videoController!.play();
        setState(() {
          _isPlaying = true;
        });
        _startViewTimer();
      } else {
        _videoController!.pause();
        setState(() {
          _isPlaying = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  void _togglePlayPause() {
    setState(() {
      _isPlaying = !_isPlaying;
    });

    if (!widget.reel.isYouTubeVideo && _videoController != null && _isInitialized) {
      if (_isPlaying) {
        _videoController!.play();
      } else {
        _videoController!.pause();
      }
    }
  }

  void _toggleMute() {
    setState(() {
      _isMuted = !_isMuted;
    });

    if (!widget.reel.isYouTubeVideo && _videoController != null && _isInitialized) {
      _videoController!.setVolume(_isMuted ? 0.0 : 1.0);
    }
  }

  void _navigateToMovie() {
    final redirect = widget.reel.redirect;
    final contentController = Get.isRegistered<ContentController>()
        ? Get.find<ContentController>()
        : Get.put(ContentController());

    ContentModel? matchedContent;
    if (redirect != null && redirect.contentId.isNotEmpty) {
      try {
        matchedContent = contentController.allContent.firstWhere(
          (c) => c.id == redirect.contentId || c.slug == redirect.slug,
        );
      } catch (_) {}
    }

    final contentModel = matchedContent ??
        ContentModel(
          id: redirect?.contentId.isNotEmpty == true ? redirect!.contentId : widget.reel.id,
          title: redirect?.contentTitle.isNotEmpty == true ? redirect!.contentTitle : widget.reel.title,
          description: widget.reel.description,
          genre: widget.reel.tags,
          releaseYear: DateTime.now().year,
          language: 'Hindi',
          poster: redirect?.contentPoster.isNotEmpty == true ? redirect!.contentPoster : widget.reel.thumbnailUrl,
          banner: redirect?.contentBanner.isNotEmpty == true ? redirect!.contentBanner : widget.reel.thumbnailUrl,
          videoUrl: widget.reel.videoUrl,
          isPremium: false,
          rating: 4.5,
          category: widget.reel.tags,
          slug: redirect?.slug ?? '',
          contentType: redirect?.contentType ?? 'movie',
        );

    Get.toNamed(AppRoutes.dramaDetails, arguments: contentModel);
  }

  Widget _buildThumbnailPlaceholder() {
    final thumb = widget.reel.thumbnailUrl.isNotEmpty
        ? widget.reel.thumbnailUrl
        : (widget.reel.getParsedYouTubeId() != null
            ? 'https://img.youtube.com/vi/${widget.reel.getParsedYouTubeId()}/hqdefault.jpg'
            : (widget.reel.redirect?.contentPoster ?? ''));

    if (thumb.isNotEmpty) {
      return Image.network(
        thumb,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: Colors.grey[950],
          child: const Center(
            child: Icon(Icons.movie, color: Colors.white54, size: 64),
          ),
        ),
      );
    }
    return Container(
      color: Colors.grey[950],
      child: const Center(
        child: Icon(Icons.movie, color: Colors.white54, size: 64),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isYouTube = widget.reel.isYouTubeVideo;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _togglePlayPause,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Video Player or YouTube InAppWebView
          if (isYouTube)
            IgnorePointer(
              ignoring: true,
              child: YouTubeReelPlayer(
                reel: widget.reel,
                isActive: widget.isActive,
                isPlaying: _isPlaying,
                isMuted: _isMuted,
              ),
            )
          else if (_isInitialized && _videoController != null)
            Center(
              child: SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _videoController!.value.size.width,
                    height: _videoController!.value.size.height,
                    child: VideoPlayer(_videoController!),
                  ),
                ),
              ),
            )
          else
            _buildThumbnailPlaceholder(),

          // Gradient overlay
          IgnorePointer(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black54,
                    Colors.transparent,
                    Colors.black87,
                  ],
                  stops: [0.0, 0.4, 1.0],
                ),
              ),
            ),
          ),

          // Play/Pause indicator if paused
          if (!_isPlaying)
            Center(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: Colors.black45,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  size: 64,
                  color: Colors.white,
                ),
              ),
            ),

          // Top Header: Logo on Left, Views Badge on Right
          Positioned(
            top: 12,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Image.asset(
                  'assets/images/roccoplay_logo.png',
                  height: 38,
                  errorBuilder: (context, error, stackTrace) => const Text(
                    "RoccoPlay",
                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white24, width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.visibility, size: 14, color: Colors.white),
                      const SizedBox(width: 5),
                      Text(
                        _formatViews(widget.reel.viewsCount),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Bottom Left: Mute/Unmute Speaker Button
          Positioned(
            left: 16,
            bottom: 105,
            child: GestureDetector(
              onTap: _toggleMute,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white24, width: 1),
                ),
                child: Icon(
                  _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ),

          // Right Side Actions: Movie, Share, Like
          Positioned(
            right: 16,
            bottom: 105,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 1. MOVIE OPTION ("Movie")
                _buildActionButton(
                  icon: Icons.movie_creation_outlined,
                  color: AppColors.buttonColor,
                  label: widget.reel.redirect?.buttonText ?? "Movie",
                  onTap: _navigateToMovie,
                ),
                const SizedBox(height: 16),

                // 2. SHARE OPTION ("Share")
                _buildActionButton(
                  icon: Icons.share_rounded,
                  color: Colors.white,
                  label: "${widget.reel.sharesCount}",
                  onTap: () async {
                    if (!_isLoggedIn) {
                      CustomSnackbar.show(
                        title: "Login Required",
                        message: "Please sign in to share reels",
                        isError: true,
                      );
                      Get.toNamed(AppRoutes.signIn);
                      return;
                    }
                    _reelController.trackShare(widget.reel.id);
                    await ShareHelper.shareContent(
                      title: widget.reel.title,
                      slug: widget.reel.redirect?.slug ?? '',
                      imageUrl: widget.reel.thumbnailUrl,
                    );
                  },
                ),
                const SizedBox(height: 16),

                // 3. LIKE OPTION (Heart + Count)
                _buildActionButton(
                  icon: widget.reel.isLiked ? Icons.favorite : Icons.favorite_border,
                  color: widget.reel.isLiked ? Colors.red : Colors.white,
                  label: "${widget.reel.likesCount}",
                  onTap: () {
                    if (!_isLoggedIn) {
                      CustomSnackbar.show(
                        title: "Login Required",
                        message: "Please sign in to like reels",
                        isError: true,
                      );
                      Get.toNamed(AppRoutes.signIn);
                      return;
                    }
                    _reelController.toggleLike(widget.reel.id);
                  },
                ),
              ],
            ),
          ),

          // Bottom Info: Title, Genre, Description
          Positioned(
            left: 16,
            right: 85,
            bottom: 95,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.reel.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                  ),
                ),
                const SizedBox(height: 4),
                if (widget.reel.tags.isNotEmpty)
                  Text(
                    widget.reel.tags.join(' • '),
                    style: const TextStyle(
                      color: AppColors.buttonColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  widget.reel.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatViews(int views) {
    if (views >= 1000000) {
      return "${(views / 1000000).toStringAsFixed(1)}M";
    } else if (views >= 1000) {
      return "${(views / 1000).toStringAsFixed(1)}k";
    }
    return "$views";
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.55),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24, width: 1),
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class YouTubeReelPlayer extends StatefulWidget {
  final ReelModel reel;
  final bool isActive;
  final bool isPlaying;
  final bool isMuted;

  const YouTubeReelPlayer({
    super.key,
    required this.reel,
    required this.isActive,
    required this.isPlaying,
    required this.isMuted,
  });

  @override
  State<YouTubeReelPlayer> createState() => _YouTubeReelPlayerState();
}

class _YouTubeReelPlayerState extends State<YouTubeReelPlayer> {
  InAppWebViewController? _webViewController;
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void didUpdateWidget(covariant YouTubeReelPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      if (widget.isActive && widget.isPlaying) {
        playVideo();
      } else {
        pauseVideo();
      }
    } else if (oldWidget.isPlaying != widget.isPlaying) {
      if (widget.isPlaying && widget.isActive) {
        playVideo();
      } else {
        pauseVideo();
      }
    }

    if (oldWidget.isMuted != widget.isMuted) {
      if (widget.isMuted) {
        muteVideo();
      } else {
        unmuteVideo();
      }
    }
  }

  void playVideo() {
    _webViewController?.evaluateJavascript(source: "playVideo();");
  }

  void pauseVideo() {
    _webViewController?.evaluateJavascript(source: "pauseVideo();");
  }

  void muteVideo() {
    _webViewController?.evaluateJavascript(source: "muteVideo();");
  }

  void unmuteVideo() {
    _webViewController?.evaluateJavascript(source: "unmuteVideo();");
  }

  String _buildIframeHtml(String videoId) {
    final autoplayBool = widget.isActive && widget.isPlaying;
    final muteBool = widget.isMuted;
    final autoplayInt = autoplayBool ? 1 : 0;
    final muteInt = muteBool ? 1 : 0;

    return '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
  <style>
    * { margin: 0; padding: 0; box-sizing: border-box; }
    html, body {
      width: 100%;
      height: 100%;
      background-color: #000000;
      overflow: hidden;
      margin: 0;
      padding: 0;
    }
    #player-wrapper {
      position: absolute;
      top: 0;
      left: 0;
      width: 100%;
      height: 100%;
      display: flex;
      justify-content: center;
      align-items: center;
      background-color: #000000;
      overflow: hidden;
    }
    #player {
      width: 100%;
      height: 100%;
    }
    iframe {
      width: 100% !important;
      height: 100% !important;
      border: 0 !important;
    }
  </style>
</head>
<body>
  <div id="player-wrapper">
    <div id="player"></div>
  </div>

  <script src="https://www.youtube.com/iframe_api"></script>
  <script>
    var player = null;
    var isReady = false;
    var desiredPlay = $autoplayBool;
    var desiredMute = $muteBool;

    function onYouTubeIframeAPIReady() {
      player = new YT.Player('player', {
        width: '100%',
        height: '100%',
        videoId: '$videoId',
        playerVars: {
          'autoplay': $autoplayInt,
          'mute': $muteInt,
          'controls': 0,
          'playsinline': 1,
          'loop': 1,
          'playlist': '$videoId',
          'modestbranding': 1,
          'rel': 0,
          'showinfo': 0,
          'iv_load_policy': 3,
          'disablekb': 1,
          'fs': 0,
          'origin': 'https://www.youtube-nocookie.com'
        },
        events: {
          'onReady': onPlayerReady,
          'onStateChange': onPlayerStateChange,
          'onError': onPlayerError
        }
      });
    }

    function onPlayerReady(event) {
      isReady = true;
      if (desiredPlay) {
        event.target.playVideo();
        if (!desiredMute) {
          event.target.unMute();
        }
      } else {
        event.target.pauseVideo();
      }
      try {
        if (window.flutter_inappwebview) {
          window.flutter_inappwebview.callHandler('onPlayerReady');
        }
      } catch(e) {}
    }

    function onPlayerStateChange(event) {
      if (event.data === 0) { // ENDED
        if (player && player.playVideo) {
          player.playVideo();
        }
      }
      try {
        if (window.flutter_inappwebview) {
          window.flutter_inappwebview.callHandler('onPlayerStateChange', event.data);
        }
      } catch(e) {}
    }

    function onPlayerError(event) {
      try {
        if (window.flutter_inappwebview) {
          window.flutter_inappwebview.callHandler('onPlayerError', event.data);
        }
      } catch(e) {}
    }

    function playVideo() {
      desiredPlay = true;
      if (isReady && player && player.playVideo) {
        player.playVideo();
      }
    }

    function pauseVideo() {
      desiredPlay = false;
      if (isReady && player && player.pauseVideo) {
        player.pauseVideo();
      }
    }

    function muteVideo() {
      desiredMute = true;
      if (isReady && player && player.mute) {
        player.mute();
      }
    }

    function unmuteVideo() {
      desiredMute = false;
      if (isReady && player && player.unMute) {
        player.unMute();
      }
    }
  </script>
</body>
</html>
''';
  }

  @override
  Widget build(BuildContext context) {
    final videoId = widget.reel.getParsedYouTubeId();
    final thumbUrl = widget.reel.thumbnailUrl.isNotEmpty
        ? widget.reel.thumbnailUrl
        : (videoId != null && videoId.isNotEmpty
            ? 'https://img.youtube.com/vi/$videoId/hqdefault.jpg'
            : (widget.reel.redirect?.contentPoster ?? ''));

    if (videoId == null || videoId.isEmpty) {
      return Container(
        color: Colors.black,
        child: Center(
          child: Image.network(
            thumbUrl,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => const Icon(Icons.movie, color: Colors.white54, size: 64),
          ),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Instant thumbnail placeholder while video loads
        Image.network(
          thumbUrl,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(color: Colors.black),
        ),

        // 2. InAppWebView with YouTube Player
        InAppWebView(
          initialData: InAppWebViewInitialData(
            data: _buildIframeHtml(videoId),
            mimeType: "text/html",
            encoding: "utf-8",
            baseUrl: WebUri("https://www.youtube-nocookie.com"),
          ),
          initialSettings: InAppWebViewSettings(
            mediaPlaybackRequiresUserGesture: false,
            allowsInlineMediaPlayback: true,
            javaScriptEnabled: true,
            domStorageEnabled: true,
            databaseEnabled: true,
            useHybridComposition: true,
            transparentBackground: true,
            supportZoom: false,
            allowsPictureInPictureMediaPlayback: false,
            useWideViewPort: true,
            loadWithOverviewMode: true,
            verticalScrollBarEnabled: false,
            horizontalScrollBarEnabled: false,
            cacheEnabled: true,
            userAgent: "Mozilla/5.0 (Linux; Android 14; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36",
          ),
          onWebViewCreated: (controller) {
            _webViewController = controller;
            controller.addJavaScriptHandler(
              handlerName: 'onPlayerReady',
              callback: (args) {
                if (mounted) {
                  setState(() {
                    _isLoading = false;
                  });
                }
              },
            );
            controller.addJavaScriptHandler(
              handlerName: 'onPlayerStateChange',
              callback: (args) {
                if (args.isNotEmpty && args[0] == 1) { // 1 = PLAYING
                  if (mounted && _isLoading) {
                    setState(() {
                      _isLoading = false;
                    });
                  }
                }
              },
            );
            controller.addJavaScriptHandler(
              handlerName: 'onPlayerError',
              callback: (args) {
                debugPrint("YouTube Player Error for $videoId: $args");
                if (mounted) {
                  setState(() {
                    _hasError = true;
                    _isLoading = false;
                  });
                }
              },
            );
          },
          shouldOverrideUrlLoading: (controller, navigationAction) async {
            final url = navigationAction.request.url?.toString() ?? '';
            if (navigationAction.isForMainFrame) {
              if (url.startsWith('data:') || url.contains('about:blank') || url.contains('youtube-nocookie.com')) {
                return NavigationActionPolicy.ALLOW;
              }
              return NavigationActionPolicy.CANCEL;
            }
            return NavigationActionPolicy.ALLOW;
          },
          onLoadStop: (controller, url) {
            if (widget.isActive && widget.isPlaying) {
              playVideo();
            } else {
              pauseVideo();
            }
          },
          onReceivedError: (controller, request, error) {
            debugPrint("InAppWebView error: ${error.description}");
          },
        ),

        // 3. Subtle loader while buffering
        if (_isLoading && !_hasError)
          const Center(
            child: CircularProgressIndicator(color: AppColors.buttonColor),
          ),

        // 4. Fallback if YouTube restricted playback on external sites
        if (_hasError)
          Container(
            color: Colors.black87,
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.info_outline, color: Colors.white70, size: 48),
                  const SizedBox(height: 12),
                  const Text(
                    "Video playback is restricted by YouTube owner on third-party apps.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.buttonColor),
                    icon: const Icon(Icons.open_in_new, color: Colors.white, size: 18),
                    label: const Text("Watch on YouTube", style: TextStyle(color: Colors.white)),
                    onPressed: () {
                      launchUrl(
                        Uri.parse("https://www.youtube.com/watch?v=$videoId"),
                        mode: LaunchMode.externalApplication,
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class SensitivePageScrollPhysics extends PageScrollPhysics {
  const SensitivePageScrollPhysics({super.parent});

  /// Page height ka 8% drag = next/previous reel
  static const double _dragThreshold = 0.08;

  @override
  SensitivePageScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return SensitivePageScrollPhysics(parent: buildParent(ancestor));
  }

  @override
  double get minFlingDistance => 8.0;

  @override
  double get minFlingVelocity => 50.0;

  @override
  SpringDescription get spring => SpringDescription.withDampingRatio(
    mass: 0.5,
    stiffness: 200.0,
    ratio: 1.1, // no bounce
  );

  @override
  Simulation? createBallisticSimulation(
      ScrollMetrics position,
      double velocity,
      ) {
    if ((velocity <= 0.0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0.0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }

    final Tolerance tolerance = toleranceFor(position);
    final double page = position.pixels / position.viewportDimension;
    final ScrollDirection direction = position is ScrollPosition
        ? position.userScrollDirection
        : ScrollDirection.idle;

    double target;
    if (velocity > tolerance.velocity) {
      target = page.floorToDouble() + 1; // flick up: next
    } else if (velocity < -tolerance.velocity) {
      target = page.ceilToDouble() - 1; // flick down: previous
    } else if (direction == ScrollDirection.reverse) {
      final double base = page.floorToDouble(); // slow drag up
      target = page - base > _dragThreshold ? base + 1 : base;
    } else if (direction == ScrollDirection.forward) {
      final double base = page.ceilToDouble(); // slow drag down
      target = base - page > _dragThreshold ? base - 1 : base;
    } else {
      target = page.roundToDouble();
    }

    final double targetPixels = (target * position.viewportDimension).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );

    if ((targetPixels - position.pixels).abs() <= tolerance.distance) {
      return null;
    }

    return ScrollSpringSimulation(
      spring,
      position.pixels,
      targetPixels,
      velocity,
      tolerance: tolerance,
    );
  }
}