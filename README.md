# 古诗启蒙（poem-game）

基于 **Godot 4.6.1** 的儿童古诗启蒙小游戏。当前提供：

- **金凯打字**：每个字是乱蹦的「字形怪」；猜对后金凯徒手抓住痛打，填进诗句
- 浅蓝天空 + 程序绘制松树、金凯与字形怪（**无需手绘贴图**）
- 可扩展的古诗 JSON 内容层
- **H5** 经 GitHub Actions 发布到 **GitHub Pages**
- **微信小游戏**导出通路（本地插件 + 文档，不提交引擎二进制）

## 怎么玩

1. 选择一首诗（只显示题目与作者）
2. 诗句以「□」隐藏；右侧蹦出当前「字形怪」
3. 在选项里点出正确的字
4. 猜对 → 金凯冲上去徒手狂揍，怪倒下，字填入诗句；猜错怪会嘲讽
5. 全部打倒即通关，可点「金凯再战」

## 环境要求

| 用途 | 工具 |
|------|------|
| 本地运行 / 编辑 | [Godot 4.6.1](https://godotengine.org/download) |
| H5 预览 | 浏览器；合并到 `main` 后由 Actions 部署 Pages |
| 微信导出 | Godot 4.6.1 + 微信开发者工具 + [导出插件](docs/WECHAT.md) |

仅使用 **GDScript**（Web / 微信均不支持 C#）。渲染为 **Compatibility（WebGL2）**，Web 导出为**单线程**，便于 GitHub Pages 托管。

## 快速开始（本地）

1. 安装 Godot **4.6.1**
2. 打开本仓库根目录的 `project.godot`
3. 按 F5 运行：启动页 →「开始闯关」→ 选择古诗 → 侠客收字

示例诗目（`content/poems/`）：静夜思、春晓、咏鹅、悯农、登鹳雀楼。

## 目录结构

```
├── project.godot
├── export_presets.cfg          # Web 预设名 "Web"
├── content/poems/              # 古诗 JSON + index.json
├── scenes/                     # boot / main_menu / poem_list / game_placeholder
├── scenes/gameplay/            # char_battle_game 侠客收字；line_order_game 旧玩法保留
├── scripts/
│   ├── autoload/               # Platform、GameState
│   ├── data/poem_repository.gd
│   ├── gameplay/               # CharBattle、Swordsman、BoardPiece…
│   ├── theme/palette.gd        # 浅蓝 / 土黄主题色
│   ├── ui/                     # 含 pine_backdrop 程序松树
│   └── setup_wechat_addon.sh
├── docs/WECHAT.md
└── .github/workflows/deploy-pages.yml
```

## 添加一首诗

1. 在 `content/poems/` 新建 JSON，字段示例：

```json
{
  "id": "jing_ye_si",
  "title": "静夜思",
  "author": "李白",
  "dynasty": "唐",
  "order": 1,
  "difficulty": 1,
  "tags": ["启蒙"],
  "lines": ["床前明月光，", "疑是地上霜。", "举头望明月，", "低头思故乡。"],
  "audio": ""
}
```

2. 把文件名加入 `content/poems/index.json` 的 `poems` 数组。

## H5 / GitHub Pages

工作流：`.github/workflows/deploy-pages.yml`

- **Pull Request**：用 `barichello/godot-ci:4.6.1` 导出 Web，上传 `web-build` 产物
- **推送到 `main`**：同上，并部署到 `gh-pages` 分支

仓库设置：

1. **Settings → Pages → Build and deployment → Source**：Deploy from a branch
2. Branch 选 `gh-pages` / `/ (root)`
3. 首次合并到 `main` 且 Actions 成功后，预览地址一般为：

`https://quanchenlc.github.io/poem-game/`

也可在 Actions 页手动 **workflow_dispatch** 触发（仅 `main` 会部署）。

本地导出：

```text
Project → Export → Web → 导出到 build/web/index.html
```

用本地静态服务器打开 `build/web`（不要直接双击 `index.html`）。

## 微信小游戏

见 [docs/WECHAT.md](docs/WECHAT.md)。摘要：

```bash
chmod +x scripts/setup_wechat_addon.sh
./scripts/setup_wechat_addon.sh
```

在 Godot 中启用插件 → Mini Game Export Dock 填写 AppID → 导出 → 用微信开发者工具导入。

## 玩法扩展

主玩法在 `scenes/gameplay/char_battle_game.tscn`（逐字猜 + 侠客斩字）。
旧的木板排序仍保留在 `line_order_game.tscn`，需要时可再挂回 `GameplayRoot`。

## 许可

示例古诗为公共领域传统作品。引擎与插件遵循各自许可证（Godot / MIT 系插件）。
