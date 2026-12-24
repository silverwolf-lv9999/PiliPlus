# Changelog

本项目（PiliNova / fork）的版本变更记录。格式参考 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)，版本号按本 fork 规则命名（见 [docs/BUILD.md](docs/BUILD.md)）。

> - 这里只记「相对上一个版本」的变化，不重复罗列累积功能。
> - 发版时的 Release body 从对应版本段落摘取。
> - 踩坑根因与解决方案不写在这里，进 [docs/PITFALLS.md](docs/PITFALLS.md)。

## [Unreleased]

### Fixed

- 修复带入首评时评论详情滚动区空白，以及未开始播放时折叠播放器缺少「立即播放」入口的问题。
- 上游线程化模式隐藏不适用的楼中楼排序。切换时保留各视图的折叠状态，刷新后清理旧树缓存。
- 修复评论详情里的装扮图越界和窄屏排序行溢出。
- 视频内评论详情为标题和排序行单独留出固定空间，回复列表从下方滚动。关闭键移至左侧，避开右侧悬浮球。

### Changed

- 将 fork 评论树开关和最大深度集中到「设置 → 评论设置」，沿用现有设置值。

## [2.2.0x1] - 2026-11-09

release tag `2.2.0x1`。

### Changed

- 同步上游 2.2.0 / 2.2.0.1 / 2.2.0.2（跨越 3 个版本，274 文件），fork 自研功能全部保留：
  - 音质 / 画质模型重构为 `BaseQuality` sealed class（`part` 文件），新增 `rank`，选流统一走 `VideoUtils.findTargetAudio` / `findTargetVideo`；
  - 评论体系重构为 `lib/pages/common/reply/`，新增折叠评论卡片、大表情动画、跳转高亮；
  - 「我的」页由单卡片改为 tab 架构（收藏 / 历史 / 稍后再看 / 订阅）；
  - 设置页拆分 `dm_settings` / `dyn_settings` / `play_settings` / `reply_settings`；
  - Flutter 3.47.9（Dart 3.13.7）、material_ui 1.9.0。
- 项目文档重构：新增 `AGENTS.md`（AI 入口）、`CLAUDE.md`、`CHANGELOG.md`、`docs/`（架构 / 构建 / 踩坑）；`DEV_MEMO.md` 归档到 `docs/archive/`，不再维护。

### Removed

- 「我的」页卡片自定义排序（被上游 tab 架构取代，`MineCardType` 三个文件与 `mineCardSort` 设置项一并移除）。

### Fixed

- 「自动选择最佳音质」接入上游 rank 模型：以 `rank: 1000` 参与匹配，仍取可用最高音质。
- 账号数据升级不崩：上游 `buvid` 占用 Hive field 4，`replyAccountInitialized` 挪到 field 5，读取时按运行时类型兼容旧数据。
- CI 构建不再受 GitHub release 大文件 504 影响：构建前预热 `kotlin-compiler-embeddable` 与 media_kit 的 libmpv jar（详见 [docs/PITFALLS.md](docs/PITFALLS.md) 1.13）。

## [2.1.6.2x1] - 2026-10-20

release tag `2.1.6.2x1`，versionCode `5549`，CI run `39374799621`。

### Fixed

- 视频详情页「未播放就上滑折叠」后整块变灰、点击无反应：未进入播放态时不再渲染不透明折叠工具栏，点击按真实播放状态路由，并在播放后正常展开。
- 应用内「检查更新」改为检测本仓库 `Silverwolf-LV9999/PiliPlus`，不再误报上游版本。

### Changed

- 同步上游 2.1.6.2（含播放器、文章、赛事等更新）。
- 移除「播放后强制拉回顶部」，避免打断用户滚动。
- 升级 Flutter 3.47.7 与相关依赖。

## [2.1.6x1] - 2026-10-05

release tag `v2.1.6.1`，versionCode `5521`。

### Added

- CDN 自动选择最快节点、自动最佳音质、听视频进度上报。
- 支持独立选择评论获取账号。
- 评论树。
- 哔哩清风（BiliBreeze）广告折叠。
- 「我的」页卡片可编辑排序。
- 发布历史：评论 / 视频弹幕 / 直播弹幕。
- 动态「…」面板新增「复制链接」，并支持面板内滚动。
- 弹幕记录入口移到「我的」页。

### Changed

- 同步上游 2.1.6（17 个冲突文件，fork 自研功能全部保留）。

## [2.1.5x1] - 2026-09-27

release tag `v2.1.5.1`，versionCode `5452`。

### Changed

- 同步上游 2.1.5（62 提交 / 107 文件）。
- 应用显示名最终定为 **PiliNova**（期间曾短暂改为 PiliMax）；包名、import、仓库 slug 不变。

## [2.1.4.2] - 2026-09-14

release tag `v2.1.4.2`，versionCode `5383`。

### Added

- 自定义缓存路径。
- 合并 / 分离缓存；安卓端用 `MediaMuxer` 将 DASH 音画合并为单个 MP4。
- 下载面板顶部两行排布；仅下载音频时自动隐藏「合并/分离缓存」。
- 关于页新增本 fork 仓库链接。

### Changed

- 改用正式 release 签名（不再使用 debug 签名）。
- 应用内版本号支持 `.X` 后缀（如 `2.1.4x2`）。

### Fixed

- 四段版本号 `2.1.4.2` 被 Flutter 判为非法、回退成 `1.0` / `1`。

## [2.1.4.1] - 2026-09-14

release tag `v2.1.4-cache-tag`。

### Changed

- 同步官方 PiliPlus v2.1.4。
- 保留视频 TAG 屏蔽、缓存听视频 / 仅下载音频。

## [2.1.3.2] ~ [2.1.3.7] - 2026-09-13

基于官方 2.1.3 的发布序列：

- `2.1.3.2`（`v2.1.3-tagfilter`）：视频 TAG 屏蔽。
- `2.1.3.3`（`v2.1.3-cachelisten`）：缓存听视频 / 仅下载音频，缓存音频进入音乐播放器。
- `2.1.3.4`（`v2.1.3-cachelisten2`）：缓存音质选择；播放列表正序/倒序。
- `2.1.3.5`（`v2.1.3-cache-tag`）：整合标签过滤与缓存听视频。
- `2.1.3.6`（`v2.1.3-cache-tag-fix`）：修复若干问题（未附安装包）。
- `2.1.3.7`（`v2.1.3-cache-tag-fix2`）：修复经耳机图标进入音乐模式时标题/封面错取首个仅音频项。

> `2.1.3.1`（翻译版）因失败废弃并删除，不在当前序列中。
