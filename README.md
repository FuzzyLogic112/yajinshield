# 押金盾 · 租房交接留证 (YajinShield)

> 开源、离线优先、全平台（Android / iOS / Windows / macOS / Linux / Web）的租房入住交接与退房对比留证工具。

**YajinShield** is an open-source, offline-first Flutter application built for tenants and landlords in China to document move-in inspections, compare move-out conditions, track utility meter deltas, collect dual handwritten signatures, and export print-ready A4 Chinese PDF reports — with zero server upload and zero account required.

## 核心特性

- **双模式对比**：支持 **入住交接** 与 **退房对比** 双模式，内置 **载入示例** 一键体验完整流程。
- **租赁信息与押金台账**：记录房源地址、租金、押金、租期、房东与租客信息。
- **水电燃气与钥匙清单**：覆盖 **电表 / 冷水 / 热水 / 燃气** 读数，退房模式自动计算用量差值（`退房 - 入住`）；支持钥匙、门禁卡、停车卡等交接核对。
- **分房间留证**：预设客厅、主卧、次卧、厨房、卫生间、阳台（可自由新增/删除房间及检查项），每项支持 **完好 / 轻微磨损 / 损坏 / 不适用** 四档评级、文字备注和带时间戳的本地照片附件。
- **退房争议摘要**：自动筛选退房较入住评级变差的项目，附带“自然损耗免责提示”，减少押金扣款争议。
- **双端手写签名与防篡改锁定**：内置房东与租客双签名板，签字后支持一键锁定记录，防止误改；解锁需二次确认。
- **A4 中文 PDF 报告**：基于 `pdf` + `printing` 导出专业 A4 留证报告，内置 **三级 CJK 字体加载/降级策略**（优先本地 `assets/fonts/NotoSansSC-Regular.ttf` → `PdfGoogleFonts.notoSansSCRegular()` → 安全回退默认字体不崩溃）。
- **本地持久化与备份**：使用 `shared_preferences` 自动本地保存，并支持 JSON 备份文件导出/导入跨设备迁移。
- **极简视觉风格**：严格遵循 90/10 单色设计语言（`#FFFFFF` / `#F7F7F8` 背景、`#181818` 主墨色、`#6A6A6A` 次文字、`1px #E5E5E7` 细线分割、`#0066CC` 单一强调色），手机端与桌面宽屏自适应。

## 项目架构

```text
lib/
├── main.dart                    # 应用入口与 Riverpod ProviderScope
├── theme/
│   └── app_theme.dart           # 90/10 单色极简设计令牌与 ThemeData
├── models/
│   └── inspection.dart          # 数据模型、对比引擎与内置示例数据
├── state/
│   └── inspection_provider.dart # Riverpod 状态管理、自动持久化、锁定与导入导出
├── services/
│   ├── storage_service.dart     # shared_preferences 本地存储
│   ├── media_service.dart       # 图片选择（带时间戳）与 JSON 文件导入/导出
│   └── pdf_service.dart         # A4 中文 PDF 排版与三级字体回退
├── widgets/
│   ├── hairline_card.dart       # 1px 细线平面容器（零嵌套冗余）
│   ├── section_header.dart      # 区块标题组件
│   ├── status_chip.dart         # 状态评级选择器
│   └── signature_pad.dart       # 手写签名板封装（基于 signature 包）
└── screens/
    ├── home_shell.dart          # 移动端底部导航 / 桌面端侧栏自适应壳层
    ├── overview_tab.dart        # 房源、租期、模式切换、退房争议摘要
    ├── meters_keys_tab.dart     # 水电燃气读数与钥匙清单
    ├── rooms_tab.dart           # 分房间检查、备注与拍照留证
    └── sign_export_tab.dart     # 双端签名、锁定/解锁、PDF 预览导出、JSON 备份
```

## 开源组件复用说明

本项目遵循 **Reuse-Before-Build** 原则，底层能力直接复用成熟开源包：

| 能力 | 选用组件 | 许可 |
| --- | --- | --- |
| 状态管理 | `flutter_riverpod` | MIT |
| 本地持久化 | `shared_preferences`, `path_provider` | BSD-3-Clause |
| 拍照与文件选择 | `image_picker`, `file_picker` | Apache-2.0 / MIT |
| 手写签名板 | `signature` | MIT |
| A4 PDF 与打印分享 | `pdf`, `printing` | Apache-2.0 / MIT |
| 日期与 ID | `intl`, `uuid` | BSD-3-Clause / MIT |

## 本地开发与运行

### 环境要求
- Flutter SDK `>= 3.27.0`
- Dart SDK `>= 3.4.0`

### 快速启动

```bash
# 1. 如尚未生成平台目录，先初始化所需平台
flutter create --org io.github.yajinshield --project-name yajinshield --platforms=android,ios,linux,macos,windows,web .

# 2. 安装依赖
flutter pub get

# 3. 静态检查与单元测试
flutter analyze
flutter test

# 4. 启动应用（例如 Web / macOS / Windows / Android）
flutter run -d chrome
```

### 离线中文字体配置（可选）

默认情况下 PDF 导出会尝试通过 `PdfGoogleFonts.notoSansSCRegular()` 获取思源黑体。如需 **100% 离线** 导出中文 PDF，请将 `NotoSansSC-Regular.ttf` 放入 `assets/fonts/` 目录，并取消 `pubspec.yaml` 中 `fonts:` 段的注释。

## 平台构建产物（GitHub Actions）

每次推送 `v*` 标签或手动触发 workflow 后，[GitHub Actions](.github/workflows/release.yml) 会自动构建并上传至 Releases：

| 平台 | 产物文件 | 说明 |
| --- | --- | --- |
| Android | `yajinshield-android-release.apk` | 直接安装（需允许未知来源） |
| Windows | `yajinshield-windows-x64.zip` | 解压运行 `yajinshield.exe` |
| Linux | `yajinshield-linux-x64.tar.gz` | 解压运行可执行文件 |
| macOS | `yajinshield-macos.dmg` | 拖拽至 Applications（首次打开需右键确认） |
| Web | `yajinshield-web.zip` | 静态部署至任意 HTTP/HTTPS 服务器 |

> CI 发布步骤使用 `if: !cancelled()` 与独立构建任务，即使单个平台构建超时或失败，其他平台的安装包仍会正常挂载到 Release。

## 免责声明

本应用生成的交接记录与 PDF 报告仅用于房东与租客之间客观留证，不构成正式法律意见。

## License

[MIT](LICENSE)
