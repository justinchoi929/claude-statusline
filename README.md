# claude-statusline

Claude Code 的状态栏：模型、上下文、缓存倒计时、5 小时和每周限额，一直显示在输入框下方，不用反复输入 `/usage`。

![状态栏预览：第一行是模型、文件夹、git 分支、上下文、缓存倒计时和增删行数，第二行是 5 小时和每周限额的双层进度条](assets/preview.png)

## 安装

```sh
git clone https://github.com/justinchoi929/claude-statusline.git
cd claude-statusline
./install.sh
```

然后新开一个 Claude Code 会话。

安装脚本会把 `statusline.sh` 复制到 `~/.claude/`，并修改 `settings.json` 里的 `statusLine` 这一项，其他设置不动。被改动的文件都会先备份成 `.bak-时间`。如果设置了 `CLAUDE_CONFIG_DIR`，就装到那个目录。

需要：

- `git` 和 `jq`（1.6 或更新）
- [Nerd Font](https://www.nerdfonts.com/) 字体，否则图标会显示成方块
- 支持真彩色的终端，例如 Ghostty、iTerm2。macOS 旧版自带的“终端”可能显示不出正确的颜色

## 显示什么

| 项目 | 说明 |
| --- | --- |
| 模型 · effort | 开了快速模式会多一个闪电图标 |
| 文件夹 | 当前文件夹名 |
| git 分支 | `●` 有未提交的改动（不含新文件），`↑2` 有 2 个提交没推送，`↓2` 有 2 个提交没拉取 |
| 上下文 | 占用百分比和 token 数，70% 变黄，90% 变红 |
| 缓存 | 提示缓存还有几分钟失效。失效后再发消息，整段上下文要重新处理，更费额度 |
| `+156 -23` | 本会话增删的代码行数 |
| 5h、周 | 5 小时和每周限额，后面是重置时间 |

限额进度条分两层：**上层是已用额度，下层是这个周期的时间过去了多少**。上层比下层长，说明用得偏快。用到 70%，或者比时间快 10 个百分点以上，会变黄；到 90% 变红。

- 限额只有订阅账号才有，要等会话里第一条回复之后才出现。
- 窗口太窄时会自动换行。
- 没有数据的项目不显示。

脚本只读 Claude Code 传给它的数据，不联网，不花 token。

## 更新和卸载

```sh
# 更新
git pull && ./install.sh
```

卸载：删掉 `~/.claude/settings.json` 里的 `statusLine`，再删除 `~/.claude/statusline.sh`。

## 修改

直接改 `statusline.sh`，再运行 `./install.sh`。颜色在文件开头的色表里，各项的顺序在文件末尾。

在 macOS 上用 jq 1.6 和 1.8.1 测试过，Linux 没有测试。

## 致谢

样式参考了 [CCometixLine](https://github.com/Haleclipse/CCometixLine)（MIT），配色来自 [Catppuccin](https://github.com/catppuccin/catppuccin) Mocha。这是个人项目，与 Anthropic 没有关联。

## 许可证

[MIT](LICENSE)
