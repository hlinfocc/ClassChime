# 🔔 课铃 ClassChime

> **让每一次上下课，都准时响起。**

[![Platform](https://img.shields.io/badge/platform-Windows-0078D6?logo=windows&logoColor=white)](https://www.microsoft.com/windows)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](#-许可证)
[![Version](https://img.shields.io/badge/version-2.1.0-blue.svg)](#)

课铃（ClassChime）是一款面向学校、机房与多媒体教室的 **Windows 桌面智能打铃迷你悬浮时钟应用**。开机即静默运行，按周课表精准触发系统通知与中文语音播报；支持单双周差异化课表、自动计算下课时间、多课表切换、托盘驻留，以及全屏 PPT 下的迷你悬浮时钟。全程本地离线运行，数据仅保存在本机。

---

## ✨ 功能特性

### 智能打铃

- **周课表**：周一至周日可分别配置各自的课程，每天严格按当天课程时间打铃。
- **单双周差异**：每节课可独立标记「单周 / 双周 / 全周」，依据「第一周日期」自动推算当前处于单周还是双周，实现如「一二节单双周都有、三四节仅双周」的课表。
- **下课时间自动计算**：只需填写上课时间，下课时间 = 上课时间 + 课时时长，无需手动录入。
- **课时时长可配置**：课表可设置默认课时时长（如 45 分钟），单节课亦可单独覆盖（如 40 分钟）。
- **精准定时**：秒级心跳校验，不依赖系统计划任务；电脑休眠唤醒后若错过时间点，1 分钟内自动补发。
- **跳过规则**：支持跳过周末与自定义节假日。
- 迷你悬浮时钟：全屏模式置顶的迷你悬浮时钟；更好的把握上课时间。

### 运行与交互

- **多课表管理**：可保存多份周课表，任意一份可设为开机默认。
- **启动选择**：启动时 3 秒倒计时，期间可点击选择课表，超时自动加载默认课表。
- **铃声与语音**：铃声、语音播报可分别独立开关；同时开启时先播放铃声、后朗读中文播报（Windows 本地 SAPI）。
- **系统通知**：Windows 原生 Toast 通知。
- **迷你悬浮时钟**：一键切换 140×60 无边框置顶窗口，支持拖动，双击或点击图标即可还原主界面，方便全屏放映 PPT 时把握节奏。
- **托盘驻留**：关闭窗口不退出，托盘右键可显示主界面、启动/停止打铃、退出。
- **开机自启**：写入当前用户启动项，无需管理员权限。

### 数据与本地化

- **本地离线**：基于 Hive 的本地存储，断网可用，数据仅保存在本机。
- **随包迁移**：数据写入程序目录 `data`，整目录拷贝即可连同课表一起迁移。
- **全中文界面**：应用界面与日期 / 时间选择器等内置控件均为中文。

## 🖼️ 界面预览

![主界面](docs/dashboard.png)

## 🧱 技术栈

| 模块 | 选型 |
| :--- | :--- |
| 框架 | Flutter (Windows Desktop) |
| 状态管理 | provider |
| 本地存储 | hive / hive_flutter |
| 窗口管理 | window_manager |
| 系统托盘 | tray_manager |
| 桌面通知 | local_notifier |
| 语音播报 | flutter_tts |
| 开机自启 | launch_at_startup |
| 音频播放 | audioplayers |
| 本地化 | flutter_localizations |

## 📁 目录结构

```

ClassChime/
├── lib/
│   ├── main.dart                  # 入口：窗口、托盘、服务与本地化初始化
│   ├── app_state.dart             # 全局状态与业务操作
│   ├── theme.dart                 # 应用主题
│   ├── models/                    # 周课表、课程、打铃事件与 Hive 适配器
│   ├── services/                  # 调度、存储、通知、语音、托盘、开机自启、日志
│   ├── pages/                     # 启动页、控制台、设置、迷你悬浮时钟
│   ├── widgets/                   # 通用组件与课程编辑对话框
│   └── utils/                     # 时间与单双周计算工具
├── assets/
│   ├── bell_sound.wav             # 内置提示音
│   └── tray_icon.ico              # 托盘图标
├── test/                          # 单元测试
├── windows/                       # Windows 原生工程配置
├── pack_release.bat               # 一键打包脚本（构建 + 校验 + 生成 zip）
└── pubspec.yaml
``

## 🚀 快速开始

### 环境要求

- Windows 10 / 11（x64）
- Flutter 3.x（已启用 Windows Desktop 支持）
- Visual Studio 2022（含「使用 C++ 的桌面开发」工作负载）
- `nuget.exe`（`flutter_tts`、`audioplayers_windows` 构建时需要；置于 PATH 或 `NuGet/` 目录）

### 获取与运行

```bash
git clone https://github.com/hlinfocc/ClassChime.git
cd class_chime

# 依赖（国内网络可使用镜像）
PUB_HOSTED_URL=https://pub.flutter-io.cn flutter pub get

# 运行（调试）
flutter run -d windows
```

### 构建与打包

```bash
# 直接构建 Release
flutter build windows --release
```

或使用一键打包脚本（自动查找本机 Flutter、准备 nuget.exe、校验构建产物、复制 VC++ 运行库并生成可分发的 zip）：

```bash
pack_release.bat
```

构建产物：`build/windows/x64/runner/Release/ClassChime.exe`
打包产物：`ClassChime_Release_win-x64.zip`（解压后双击 `ClassChime.exe` 即可运行）。

## 💾 数据存储

- 课表与设置：程序目录 `data\storage`（Hive boxes：`timetables`、`settings`）。
- 运行日志：`data\logs\classchime.log`。
- 若程序目录不可写，则回退到 `%APPDATA%\ClassChime\data`。
- 打包时会排除用户数据目录，避免把本机课表带入发布包。

## 🧪 测试

```bash
flutter test
```

## 🤝 贡献

欢迎提交 Issue 与 Pull Request：

1. Fork 本仓库并新建分支：`git checkout -b feat/your-feature`
2. 提交前请确保 `flutter analyze` 无错误、`flutter test` 通过
3. 提交 PR 并说明改动目的与影响范围

## 📄 许可证

本项目基于 [MIT License](LICENSE) 开源发布。

```text
MIT License

Copyright (c) 2026 ClassChime Contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## ⚠️ 免责与合规

- 内置铃声《瓦妮莎的微笑》来源于网络（`assets/bell_sound.wav`）。
- 本软件仅用于合法的教学辅助场景，使用中产生的任何后果由使用者自行承担。