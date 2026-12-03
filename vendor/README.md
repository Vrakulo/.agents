# vendor

第三方 skill 仓库，以 git submodule 引入。本目录只保存 submodule 的 commit 指针和
`.gitmodules` 配置，不包含第三方内容本身。

| 子模块 | 上游 | 许可证 |
| --- | --- | --- |
| `mattpocock-skills` | [mattpocock/skills](https://github.com/mattpocock/skills) | MIT |
| `addyosmani-agent-skills` | [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) | MIT |
| `wondelai-skills` | [wondelai/skills](https://github.com/wondelai/skills) | MIT |
| `cloudflare-skills` | [cloudflare/skills](https://github.com/cloudflare/skills) | Apache-2.0 |
| `midscene-skills` | [web-infra-dev/midscene-skills](https://github.com/web-infra-dev/midscene-skills) | MIT |
| `phuryn-pm-skills` | [phuryn/pm-skills](https://github.com/phuryn/pm-skills) | MIT |

每个上游的许可证全文保留在其 submodule 根目录的 `LICENSE` 中。仓库根目录的 MIT 许可
不覆盖本目录，第三方内容遵循各自上游的许可证。

## 约定

- 不要修改本目录下的任何文件。需要调整时，在 `skills/` 下写自己的 wrapper skill，并
  在其中注明来源。
- 不要把这里的文件复制进仓库其他位置。submodule 只保存指针，这是本仓库避免再分发
  第三方内容的前提。
- skill 通过 `scripts/link-skills.sh` 软链到 `~/.agents/skills` 或
  `~/.config/opencode/skills`，不复制内容。

## 更新

在没有特别说明的情况下，按子模块是否有发布决定更新目标：

- **有发布**（`addyosmani-agent-skills`、`mattpocock-skills`、`phuryn-pm-skills`、
  `wondelai-skills`）：更新到最后一个正式发布版本的 tag，跳过预发布 tag。不要用
  `git submodule update --remote`，它会越过 tag 落到默认分支的最新 commit。
- **无发布**（`cloudflare-skills`、`midscene-skills`）：更新到默认分支的最后一次
  commit。

有发布的子模块：

```bash
git submodule update --init --recursive
git -C vendor/<name> fetch --tags
git -C vendor/<name> tag --sort=-v:refname | head          # 确认最新的正式版本 tag
git -C vendor/<name> checkout <tag>
git diff --submodule=log vendor/<name>                     # 先 review SKILL.md 的变化
git add vendor/<name>                                      # 提交新的 commit 指针
```

无发布的子模块：

```bash
git submodule update --init --recursive
git submodule update --remote vendor/<name>                # 更新到默认分支最新 commit
git diff --submodule=log vendor/<name>                     # 先 review SKILL.md 的变化
git add vendor/<name>                                      # 提交新的 commit 指针
```

提交前核对实际指针：

```bash
git -C vendor/<name> describe --tags                       # 有发布时应输出对应的 tag
git -C vendor/<name> rev-parse HEAD
```

skill 是会被 agent 执行的指令，更新前先读 diff，再决定是否提交。
