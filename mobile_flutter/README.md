# VESTIA · 海外 iOS 客户端（Flutter）

1:1 复刻 `wechart/miniprogram/` 的 19 个页面、5 Tab 导航、双主题与 5 款强调色，并在试衣间无缝融合 Canvas 自由拖拽画布、免费衣橱 + 链接导入、社区举报/拉黑、账号永久注销与三语 i18n。

## 本地运行（侧签测试模式）

```bash
flutter pub get
flutter run -d windows \
  --dart-define=API_BASE_URL=http://127.0.0.1:8000 \
  --dart-define=AUTH_MODE=dev_email \
  --dart-define=PAY_MODE=mock
```

- `AUTH_MODE=dev_email`：任意邮箱 + 验证码 `000000` 即可登录，不需要 $99 开发者账号。
- `AUTH_MODE=apple_google` + `PAY_MODE=apple_iap`：临上架秒切正式登录与 StoreKit 2 支付。
- 未传 `API_BASE_URL` 时默认 `http://127.0.0.1:8000`。

> Windows 桌面构建需要开启系统「开发者模式」（插件符号链接）。Android/iOS 构建不需要。
> Android APK 验证：`flutter build apk --debug`。

## 推送到临时 Public 仓自动出 IPA

1. 将 `mobile_flutter/` 目录作为独立仓库推送到临时 Public GitHub 仓库（目录内已含 `.github/workflows/ios_sideload_ipa.yml`）。
2. 在 Actions 页等待 `Build Unsigned iOS IPA (Sideload)` 完成，下载 artifact `VESTIA_unsigned_ipa`。
3. 解压得到 `VESTIA_unsigned.ipa`，用 Windows 上的 **Sideloadly** + 普通 Apple ID 侧签安装到真机。
4. 首次启动如提示「不受信任的开发者」，到 iOS 设置 → 通用 → VPN 与设备管理 → 信任对应 Apple ID。

## Public 仓安全红线

- 目录内不包含任何 API Key、真实域名、测试密码或隐私图片。
- `.gitignore` 已排除 `ios/Pods`、`Generated.xcconfig`、`*.p12`、`*.mobileprovision`、`.env*`、`*.jks` 等。
- 唯一默认地址是 `http://127.0.0.1:8000`（本地联调占位，可用 `--dart-define` 覆盖）。
- 正式上架前请移除 `Info.plist` 中的 `NSAllowsArbitraryLoads`，改为 HTTPS 域名。

## 目录

- `lib/core/`：dart-define 开关、双主题 Token、i18n、Dio、本地存储
- `lib/state/`：Riverpod 认证 / 衣柜 / 社区 / 主题状态
- `lib/shared/`：远程图片、视频、徽章、卡片、底部抽屉等通用组件
- `lib/features/`：19 个页面与 5 Tab Shell
- `assets/badges/`：15 枚透明底徽章（lv1~lv7、t01~t08）
- `assets/tabbar/`：5 Tab 选中/未选中图标
