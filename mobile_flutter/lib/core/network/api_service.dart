import 'dart:io';

import 'api_client.dart';

class ApiService {
  ApiService(this._client);
  final ApiClient _client;

  Future<Map<String, dynamic>> bootstrap() => _client.getMap('/v1/app/bootstrap');

  Future<Map<String, dynamic>> legalDocuments({String? type}) =>
      _client.getMap('/v1/app/legal-documents', query: {
        if (type != null && type.isNotEmpty) 'doc_type': type,
      });

  Future<Map<String, dynamic>> emailLogin({
    required String email,
    required String code,
    required bool agreed,
    required Map<String, String> versions,
    String? inviteCode,
    String? nickname,
  }) =>
      _client.postMap('/v1/auth/email-login', data: {
        'email': email,
        'code': code,
        'agreed': agreed,
        ...versions,
        if (inviteCode != null && inviteCode.isNotEmpty) 'invite_code': inviteCode,
        if (nickname != null && nickname.isNotEmpty) 'nickname': nickname,
      });

  Future<Map<String, dynamic>> socialLogin({
    required String provider,
    required String identityToken,
    required bool agreed,
    required Map<String, String> versions,
    String? email,
    String? nickname,
    String? inviteCode,
  }) =>
      _client.postMap('/v1/auth/$provider-login', data: {
        'identity_token': identityToken,
        'agreed': agreed,
        ...versions,
        'email': ?email,
        'nickname': ?nickname,
        if (inviteCode != null && inviteCode.isNotEmpty) 'invite_code': inviteCode,
      });

  Future<Map<String, dynamic>> me() => _client.getMap('/v1/auth/me');

  Future<Map<String, dynamic>> updateProfile({required String username, String? email}) =>
      _client.putMap('/v1/auth/profile', data: {
        'username': username,
        'email': ?email,
      });

  Future<Map<String, dynamic>> homeWeather() =>
      _client.getMap('/v1/home/weather-recommendation');

  Future<Map<String, dynamic>> lookDetail(String lookId) =>
      _client.getMap('/v1/tryon/looks/$lookId');

  Future<Map<String, dynamic>> marketGarments({
    String? category,
    String? sourceType,
    String? keyword,
    String sort = 'hot',
    int page = 1,
    int pageSize = 20,
  }) =>
      _client.getMap('/v1/market/garments', query: {
        'category': ?category,
        'source_type': ?sourceType,
        'keyword': ?keyword,
        'sort': sort,
        'page': page,
        'page_size': pageSize,
      });

  Future<Map<String, dynamic>> shareGarmentToMarket(String garmentId) =>
      _client.postMap('/v1/market/garments/share', data: {'garment_id': garmentId});

  Future<Map<String, dynamic>> collectMarketGarment(String marketId) =>
      _client.postMap('/v1/market/garments/$marketId/collect');

  Future<Map<String, dynamic>> updateMe(Map<String, dynamic> data) =>
      _client.patchMap('/v1/auth/me', data: data);

  Future<void> deleteAccount() => _client.deleteVoid('/v1/auth/account');

  Future<Map<String, dynamic>> revokePortrait() =>
      _client.postMap('/v1/auth/revoke-portrait');

  Future<List<Map<String, dynamic>>> avatars(String userId) =>
      _client.getList('/v1/avatars', query: {'user_id': userId});

  Future<Map<String, dynamic>> uploadAvatar({
    required List<File> files,
    required String userId,
  }) =>
      _client.uploadMany('/v1/avatars/upload', files: files, query: {'user_id': userId});

  /// v1.1 双槽位建档：1 张全身照 + 1 张正面大头照。
  Future<Map<String, dynamic>> uploadAvatarPair({
    required File fullbody,
    required File portrait,
    required String userId,
  }) =>
      _client.uploadDual(
        '/v1/avatars/upload',
        first: fullbody,
        firstField: 'files',
        second: portrait,
        secondField: 'face',
        query: {'user_id': userId},
      );

  Future<void> deleteAvatar(String avatarId) => _client.deleteVoid('/v1/avatars/$avatarId');

  Future<List<Map<String, dynamic>>> garments(String ownerId) =>
      _client.getList('/v1/garments', query: {'owner_id': ownerId});

  Future<Map<String, dynamic>> uploadGarment({
    required File file,
    required String ownerId,
    required String category,
    required int layer,
    String name = '',
  }) =>
      _client.upload(
        '/v1/garments/upload',
        file: file,
        fields: {
          'owner_id': ownerId,
          'category': category,
          'layer': layer,
          'name': name,
        },
      );

  Future<Map<String, dynamic>> importGarmentUrl({
    required String url,
    required String ownerId,
    String category = 'auto',
    int layer = 1,
    String name = '',
  }) =>
      _client.postMap('/v1/garments/import-url', data: {
        'url': url,
        'owner_id': ownerId,
        'category': category,
        'layer': layer,
        'name': name,
      });

  Future<void> deleteGarment(String id) => _client.deleteVoid('/v1/garments/$id');

  Future<List<Map<String, dynamic>>> outfits({String? avatarId}) =>
      _client.getList('/v1/outfits', query: {'avatar_id': ?avatarId});

  Future<void> deleteOutfit(String id) => _client.deleteVoid('/v1/outfits/$id');

  Future<Map<String, dynamic>> tryon({
    required String avatarId,
    required List<String> garmentIds,
    required String pose,
    required String mood,
  }) =>
      _client.postMap('/v1/outfits/tryon', data: {
        'avatar_id': avatarId,
        'garment_ids': garmentIds,
        'pose': pose,
        'mood': mood,
      });

  Future<Map<String, dynamic>> job(String jobId) => _client.getMap('/v1/jobs/$jobId');

  /// 外部导出：返回正常单画面成片地址（绝不导出左右拼接的 alpha 视频）。
  Future<Map<String, dynamic>> videoExport(String taskId, {String theme = 'dark'}) =>
      _client.getMap('/v1/videos/$taskId/export', query: {'theme': theme});

  Future<Map<String, dynamic>> createVideo({
    required String outfitId,
    required String poseId,
    required String mood,
  }) =>
      _client.postMap('/v1/outfits/$outfitId/video', data: {'pose_id': poseId, 'mood': mood});

  Future<Map<String, dynamic>> communityPosts({
    String tab = 'recommend',
    int page = 1,
    int pageSize = 12,
    String? keyword,
  }) =>
      _client.getMap('/v1/community/posts', query: {
        'tab': tab,
        'page': page,
        'page_size': pageSize,
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
      });

  Future<Map<String, dynamic>> communityPost(String id) =>
      _client.getMap('/v1/community/posts/$id');

  Future<Map<String, dynamic>> toggleLike(String postId) =>
      _client.postMap('/v1/community/posts/$postId/like');

  Future<Map<String, dynamic>> createPost(Map<String, dynamic> data) =>
      _client.postMap('/v1/community/posts', data: data);

  Future<Map<String, dynamic>> reportPost(String postId, {required String reason, String detail = ''}) =>
      _client.postMap('/v1/community/posts/$postId/report', data: {'reason': reason, 'detail': detail});

  Future<Map<String, dynamic>> blockUser(String userId) =>
      _client.postMap('/v1/community/users/$userId/block');

  Future<Map<String, dynamic>> unblockUser(String userId) =>
      _client.deleteMap('/v1/community/users/$userId/block');

  Future<Map<String, dynamic>> blocks() => _client.getMap('/v1/community/blocks');

  Future<Map<String, dynamic>> adoptPost(String postId) =>
      _client.postMap('/v1/community/posts/$postId/adopt');

  Future<Map<String, dynamic>> growth() => _client.getMap('/v1/growth/overview');

  Future<Map<String, dynamic>> checkin() => _client.postMap('/v1/growth/checkin');

  Future<Map<String, dynamic>> equipTitle(String? titleId) =>
      _client.postMap('/v1/growth/titles/equip', data: {'title_id': titleId});

  Future<Map<String, dynamic>> equipLevel(int level) =>
      _client.postMap('/v1/growth/levels/equip', data: {'level': level});

  Future<Map<String, dynamic>> pointsLedger({String filter = 'all'}) =>
      _client.getMap('/v1/points/ledger', query: {'filter': filter});

  Future<Map<String, dynamic>> earnings() => _client.getMap('/v1/earnings/overview');

  Future<Map<String, dynamic>> createOrder(String skuCode) =>
      _client.postMap('/v1/orders', data: {'sku_code': skuCode});

  Future<Map<String, dynamic>> mockPay(String orderNo) =>
      _client.postMap('/v1/orders/$orderNo/mock-pay');

  Future<Map<String, dynamic>> orderMine() => _client.getMap('/v1/orders/mine');

  Future<Map<String, dynamic>> refundRequest(String orderNo, {String reason = '海外用户申请退款'}) =>
      _client.postMap('/v1/orders/$orderNo/refund-request', data: {'reason': reason});
}
