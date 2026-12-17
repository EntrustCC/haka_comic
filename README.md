# CC Comic · iOS

[![iOS 18+](https://img.shields.io/badge/iOS-18%2B-000000?logo=apple)](#兼容性)
[![License: GPL-3.0](https://img.shields.io/badge/License-GPL%203.0-blue.svg?logo=gnu)](./LICENSE)

CC Comic 是从 [HaKa Comic（raoxwup/haka_comic）](https://github.com/raoxwup/haka_comic) fork 而来的第三方哔咔漫画客户端。本仓库着重改造 iOS 体验，**iOS 版重构由 Codex 6.3 辅助开发**。感谢 HaKa Comic 的原作者与贡献者。

iOS 界面按模块迁移到 Swift、UIKit 和 SwiftUI。Flutter 仍负责路由及部分页面，原有阅读逻辑、数据和 Rust 组件继续保留，并非全项目改写为 Swift。

## iOS 版亮点

- **阅读**：iOS 原生阅读进度滑块，点轨道即可跳页；保留精确跳页、章节目录、阅读设置和自动阅读。底部工具栏收紧为两行，窄屏或大字号给滑块单独留出一行；菜单锁定状态使用简短、非模态的原生提示。
- **分类与排行**：分类支持封面书架与详细列表，滚动到末尾自动续载，也可从菜单直接跳页。排行榜用系统分段按钮切换日榜、周榜、月榜和骑士榜。
- **本地资料库**：本地收藏夹和下载页面使用原生界面，可整理收藏、管理下载，并导入支持格式的本地漫画离线阅读。
- **设置与通知**：设置分组、部分开关与选择器用系统控件；通知明确区分有消息、暂无通知与加载失败，深浅色都可正常查看。

## 界面截图

截图来自 iOS 26.3 模拟器。封面、漫画、通知和下载进度均为演示数据。

| 分类书架 | 阅读工具栏 | 排行榜 |
| :---: | :---: | :---: |
| <img src="./screenshots/ios/bookshelf.png" alt="iOS 分类页的三列封面书架" width="220"> | <img src="./screenshots/ios/reader.png" alt="漫画阅读页上的两行原生玻璃工具栏" width="220"> | <img src="./screenshots/ios/ranking.png" alt="带日榜、周榜、月榜和骑士榜的原生排行榜" width="220"> |

| 我的下载 | 通知 | 设置 |
| :---: | :---: | :---: |
| <img src="./screenshots/ios/downloads.png" alt="深色模式下的下载任务和离线阅读状态" width="220"> | <img src="./screenshots/ios/notifications.png" alt="深色模式下的系统通知与回复示例" width="220"> | <img src="./screenshots/ios/settings.png" alt="按外观、浏览与阅读、网络与存储分组的设置" width="220"> |

## 兼容性

- **最低 iOS 18.0。** iOS 26 及以上的原生导航与部分阅读控件采用系统 [Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass)。漫画内容不加玻璃；旧系统使用兼容外观。阅读工具栏在开启「降低透明度」时使用实色背景。
- 界面与交互已在 iOS 26.3 模拟器检查，并编译验证了 arm64 真机 Release 包；这不等同于已在 iOS 18 真机上安装和跑完所有功能。

## 下载与构建

- 有可用构建时，请从本 fork 的 [iOS Actions](https://github.com/EntrustCC/haka_comic/actions/workflows/ios.yml) 获取产物。流程生成的 IPA **未签名**，不会直接安装到真机；可用 AltStore 等工具自签后侧载。
- 若要找上游的 Android、macOS、Windows 或 Linux 版本，见 [HaKa Comic Releases](https://github.com/raoxwup/haka_comic/releases)。上游构建不包含本 fork 的 iOS 改动。

在 macOS 上构建需要包含 iOS 26 SDK 的 Xcode（用于编译 Liquid Glass API，**不改变 iOS 18 的最低运行版本**）、Flutter 3.50.1 或更新兼容版本、Rust stable 和 CocoaPods。Dart 与依赖约束见 [pubspec.yaml](./pubspec.yaml)。

```sh
flutter pub get
flutter test
flutter build ios --release --no-codesign
```

完整 IPA 打包流程见本仓库的 [iOS CI 配置](./.github/workflows/ios.yml)。

## 许可证

遵循上游 [GPL-3.0](./LICENSE)，保留原项目许可证。本项目不是哔咔漫画的官方客户端。
