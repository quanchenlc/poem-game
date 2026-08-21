# 微信小游戏导出说明

本项目使用社区插件 [AnranS/godot_for_minigame](https://github.com/AnranS/godot_for_minigame) 将 Godot 工程导出为微信小游戏。插件认证版本为 **Godot 4.6.1.stable**，请与编辑器版本保持一致。

> CI（GitHub Actions）只负责 **H5 / GitHub Pages**。微信包需要本机微信开发者工具上传，不在 Actions 中自动上架。

## 前置条件

| 工具 | 版本 | 用途 |
|------|------|------|
| Godot | **4.6.1** | 打开工程并导出 |
| 微信开发者工具 | 最新稳定版 | 导入、调试、上传 |
| 微信小游戏 AppID | 测试号亦可 | 填入导出 Dock |

## 安装插件

在仓库根目录执行：

```bash
chmod +x scripts/setup_wechat_addon.sh
./scripts/setup_wechat_addon.sh
# 或指定版本：
# ./scripts/setup_wechat_addon.sh v0.3.0
```

脚本会从 GitHub Release 下载 `godot_mini_game_*.zip`，解压到 `addons/godot_mini_game/`。该目录已在 `.gitignore` 中，**不要提交**（体积大且与引擎版本绑定）。

也可手动从 [Releases](https://github.com/AnranS/godot_for_minigame/releases) 下载 zip，解压后把 `addons/godot_mini_game/` 放到项目根目录。

## 启用与导出

1. 用 Godot **4.6.1** 打开本仓库根目录（含 `project.godot`）。
2. **Project → Project Settings → Plugins**，启用 **Godot Mini Game Export**。
3. 确认已有名为 `Web` 的 Web 导出预设（仓库已提供 [`export_presets.cfg`](../export_presets.cfg)）。插件导出依赖 Web 预设生成资源包。
4. 打开编辑器底部 **Mini Game Export** Dock：
   - 平台：微信小游戏
   - AppID：你的小游戏 AppID（或测试号）
   - 方向：竖屏（本项目 viewport 为 720×1280）
   - Web 预设：选择 `Web`
   - 输出目录：例如 `wechat_export/`（已在 `.gitignore`）
5. 点击 **Export**。
6. 打开微信开发者工具 → **小游戏 → 导入项目** → 选择导出目录 → 导入。
7. 建议：基础库 ≥ 3.2.0；本地调试可勾选「不校验合法域名」。

更细的插件选项见上游文档：[USAGE_zh.md](https://github.com/AnranS/godot_for_minigame/blob/main/docs/USAGE_zh.md)。

## 工程内平台抽象

[`scripts/autoload/platform.gd`](../scripts/autoload/platform.gd) 提供：

- `Platform.is_web()` / `Platform.is_minigame()`
- `Platform.user_data_path()`：统一走 `user://`

进度由 [`game_state.gd`](../scripts/autoload/game_state.gd) 写入 `user://progress.json`。微信环境若需持久化，请在玩法接入后按插件 SDK 做文件系统同步（IndexedDB 在小游戏中不可用）。

## 体积与资源建议

- 主包有大小限制，引擎 WASM 本身较大，导出时按插件说明使用分包。
- 古诗正文目前为轻量 JSON；后续音频、插画建议按诗拆分，必要时放到 CDN / 分包。
- 保持 **Compatibility** 渲染、**单线程** Web 预设，避免 GDExtension / C#。

## 常见问题

**Q: 编辑器版本不是 4.6.1 可以吗？**  
A: 插件自带的小游戏引擎与 Godot 补丁版本必须精确匹配，否则导出或运行会失败。

**Q: 为什么 Actions 不自动发微信？**  
A: 微信上传依赖 AppID、开发者登录与审核流程，不适合在公开 CI 中完成。H5 预览用 Pages 即可。
