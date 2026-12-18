import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// 图片缓存：7 天磁盘缓存，列表卡片按需解码，避免重复下载大图。
final CacheManager vestiaImageCacheManager = CacheManager(
  Config(
    'vestia_images_v1',
    stalePeriod: const Duration(days: 7),
    maxNrOfCacheObjects: 400,
  ),
);

/// 展示视频缓存：30 天磁盘缓存，首次边下边播，后续直接本地秒播。
final CacheManager vestiaVideoCacheManager = CacheManager(
  Config(
    'vestia_videos_v1',
    stalePeriod: const Duration(days: 30),
    maxNrOfCacheObjects: 24,
  ),
);
