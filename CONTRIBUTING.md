# 贡献指南 (Contributing to YajinShield)

感谢你关注 **押金盾 · 租房交接留证 (YajinShield)**！

## 开发环境准备

1. 安装 [Flutter SDK](https://docs.flutter.dev/get-started/install) (`>= 3.27.0`, Dart `>= 3.4.0`)。
2. 克隆仓库并补全本机平台目录（如尚未生成）：

```bash
flutter create --org io.github.yajinshield --project-name yajinshield --platforms=android,ios,linux,macos,windows,web .
flutter pub get
```

3. 运行静态检查与单元测试：

```bash
flutter analyze
flutter test
```

## 代码规范

- 遵循 `analysis_options.yaml` 中的 `flutter_lints` 规则。
- 保持 **90/10 单色极简设计规范**：白/浅灰底色（`#FFFFFF` / `#F7F7F8`）、`#181818` 主文字、`#6A6A6A` 次文字、`1px #E5E5E7` 分隔线、单一 `#0066CC` 强调色。
- 新增核心逻辑（如对比计算、JSON 序列化、PDF 排版）时，请在 `test/` 中补充对应单元测试。

## 提交 Pull Request

1. 从 `main` 分支新建功能分支（如 `feat/water-meter-photo` 或 `fix/pdf-cjk-fallback`）。
2. 确保 `flutter analyze` 零警告/错误，且 `flutter test` 全部通过。
3. 在 PR 描述中简要说明改动背景、测试方式及涉及平台。
