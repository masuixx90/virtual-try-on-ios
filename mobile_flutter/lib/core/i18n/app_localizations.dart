import 'package:flutter/material.dart';

enum AppLocale { zhHans, zhHant, en }

extension AppLocaleX on AppLocale {
  String get code => switch (this) {
        AppLocale.zhHans => 'zh-Hans',
        AppLocale.zhHant => 'zh-Hant',
        AppLocale.en => 'en',
      };

  Locale get locale => switch (this) {
        AppLocale.zhHans => const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
        AppLocale.zhHant => const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
        AppLocale.en => const Locale('en'),
      };

  String get label => switch (this) {
        AppLocale.zhHans => '简体中文',
        AppLocale.zhHant => '繁體中文',
        AppLocale.en => 'English',
      };

  static AppLocale fromCode(String? code) {
    final value = (code ?? '').toLowerCase();
    if (value.startsWith('zh')) {
      if (value.contains('hant') || value.contains('tw') || value.contains('hk') || value.contains('mo')) {
        return AppLocale.zhHant;
      }
      return AppLocale.zhHans;
    }
    if (value.startsWith('en')) return AppLocale.en;
    return AppLocale.zhHans;
  }
}

class AppStrings {
  AppStrings(this.locale);
  final AppLocale locale;

  String t(String key, [Map<String, String>? vars]) {
    final table = _values[key];
    var text = table?[locale] ?? table?[AppLocale.zhHans] ?? key;
    if (vars != null) {
      vars.forEach((k, v) => text = text.replaceAll('{$k}', v));
    }
    return text;
  }

  static AppLocalizationsDelegate get delegate => AppLocalizationsDelegate();

  static const Map<String, Map<AppLocale, String>> _values = {
    'appName': {AppLocale.zhHans: 'VESTIA', AppLocale.zhHant: 'VESTIA', AppLocale.en: 'VESTIA'},
    'slogan': {
      AppLocale.zhHans: 'AI 虚拟试衣 · 私人高定衣橱',
      AppLocale.zhHant: 'AI 虛擬試衣 · 私人高訂衣櫥',
      AppLocale.en: 'AI VIRTUAL ATELIER',
    },
    'tabHome': {AppLocale.zhHans: '首页', AppLocale.zhHant: '首頁', AppLocale.en: 'Home'},
    'tabWardrobe': {AppLocale.zhHans: '衣柜', AppLocale.zhHant: '衣櫥', AppLocale.en: 'Wardrobe'},
    'tabFitting': {AppLocale.zhHans: '试衣间', AppLocale.zhHant: '試衣間', AppLocale.en: 'Atelier'},
    'tabCommunity': {AppLocale.zhHans: '社区', AppLocale.zhHant: '社群', AppLocale.en: 'Community'},
    'tabProfile': {AppLocale.zhHans: '我的', AppLocale.zhHant: '我的', AppLocale.en: 'Me'},

    'confirm': {AppLocale.zhHans: '确定', AppLocale.zhHant: '確定', AppLocale.en: 'Confirm'},
    'cancel': {AppLocale.zhHans: '取消', AppLocale.zhHant: '取消', AppLocale.en: 'Cancel'},
    'save': {AppLocale.zhHans: '保存', AppLocale.zhHant: '儲存', AppLocale.en: 'Save'},
    'delete': {AppLocale.zhHans: '删除', AppLocale.zhHant: '刪除', AppLocale.en: 'Delete'},
    'retry': {AppLocale.zhHans: '重试', AppLocale.zhHant: '重試', AppLocale.en: 'Retry'},
    'loading': {AppLocale.zhHans: '加载中…', AppLocale.zhHant: '載入中…', AppLocale.en: 'Loading…'},
    'empty': {AppLocale.zhHans: '暂无内容', AppLocale.zhHant: '暫無內容', AppLocale.en: 'Nothing here yet'},
    'seeAll': {AppLocale.zhHans: '查看全部', AppLocale.zhHant: '查看全部', AppLocale.en: 'See all'},
    'done': {AppLocale.zhHans: '完成', AppLocale.zhHant: '完成', AppLocale.en: 'Done'},
    'close': {AppLocale.zhHans: '关闭', AppLocale.zhHant: '關閉', AppLocale.en: 'Close'},
    'submit': {AppLocale.zhHans: '提交', AppLocale.zhHant: '提交', AppLocale.en: 'Submit'},
    'search': {AppLocale.zhHans: '搜索', AppLocale.zhHant: '搜尋', AppLocale.en: 'Search'},
    'all': {AppLocale.zhHans: '全部', AppLocale.zhHant: '全部', AppLocale.en: 'All'},
    'points': {AppLocale.zhHans: '积分', AppLocale.zhHant: '積分', AppLocale.en: 'Credits'},
    'free': {AppLocale.zhHans: '免费', AppLocale.zhHant: '免費', AppLocale.en: 'Free'},
    'pro': {AppLocale.zhHans: 'PRO', AppLocale.zhHant: 'PRO', AppLocale.en: 'PRO'},
    'plus': {AppLocale.zhHans: 'PLUS', AppLocale.zhHant: 'PLUS', AppLocale.en: 'PLUS'},
    'logout': {AppLocale.zhHans: '退出登录', AppLocale.zhHant: '登出', AppLocale.en: 'Sign out'},
    'login': {AppLocale.zhHans: '登录', AppLocale.zhHant: '登入', AppLocale.en: 'Sign in'},
    'optional': {AppLocale.zhHans: '选填', AppLocale.zhHant: '選填', AppLocale.en: 'Optional'},

    'loginTitle': {AppLocale.zhHans: '欢迎回到 VESTIA', AppLocale.zhHant: '歡迎回到 VESTIA', AppLocale.en: 'Welcome to VESTIA'},
    'loginSubtitle': {
      AppLocale.zhHans: '登录后开启你的 AI 私人试衣间',
      AppLocale.zhHant: '登入後開啟你的 AI 私人試衣間',
      AppLocale.en: 'Sign in to open your private AI fitting room',
    },
    'emailHint': {AppLocale.zhHans: '邮箱地址', AppLocale.zhHant: '電子郵件', AppLocale.en: 'Email address'},
    'codeHint': {AppLocale.zhHans: '验证码（侧签测试可填 000000）', AppLocale.zhHant: '驗證碼（側簽測試可填 000000）', AppLocale.en: 'Code (use 000000 for sideload testing)'},
    'loginBtn': {AppLocale.zhHans: '邮箱登录', AppLocale.zhHant: '電子郵件登入', AppLocale.en: 'Continue with email'},
    'appleBtn': {AppLocale.zhHans: '通过 Apple 登录', AppLocale.zhHant: '透過 Apple 登入', AppLocale.en: 'Continue with Apple'},
    'googleBtn': {AppLocale.zhHans: '通过 Google 登录', AppLocale.zhHant: '透過 Google 登入', AppLocale.en: 'Continue with Google'},
    'orDivider': {AppLocale.zhHans: '或', AppLocale.zhHant: '或', AppLocale.en: 'or'},
    'inviteHint': {AppLocale.zhHans: '邀请码（选填）', AppLocale.zhHant: '邀請碼（選填）', AppLocale.en: 'Invite code (optional)'},
    'agreePrefix': {AppLocale.zhHans: '我已阅读并同意', AppLocale.zhHant: '我已閱讀並同意', AppLocale.en: 'I have read and accept the'},
    'agreeSuffix': {AppLocale.zhHans: '，并授权使用我的人像生成数字分身', AppLocale.zhHant: '，並授權使用我的人像生成數位分身', AppLocale.en: ', and consent to using my portrait for my digital twin.'},
    'terms': {AppLocale.zhHans: '《用户协议》', AppLocale.zhHant: '《使用者協議》', AppLocale.en: 'Terms of Service'},
    'privacy': {AppLocale.zhHans: '《隐私政策》', AppLocale.zhHant: '《隱私政策》', AppLocale.en: 'Privacy Policy'},
    'portrait': {AppLocale.zhHans: '《人像授权协议》', AppLocale.zhHant: '《人像授權協議》', AppLocale.en: 'Portrait Consent'},
    'mustAgree': {AppLocale.zhHans: '请先勾选并同意三份协议', AppLocale.zhHant: '請先勾選並同意三份協議', AppLocale.en: 'Please accept all three agreements first.'},
    'devAuthNote': {
      AppLocale.zhHans: '当前为侧签测试模式：任意邮箱 + 000000 即可登录',
      AppLocale.zhHant: '目前為側簽測試模式：任意電子郵件 + 000000 即可登入',
      AppLocale.en: 'Sideload test mode: any email + 000000 will sign you in.',
    },

    'homeGreeting': {AppLocale.zhHans: '晚上好', AppLocale.zhHant: '晚安', AppLocale.en: 'Good evening'},
    'homeHeroTitle': {AppLocale.zhHans: '今日穿搭灵感', AppLocale.zhHant: '今日穿搭靈感', AppLocale.en: 'Today’s edit'},
    'homeHeroSub': {
      AppLocale.zhHans: 'AI 为你生成 5 秒真人上身视频',
      AppLocale.zhHant: 'AI 為你生成 5 秒真人上身影片',
      AppLocale.en: 'AI renders your look in a 5-second video',
    },
    'startFitting': {AppLocale.zhHans: '开始试衣', AppLocale.zhHant: '開始試衣', AppLocale.en: 'Start fitting'},
    'buildAvatar': {AppLocale.zhHans: '创建数字分身', AppLocale.zhHant: '建立數位分身', AppLocale.en: 'Create digital twin'},
    'myWardrobe': {AppLocale.zhHans: '我的衣橱', AppLocale.zhHant: '我的衣櫥', AppLocale.en: 'My wardrobe'},
    'latestLooks': {AppLocale.zhHans: '最近穿搭', AppLocale.zhHant: '最近穿搭', AppLocale.en: 'Recent looks'},
    'styleMe': {AppLocale.zhHans: 'Style Me 求搭配', AppLocale.zhHant: 'Style Me 求搭配', AppLocale.en: 'Style Me'},
    'canvasPlay': {AppLocale.zhHans: '自由画布', AppLocale.zhHant: '自由畫布', AppLocale.en: 'Canvas studio'},
    'noLooks': {AppLocale.zhHans: '还没有穿搭记录，去试衣间创作第一套吧', AppLocale.zhHant: '還沒有穿搭紀錄，去試衣間創作第一套吧', AppLocale.en: 'No looks yet. Create your first edit in the Atelier.'},
    'quotaFree': {AppLocale.zhHans: '基础入库永久免费', AppLocale.zhHant: '基礎入庫永久免費', AppLocale.en: 'Basic imports are always free'},

    'wardrobeTitle': {AppLocale.zhHans: '我的衣橱', AppLocale.zhHant: '我的衣櫥', AppLocale.en: 'My Wardrobe'},
    'addItem': {AppLocale.zhHans: '添加单品', AppLocale.zhHant: '新增單品', AppLocale.en: 'Add item'},
    'uploadPhoto': {AppLocale.zhHans: '相册上传', AppLocale.zhHant: '相簿上傳', AppLocale.en: 'Upload photos'},
    'bulkUpload': {AppLocale.zhHans: '多图批量入库', AppLocale.zhHant: '多圖批次入庫', AppLocale.en: 'Bulk upload'},
    'importLink': {AppLocale.zhHans: '购物链接导入', AppLocale.zhHant: '購物連結匯入', AppLocale.en: 'Import from link'},
    'importTitle': {AppLocale.zhHans: '链接一键抓图入库', AppLocale.zhHant: '連結一鍵抓圖入庫', AppLocale.en: 'Import from product link'},
    'importHint': {
      AppLocale.zhHans: '粘贴淘宝 / 天猫 / 小红书 / Shopee / Amazon 等商品链接，自动抓取主图并抠图入库',
      AppLocale.zhHant: '貼上淘寶 / 天貓 / 小紅書 / Shopee / Amazon 等商品連結，自動擷取主圖並摳圖入庫',
      AppLocale.en: 'Paste a product link from any shop. We fetch the hero image and cut it out for you.',
    },
    'clipboardFound': {AppLocale.zhHans: '检测到剪贴板中的商品链接', AppLocale.zhHant: '偵測到剪貼簿中的商品連結', AppLocale.en: 'Product link found in clipboard'},
    'importNow': {AppLocale.zhHans: '一键导入', AppLocale.zhHant: '一鍵匯入', AppLocale.en: 'Import now'},
    'category': {AppLocale.zhHans: '品类', AppLocale.zhHant: '品類', AppLocale.en: 'Category'},
    'categoryAuto': {AppLocale.zhHans: '自动识别', AppLocale.zhHant: '自動辨識', AppLocale.en: 'Auto detect'},
    'processing': {AppLocale.zhHans: '抠图中…', AppLocale.zhHant: '摳圖中…', AppLocale.en: 'Cutting out…'},
    'ready': {AppLocale.zhHans: '已入库', AppLocale.zhHant: '已入庫', AppLocale.en: 'Ready'},
    'failed': {AppLocale.zhHans: '处理失败', AppLocale.zhHant: '處理失敗', AppLocale.en: 'Failed'},
    'emptyWardrobe': {
      AppLocale.zhHans: '衣橱还是空的\n上传第一件单品，基础入库 0 积分不限件数',
      AppLocale.zhHant: '衣櫥還是空的\n上傳第一件單品，基礎入庫 0 積分不限件數',
      AppLocale.en: 'Your wardrobe is empty.\nAdd your first piece — free, unlimited.',
    },
    'deleteItemConfirm': {AppLocale.zhHans: '确定删除这件单品吗？', AppLocale.zhHant: '確定刪除這件單品嗎？', AppLocale.en: 'Delete this item?'},
    'useInFitting': {AppLocale.zhHans: '带去试衣间', AppLocale.zhHant: '帶去試衣間', AppLocale.en: 'Try in Atelier'},
    'layer': {AppLocale.zhHans: '层级', AppLocale.zhHant: '層級', AppLocale.en: 'Layer'},

    'fittingTitle': {AppLocale.zhHans: '试衣间', AppLocale.zhHant: '試衣間', AppLocale.en: 'Atelier'},
    'modeAI': {AppLocale.zhHans: 'AI 试穿', AppLocale.zhHant: 'AI 試穿', AppLocale.en: 'AI Try-on'},
    'modeCanvas': {AppLocale.zhHans: '穿搭画布', AppLocale.zhHant: '穿搭畫布', AppLocale.en: 'Canvas'},
    'quickPoses': {AppLocale.zhHans: '精选姿势', AppLocale.zhHant: '精選姿勢', AppLocale.en: 'Featured poses'},
    'allPoses': {AppLocale.zhHans: '全部姿势', AppLocale.zhHant: '全部姿勢', AppLocale.en: 'All poses'},
    'mood': {AppLocale.zhHans: '神态', AppLocale.zhHant: '神態', AppLocale.en: 'Expression'},
    'layers': {AppLocale.zhHans: '叠穿分层', AppLocale.zhHant: '疊穿分層', AppLocale.en: 'Layering'},
    'selectGarments': {AppLocale.zhHans: '选衣 / 换搭', AppLocale.zhHant: '選衣 / 換搭', AppLocale.en: 'Select pieces'},
    'noGarmentSelected': {AppLocale.zhHans: '请选择至少一件单品', AppLocale.zhHant: '請選擇至少一件單品', AppLocale.en: 'Select at least one piece'},
    'submitTryon': {AppLocale.zhHans: '生成 AI 上身照', AppLocale.zhHant: '生成 AI 上身照', AppLocale.en: 'Generate AI still'},
    'submitVideo': {AppLocale.zhHans: '生成 5 秒视频', AppLocale.zhHant: '生成 5 秒影片', AppLocale.en: 'Generate 5s video'},
    'generating': {AppLocale.zhHans: '正在生成…', AppLocale.zhHant: '正在生成…', AppLocale.en: 'Rendering…'},
    'saveLook': {AppLocale.zhHans: '保存穿搭', AppLocale.zhHant: '儲存穿搭', AppLocale.en: 'Save look'},
    'shareCommunity': {AppLocale.zhHans: '分享到社区', AppLocale.zhHant: '分享到社群', AppLocale.en: 'Share to community'},
    'shakeHint': {AppLocale.zhHans: '摇一摇随机盲盒', AppLocale.zhHant: '搖一搖隨機盲盒', AppLocale.en: 'Shake for a random look'},
    'canvasHint': {
      AppLocale.zhHans: '拖拽移动 · 双指缩放旋转 · 双击调整层级',
      AppLocale.zhHant: '拖曳移動 · 雙指縮放旋轉 · 雙擊調整層級',
      AppLocale.en: 'Drag to move · pinch to scale & rotate · double-tap for layering',
    },
    'resetCanvas': {AppLocale.zhHans: '重置画布', AppLocale.zhHant: '重置畫布', AppLocale.en: 'Reset canvas'},
    'addToCanvas': {AppLocale.zhHans: '添加单品到画布', AppLocale.zhHant: '新增單品到畫布', AppLocale.en: 'Add pieces to canvas'},
    'opacity': {AppLocale.zhHans: '透明度', AppLocale.zhHant: '透明度', AppLocale.en: 'Opacity'},
    'bringFront': {AppLocale.zhHans: '置顶', AppLocale.zhHant: '置頂', AppLocale.en: 'Bring front'},
    'sendBack': {AppLocale.zhHans: '置底', AppLocale.zhHant: '置底', AppLocale.en: 'Send back'},
    'remove': {AppLocale.zhHans: '移除', AppLocale.zhHant: '移除', AppLocale.en: 'Remove'},
    'canvasEmpty': {
      AppLocale.zhHans: '点击「添加单品」把衣服拖进画布',
      AppLocale.zhHant: '點擊「新增單品」把衣服拖進畫布',
      AppLocale.en: 'Tap “Add pieces” to drop clothes onto the canvas.',
    },
    'videoReady': {AppLocale.zhHans: '5 秒视频已生成', AppLocale.zhHant: '5 秒影片已生成', AppLocale.en: 'Your 5s video is ready'},
    'exportVideo': {AppLocale.zhHans: '保存 / 分享成片', AppLocale.zhHant: '儲存 / 分享成片', AppLocale.en: 'Save / share video'},
    'exportOpened': {AppLocale.zhHans: '已打开成片，可保存到相册或分享到 IG / TikTok', AppLocale.zhHant: '已開啟成片，可儲存到相簿或分享到 IG / TikTok', AppLocale.en: 'Opened. Save to Photos or share to IG / TikTok.'},
    'selectAvatarFirst': {AppLocale.zhHans: '请先创建数字分身', AppLocale.zhHant: '請先建立數位分身', AppLocale.en: 'Create your digital twin first'},

    'communityTitle': {AppLocale.zhHans: '社区', AppLocale.zhHant: '社群', AppLocale.en: 'Community'},
    'tabRecommend': {AppLocale.zhHans: '推荐', AppLocale.zhHant: '推薦', AppLocale.en: 'For you'},
    'tabLatest': {AppLocale.zhHans: '最新', AppLocale.zhHant: '最新', AppLocale.en: 'Latest'},
    'tabStyle': {AppLocale.zhHans: '求搭配', AppLocale.zhHant: '求搭配', AppLocale.en: 'Style Me'},
    'tabCanvas': {AppLocale.zhHans: '画布', AppLocale.zhHant: '畫布', AppLocale.en: 'Canvas'},
    'searchPosts': {AppLocale.zhHans: '搜索配文或话题', AppLocale.zhHant: '搜尋配文或話題', AppLocale.en: 'Search captions or tags'},
    'publish': {AppLocale.zhHans: '发布', AppLocale.zhHant: '發佈', AppLocale.en: 'Post'},
    'report': {AppLocale.zhHans: '举报', AppLocale.zhHant: '檢舉', AppLocale.en: 'Report'},
    'block': {AppLocale.zhHans: '拉黑作者', AppLocale.zhHant: '封鎖作者', AppLocale.en: 'Block author'},
    'unblock': {AppLocale.zhHans: '取消拉黑', AppLocale.zhHant: '取消封鎖', AppLocale.en: 'Unblock'},
    'reportTitle': {AppLocale.zhHans: '举报该内容', AppLocale.zhHant: '檢舉該內容', AppLocale.en: 'Report this post'},
    'reportReasonSpam': {AppLocale.zhHans: '垃圾广告', AppLocale.zhHant: '垃圾廣告', AppLocale.en: 'Spam'},
    'reportReasonInappropriate': {AppLocale.zhHans: '不当内容', AppLocale.zhHant: '不當內容', AppLocale.en: 'Inappropriate'},
    'reportReasonPrivacy': {AppLocale.zhHans: '泄露隐私', AppLocale.zhHant: '洩露隱私', AppLocale.en: 'Privacy violation'},
    'reportReasonHarassment': {AppLocale.zhHans: '骚扰攻击', AppLocale.zhHant: '騷擾攻擊', AppLocale.en: 'Harassment'},
    'reportReasonOther': {AppLocale.zhHans: '其他', AppLocale.zhHant: '其他', AppLocale.en: 'Other'},
    'reportDetailHint': {AppLocale.zhHans: '补充说明（选填）', AppLocale.zhHant: '補充說明（選填）', AppLocale.en: 'Details (optional)'},
    'blockConfirm': {AppLocale.zhHans: '拉黑后该作者的全部帖子将立即从你的瀑布流隐藏，确定继续？', AppLocale.zhHant: '封鎖後該作者的全部貼文將立即從你的瀑布流隱藏，確定繼續？', AppLocale.en: 'All posts from this author will be hidden from your feed. Continue?'},
    'allowReuse': {AppLocale.zhHans: '允许他人复用这套穿搭', AppLocale.zhHant: '允許他人複用這套穿搭', AppLocale.en: 'Allow others to reuse this look'},
    'postTypeLook': {AppLocale.zhHans: '穿搭', AppLocale.zhHant: '穿搭', AppLocale.en: 'Look'},
    'postTypeVideo': {AppLocale.zhHans: '视频', AppLocale.zhHant: '影片', AppLocale.en: 'Video'},
    'postTypeCanvas': {AppLocale.zhHans: '不露脸画布', AppLocale.zhHant: '不露臉畫布', AppLocale.en: 'Faceless canvas'},
    'postTypeStyle': {AppLocale.zhHans: 'Style Me 求搭配', AppLocale.zhHant: 'Style Me 求搭配', AppLocale.en: 'Style Me request'},
    'captionHint': {AppLocale.zhHans: '写点什么…', AppLocale.zhHant: '寫點什麼…', AppLocale.en: 'Say something…'},
    'selectLook': {AppLocale.zhHans: '选择历史穿搭', AppLocale.zhHant: '選擇歷史穿搭', AppLocale.en: 'Select a look'},
    'postOk': {AppLocale.zhHans: '分享已提交审核', AppLocale.zhHant: '分享已提交審核', AppLocale.en: 'Your post was submitted for review.'},
    'noPosts': {AppLocale.zhHans: '还没有帖子，去分享第一套穿搭', AppLocale.zhHant: '還沒有貼文，去分享第一套穿搭', AppLocale.en: 'No posts yet. Share your first look.'},
    'likes': {AppLocale.zhHans: '赞', AppLocale.zhHant: '讚', AppLocale.en: 'likes'},
    'comments': {AppLocale.zhHans: '评论', AppLocale.zhHant: '留言', AppLocale.en: 'comments'},
    'reuseLook': {AppLocale.zhHans: '复用这套穿搭', AppLocale.zhHant: '複用這套穿搭', AppLocale.en: 'Reuse this look'},

    'profileTitle': {AppLocale.zhHans: '我的', AppLocale.zhHant: '我的', AppLocale.en: 'Me'},
    'editProfile': {AppLocale.zhHans: '编辑资料', AppLocale.zhHant: '編輯資料', AppLocale.en: 'Edit profile'},
    'myLooks': {AppLocale.zhHans: '历史穿搭', AppLocale.zhHant: '歷史穿搭', AppLocale.en: 'My looks'},
    'growthCenter': {AppLocale.zhHans: '成长中心', AppLocale.zhHant: '成長中心', AppLocale.en: 'Growth'},
    'membership': {AppLocale.zhHans: '会员套餐', AppLocale.zhHant: '會員方案', AppLocale.en: 'Membership'},
    'pointsLedger': {AppLocale.zhHans: '积分明细', AppLocale.zhHant: '積分明細', AppLocale.en: 'Credits history'},
    'earnings': {AppLocale.zhHans: '我的收益', AppLocale.zhHant: '我的收益', AppLocale.en: 'Earnings'},
    'privacyCenter': {AppLocale.zhHans: '隐私与授权', AppLocale.zhHant: '隱私與授權', AppLocale.en: 'Privacy & consent'},
    'themeSetting': {AppLocale.zhHans: '主题与语言', AppLocale.zhHant: '主題與語言', AppLocale.en: 'Theme & language'},
    'deleteAccount': {AppLocale.zhHans: '永久注销账号', AppLocale.zhHant: '永久註銷帳號', AppLocale.en: 'Delete account'},
    'deleteAccountDesc': {
      AppLocale.zhHans: '注销后将永久删除你的数字分身、衣橱、穿搭、社区内容与积分，且无法恢复。',
      AppLocale.zhHant: '註銷後將永久刪除你的數位分身、衣櫥、穿搭、社群內容與積分，且無法復原。',
      AppLocale.en: 'This permanently deletes your digital twin, wardrobe, looks, posts and credits. It cannot be undone.',
    },
    'deleteAccountConfirm': {AppLocale.zhHans: '确认永久注销？此操作不可恢复', AppLocale.zhHant: '確認永久註銷？此操作不可復原', AppLocale.en: 'Delete your account permanently?'},
    'accountDeleted': {AppLocale.zhHans: '账号已注销', AppLocale.zhHant: '帳號已註銷', AppLocale.en: 'Account deleted'},

    'themeTitle': {AppLocale.zhHans: '主题与语言', AppLocale.zhHant: '主題與語言', AppLocale.en: 'Theme & language'},
    'darkMode': {AppLocale.zhHans: '曜石黑（默认）', AppLocale.zhHant: '曜石黑（預設）', AppLocale.en: 'Obsidian (default)'},
    'lightMode': {AppLocale.zhHans: '暖白', AppLocale.zhHant: '暖白', AppLocale.en: 'Warm ivory'},
    'accentColor': {AppLocale.zhHans: '强调色', AppLocale.zhHant: '強調色', AppLocale.en: 'Accent'},
    'language': {AppLocale.zhHans: '语言', AppLocale.zhHant: '語言', AppLocale.en: 'Language'},
    'followSystem': {AppLocale.zhHans: '跟随系统', AppLocale.zhHant: '跟隨系統', AppLocale.en: 'Follow system'},

    'growthTitle': {AppLocale.zhHans: '成长中心', AppLocale.zhHant: '成長中心', AppLocale.en: 'Growth'},
    'level': {AppLocale.zhHans: '等级', AppLocale.zhHant: '等級', AppLocale.en: 'Level'},
    'nextLevel': {AppLocale.zhHans: '距离下一等级', AppLocale.zhHant: '距離下一等級', AppLocale.en: 'To next level'},
    'myBadges': {AppLocale.zhHans: '我的徽章', AppLocale.zhHant: '我的徽章', AppLocale.en: 'My badges'},
    'titles': {AppLocale.zhHans: '称号', AppLocale.zhHant: '稱號', AppLocale.en: 'Titles'},
    'equip': {AppLocale.zhHans: '佩戴', AppLocale.zhHant: '佩戴', AppLocale.en: 'Wear'},
    'unequip': {AppLocale.zhHans: '取消展示', AppLocale.zhHant: '取消展示', AppLocale.en: 'Remove'},
    'tasks': {AppLocale.zhHans: '成长任务', AppLocale.zhHant: '成長任務', AppLocale.en: 'Milestones'},
    'pointsBalance': {AppLocale.zhHans: '积分余额', AppLocale.zhHant: '積分餘額', AppLocale.en: 'Credit balance'},

    'plansTitle': {AppLocale.zhHans: '会员套餐', AppLocale.zhHant: '會員方案', AppLocale.en: 'Membership'},
    'currentPlan': {AppLocale.zhHans: '当前套餐', AppLocale.zhHant: '目前方案', AppLocale.en: 'Current plan'},
    'subscribe': {AppLocale.zhHans: '立即开通', AppLocale.zhHant: '立即開通', AppLocale.en: 'Subscribe'},
    'restorePurchase': {AppLocale.zhHans: '恢复购买', AppLocale.zhHant: '恢復購買', AppLocale.en: 'Restore purchases'},
    'mockPayNote': {AppLocale.zhHans: '当前为模拟支付模式，点击后直接开通', AppLocale.zhHant: '目前為模擬支付模式，點擊後直接開通', AppLocale.en: 'Mock payment mode: tap to activate instantly.'},
    'iapNote': {AppLocale.zhHans: '将通过 App Store 安全支付', AppLocale.zhHant: '將透過 App Store 安全支付', AppLocale.en: 'Secure purchase via the App Store.'},

    'pointsTitle': {AppLocale.zhHans: '积分明细', AppLocale.zhHant: '積分明細', AppLocale.en: 'Credits'},
    'spend': {AppLocale.zhHans: '消耗', AppLocale.zhHant: '消耗', AppLocale.en: 'Spent'},
    'income': {AppLocale.zhHans: '收入', AppLocale.zhHant: '收入', AppLocale.en: 'Earned'},
    'noRecords': {AppLocale.zhHans: '暂无记录', AppLocale.zhHant: '暫無紀錄', AppLocale.en: 'No records yet'},

    'earningsTitle': {AppLocale.zhHans: '我的收益', AppLocale.zhHant: '我的收益', AppLocale.en: 'Earnings'},
    'shareEarnings': {AppLocale.zhHans: '分享穿搭收益', AppLocale.zhHant: '分享穿搭收益', AppLocale.en: 'Look earnings'},
    'inviteEarnings': {AppLocale.zhHans: '邀请好友收益', AppLocale.zhHant: '邀請好友收益', AppLocale.en: 'Referral earnings'},
    'inviteCode': {AppLocale.zhHans: '我的邀请码', AppLocale.zhHant: '我的邀請碼', AppLocale.en: 'My invite code'},
    'copy': {AppLocale.zhHans: '复制', AppLocale.zhHant: '複製', AppLocale.en: 'Copy'},
    'inviteRecords': {AppLocale.zhHans: '邀请记录', AppLocale.zhHant: '邀請紀錄', AppLocale.en: 'Invited friends'},
    'earningsDetail': {AppLocale.zhHans: '收益明细', AppLocale.zhHant: '收益明細', AppLocale.en: 'Earnings history'},
    'totalEarned': {AppLocale.zhHans: '累计收益', AppLocale.zhHant: '累計收益', AppLocale.en: 'Total earned'},
    'likesLadder': {AppLocale.zhHans: '获赞阶梯', AppLocale.zhHant: '獲讚階梯', AppLocale.en: 'Like milestones'},
    'reuseLadder': {AppLocale.zhHans: '同款被使用阶梯', AppLocale.zhHant: '同款被使用階梯', AppLocale.en: 'Reuse milestones'},

    'privacyTitle': {AppLocale.zhHans: '隐私与授权', AppLocale.zhHant: '隱私與授權', AppLocale.en: 'Privacy & consent'},
    'portraitConsent': {AppLocale.zhHans: '人像授权', AppLocale.zhHant: '人像授權', AppLocale.en: 'Portrait consent'},
    'portraitGranted': {AppLocale.zhHans: '已授权', AppLocale.zhHant: '已授權', AppLocale.en: 'Granted'},
    'revoke': {AppLocale.zhHans: '撤回授权', AppLocale.zhHant: '撤回授權', AppLocale.en: 'Revoke'},
    'revokeConfirm': {AppLocale.zhHans: '撤回后将清空你的数字分身与穿搭数据并退出登录', AppLocale.zhHant: '撤回後將清空你的數位分身與穿搭資料並登出', AppLocale.en: 'Revoking clears your digital twin and looks, then signs you out.'},
    'blockedUsers': {AppLocale.zhHans: '已拉黑用户', AppLocale.zhHant: '已封鎖使用者', AppLocale.en: 'Blocked users'},
    'noBlocked': {AppLocale.zhHans: '暂无拉黑用户', AppLocale.zhHant: '暫無封鎖使用者', AppLocale.en: 'No blocked users'},

    'avatarTitle': {AppLocale.zhHans: '创建数字分身', AppLocale.zhHant: '建立數位分身', AppLocale.en: 'Create your digital twin'},
    'avatarTips': {
      AppLocale.zhHans: '请上传正面、侧面、背面三张全身照，纯色背景效果最佳。我们只保留你的体型与纹理，原衣物会被丢弃。',
      AppLocale.zhHant: '請上傳正面、側面、背面三張全身照，純色背景效果最佳。我們只保留你的體型與紋理，原衣物會被丟棄。',
      AppLocale.en: 'Upload front, side and back full-body photos on a plain background. We keep only your body shape and texture; original clothing is discarded.',
    },
    'front': {AppLocale.zhHans: '正面', AppLocale.zhHant: '正面', AppLocale.en: 'Front'},
    'side': {AppLocale.zhHans: '侧面', AppLocale.zhHant: '側面', AppLocale.en: 'Side'},
    'back': {AppLocale.zhHans: '背面', AppLocale.zhHant: '背面', AppLocale.en: 'Back'},
    'upload': {AppLocale.zhHans: '上传照片', AppLocale.zhHant: '上傳照片', AppLocale.en: 'Upload photo'},
    'createTwin': {AppLocale.zhHans: '生成我的数字分身', AppLocale.zhHant: '生成我的數位分身', AppLocale.en: 'Generate my digital twin'},
    'twinReady': {AppLocale.zhHans: '数字分身已生成', AppLocale.zhHant: '數位分身已生成', AppLocale.en: 'Your digital twin is ready'},

    'historyTitle': {AppLocale.zhHans: '历史穿搭', AppLocale.zhHant: '歷史穿搭', AppLocale.en: 'My looks'},
    'noHistory': {AppLocale.zhHans: '暂无历史穿搭', AppLocale.zhHant: '暫無歷史穿搭', AppLocale.en: 'No looks yet'},
    'outfitDetail': {AppLocale.zhHans: '穿搭详情', AppLocale.zhHant: '穿搭詳情', AppLocale.en: 'Look detail'},
    'items': {AppLocale.zhHans: '单品', AppLocale.zhHant: '單品', AppLocale.en: 'Pieces'},

    'logoutConfirm': {AppLocale.zhHans: '确定退出登录吗？', AppLocale.zhHant: '確定登出嗎？', AppLocale.en: 'Sign out?'},
    'networkError': {AppLocale.zhHans: '网络连接失败，请稍后重试', AppLocale.zhHant: '網路連線失敗，請稍後重試', AppLocale.en: 'Network error. Please try again.'},
    'loginExpired': {AppLocale.zhHans: '登录已过期，请重新登录', AppLocale.zhHant: '登入已過期，請重新登入', AppLocale.en: 'Session expired. Please sign in again.'},
    'operationFailed': {AppLocale.zhHans: '操作失败，请重试', AppLocale.zhHant: '操作失敗，請重試', AppLocale.en: 'Something went wrong.'},
    'notAllowed': {AppLocale.zhHans: '当前套餐不支持该功能', AppLocale.zhHant: '目前方案不支援該功能', AppLocale.en: 'Your plan does not include this feature.'},

    // ---------- v1.1 首页 / 天气 / 快捷入口 ----------
    'weatherTitle': {AppLocale.zhHans: '今日天气 & 穿搭推荐', AppLocale.zhHant: '今日天氣 & 穿搭推薦', AppLocale.en: "Today's weather & outfit"},
    'weatherPlaceholder': {AppLocale.zhHans: '推荐为占位数据，接入定位天气与风格档案后自动更新', AppLocale.zhHant: '推薦為佔位資料，接入定位天氣與風格檔案後自動更新', AppLocale.en: 'Placeholder for now — updates once weather and your style profile are connected.'},
    'tryRecommendation': {AppLocale.zhHans: '去试穿推荐', AppLocale.zhHant: '去試穿推薦', AppLocale.en: 'Try this look'},
    'quickStartFitting': {AppLocale.zhHans: '开始试衣', AppLocale.zhHant: '開始試衣', AppLocale.en: 'Start fitting'},
    'quickCanvas': {AppLocale.zhHans: '自由画布', AppLocale.zhHant: '自由畫布', AppLocale.en: 'Free canvas'},
    'quickWardrobe': {AppLocale.zhHans: '我的衣柜', AppLocale.zhHant: '我的衣櫥', AppLocale.en: 'My wardrobe'},
    'quickMarket': {AppLocale.zhHans: '衣柜市场', AppLocale.zhHant: '衣櫥市場', AppLocale.en: 'Market'},
    'quickStyleMe': {AppLocale.zhHans: 'Style Me', AppLocale.zhHant: 'Style Me', AppLocale.en: 'Style Me'},
    'quickAvatar': {AppLocale.zhHans: '数字分身', AppLocale.zhHant: '數位分身', AppLocale.en: 'Digital twin'},
    'quickStartFittingSub': {AppLocale.zhHans: '5s 视频直出', AppLocale.zhHant: '5s 影片直出', AppLocale.en: '5s video'},
    'quickCanvasSub': {AppLocale.zhHans: '拖拽搭配出片', AppLocale.zhHant: '拖曳搭配出片', AppLocale.en: 'Drag & style'},
    'quickWardrobeSub': {AppLocale.zhHans: '管理你的单品', AppLocale.zhHant: '管理你的單品', AppLocale.en: 'Your pieces'},
    'quickMarketSub': {AppLocale.zhHans: '官方精选单品', AppLocale.zhHant: '官方精選單品', AppLocale.en: 'Curated pieces'},
    'quickStyleMeSub': {AppLocale.zhHans: 'AI 帮你搭', AppLocale.zhHant: 'AI 幫你搭', AppLocale.en: 'AI styling'},
    'quickAvatarSub': {AppLocale.zhHans: '2 张照片建模', AppLocale.zhHant: '2 張照片建模', AppLocale.en: '2 photos'},

    // ---------- v1.1 完善时尚档案 ----------
    'profileOnboardingTitle': {AppLocale.zhHans: '完善您的时尚档案', AppLocale.zhHant: '完善您的時尚檔案', AppLocale.en: 'Complete your style profile'},
    'profileOnboardingSub': {AppLocale.zhHans: '设置唯一用户名，方便好友找到你，也用于社区展示。', AppLocale.zhHant: '設定唯一使用者名稱，方便好友找到你，也用於社群展示。', AppLocale.en: 'Pick a unique username so friends can find you and it shows in the community.'},
    'usernameLabel': {AppLocale.zhHans: '用户名', AppLocale.zhHant: '使用者名稱', AppLocale.en: 'Username'},
    'usernameHint': {AppLocale.zhHans: '2~24 位字母、数字、下划线或中文', AppLocale.zhHant: '2~24 位字母、數字、底線或中文', AppLocale.en: '2-24 letters, numbers, underscores or Chinese'},
    'emailLabel': {AppLocale.zhHans: '联系邮箱', AppLocale.zhHant: '聯絡電子郵件', AppLocale.en: 'Contact email'},
    'emailContactHint': {AppLocale.zhHans: '用于接收订单与账号通知', AppLocale.zhHant: '用於接收訂單與帳號通知', AppLocale.en: 'For order and account notifications'},
    'profileSave': {AppLocale.zhHans: '保存并进入 VESTIA', AppLocale.zhHant: '儲存並進入 VESTIA', AppLocale.en: 'Save and enter VESTIA'},
    'profileRequired': {AppLocale.zhHans: '请先完善用户名与邮箱', AppLocale.zhHant: '請先完善使用者名稱與電子郵件', AppLocale.en: 'Please complete your username and email first.'},
    'welcomeBack': {AppLocale.zhHans: '欢迎回来', AppLocale.zhHant: '歡迎回來', AppLocale.en: 'Welcome back'},

    // ---------- v1.1 单品清单 / 衣柜市场 ----------
    'outfitGarments': {AppLocale.zhHans: '本套穿搭单品', AppLocale.zhHant: '本套穿搭單品', AppLocale.en: 'Pieces in this look'},
    'collectToWardrobe': {AppLocale.zhHans: '收进衣柜', AppLocale.zhHant: '收進衣櫥', AppLocale.en: 'Save to wardrobe'},
    'trySameItem': {AppLocale.zhHans: '试穿同款', AppLocale.zhHant: '試穿同款', AppLocale.en: 'Try this piece'},
    'collected': {AppLocale.zhHans: '已收进衣柜', AppLocale.zhHant: '已收進衣櫥', AppLocale.en: 'Saved'},
    'marketTabMine': {AppLocale.zhHans: '我的衣柜', AppLocale.zhHant: '我的衣櫥', AppLocale.en: 'My wardrobe'},
    'marketTabMarket': {AppLocale.zhHans: '衣柜市场', AppLocale.zhHant: '衣櫥市場', AppLocale.en: 'Market'},
    'shareToMarket': {AppLocale.zhHans: '分享到衣柜市场', AppLocale.zhHant: '分享到衣櫥市場', AppLocale.en: 'Share to market'},
    'shareSubmitted': {AppLocale.zhHans: '已提交分享，审核通过后全员可见', AppLocale.zhHant: '已提交分享，審核通過後全員可見', AppLocale.en: 'Shared. Visible once approved.'},
    'marketEmpty': {AppLocale.zhHans: '市场暂时没有单品，稍后再来看看', AppLocale.zhHant: '市場暫時沒有單品，稍後再來看看', AppLocale.en: 'No pieces in the market yet.'},
    'marketSearch': {AppLocale.zhHans: '搜索单品 / 品类', AppLocale.zhHant: '搜尋單品 / 品類', AppLocale.en: 'Search pieces'},
    'marketOfficial': {AppLocale.zhHans: '官方', AppLocale.zhHant: '官方', AppLocale.en: 'Official'},
    'marketUserShared': {AppLocale.zhHans: '用户分享', AppLocale.zhHant: '使用者分享', AppLocale.en: 'Shared'},
    'marketInWardrobe': {AppLocale.zhHans: '已在衣柜', AppLocale.zhHant: '已在衣櫥', AppLocale.en: 'In wardrobe'},

    // ---------- v1.1 试衣间双模式 ----------
    'modeImmersive': {AppLocale.zhHans: '沉浸展示', AppLocale.zhHant: '沉浸展示', AppLocale.en: 'Immersive'},
    'generateStill': {AppLocale.zhHans: '生成定妆照', AppLocale.zhHant: '生成定妝照', AppLocale.en: 'Generate still'},
    'generateVideo': {AppLocale.zhHans: '生成 5s 视频', AppLocale.zhHant: '生成 5s 影片', AppLocale.en: 'Generate 5s video'},
    'choosePose': {AppLocale.zhHans: '选择生成姿势', AppLocale.zhHant: '選擇生成姿勢', AppLocale.en: 'Choose a pose'},
    'canvasEmptyHint': {AppLocale.zhHans: '从下方衣柜或衣柜市场选衣，拖入画布自由搭配', AppLocale.zhHant: '從下方衣櫥或衣櫥市場選衣，拖入畫布自由搭配', AppLocale.en: 'Pick pieces below and drag them onto the canvas.'},
    'canvasShuffle': {AppLocale.zhHans: '摇一摇盲盒', AppLocale.zhHant: '搖一搖盲盒', AppLocale.en: 'Shuffle'},
    'canvasClear': {AppLocale.zhHans: '清空画布', AppLocale.zhHant: '清空畫布', AppLocale.en: 'Clear'},
    'canvasGenerate': {AppLocale.zhHans: 'AI 真人上身 & 生成 5s 视频', AppLocale.zhHant: 'AI 真人上身 & 生成 5s 影片', AppLocale.en: 'AI try-on & 5s video'},

    // ---------- 试衣间画布 Dock ----------
    'dockPick': {AppLocale.zhHans: '选衣服', AppLocale.zhHant: '選衣服', AppLocale.en: 'Add pieces'},
    'dockGenerate': {AppLocale.zhHans: '试穿生成', AppLocale.zhHant: '試穿生成', AppLocale.en: 'Generate'},
    'pose': {AppLocale.zhHans: '姿势', AppLocale.zhHant: '姿勢', AppLocale.en: 'Pose'},
    'layerAll': {AppLocale.zhHans: '全部', AppLocale.zhHant: '全部', AppLocale.en: 'All'},
    'canvasPicked': {AppLocale.zhHans: '已选', AppLocale.zhHant: '已選', AppLocale.en: 'Selected'},
    'itemsUnit': {AppLocale.zhHans: '件', AppLocale.zhHant: '件', AppLocale.en: 'items'},
    'genStillOption': {AppLocale.zhHans: '生成静态定妆照', AppLocale.zhHant: '生成靜態定妝照', AppLocale.en: 'Static still photo'},
    'genVideoOption': {AppLocale.zhHans: 'AI 真人上身 & 生成 5s 视频', AppLocale.zhHant: 'AI 真人上身 & 生成 5s 影片', AppLocale.en: 'AI try-on & 5s video'},

    // ---------- v1.1 数字分身双槽位 ----------
    'avatarFullbodySlot': {AppLocale.zhHans: '全身照', AppLocale.zhHant: '全身照', AppLocale.en: 'Full-body photo'},
    'avatarPortraitSlot': {AppLocale.zhHans: '正面大头照', AppLocale.zhHant: '正面大頭照', AppLocale.en: 'Front headshot'},
    'avatarFullbodyHint': {AppLocale.zhHans: '正面自然站立全身照', AppLocale.zhHant: '正面自然站立全身照', AppLocale.en: 'Stand naturally, front facing'},
    'avatarPortraitHint': {AppLocale.zhHans: '光线均匀、无遮挡的清晰正脸', AppLocale.zhHant: '光線均勻、無遮擋的清晰正臉', AppLocale.en: 'Even light, unobstructed face'},
    'avatarWearTip': {
      AppLocale.zhHans: '拍摄建议：全身照请尽量穿着贴身/修身衣物（避免宽松厚重外套或长裙），否则会影响 AI 对身材比例的还原及后续换装贴合效果。',
      AppLocale.zhHant: '拍攝建議：全身照請盡量穿著貼身/修身衣物（避免寬鬆厚重外套或長裙），否則會影響 AI 對身材比例的還原及後續換裝貼合效果。',
      AppLocale.en: 'Tip: wear fitted clothing for the full-body shot (avoid loose coats or long skirts), otherwise AI body proportion and try-on fit will be affected.',
    },
    'poseVideoHint': {
      AppLocale.zhHans: '该姿势暂无视频，可一键生成该姿势，或先预览默认动态',
      AppLocale.zhHant: '該姿勢暫無影片，可一鍵生成該姿勢，或先預覽預設動態',
      AppLocale.en: 'No video for this pose yet — generate it, or preview the default motion.',
    },
    'layerL0': {AppLocale.zhHans: '丝袜打底', AppLocale.zhHant: '絲襪打底', AppLocale.en: 'Base'},
    'layerL1': {AppLocale.zhHans: '主装', AppLocale.zhHant: '主裝', AppLocale.en: 'Main'},
    'layerL2': {AppLocale.zhHans: '外套', AppLocale.zhHant: '外套', AppLocale.en: 'Outer'},
    'layerL3': {AppLocale.zhHans: '鞋包配饰', AppLocale.zhHant: '鞋包配飾', AppLocale.en: 'Shoes & bags'},
  };
}

class AppLocalizationsDelegate extends LocalizationsDelegate<AppStrings> {
  const AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['zh', 'en'].contains(locale.languageCode);

  @override
  Future<AppStrings> load(Locale locale) async => AppStrings(AppLocaleX.fromCode(locale.toLanguageTag()));

  @override
  bool shouldReload(covariant LocalizationsDelegate<AppStrings> old) => false;
}

extension AppStringsX on BuildContext {
  AppStrings get s => Localizations.of<AppStrings>(this, AppStrings)!;
}
