# VIctory-xmem 每日构建

只保存构建流水线，不包含上游源码。每天定时拉取 [lobomfz/VIctory-xmem](https://github.com/lobomfz/VIctory-xmem) 源码并交叉编译 Windows 目标，产出 `victory.exe`。

- **定时**：每天 02:00（北京时间，对应 18:00 UTC）
- **手动触发**：Actions → `nightly` → Run workflow
- **工件**：每次运行的 `victory-xmem-<commit>` 压缩包，保留 90 天
- **发布**：Releases 中的 `nightly` 预发布，每天覆盖更新

## 构建方式

与上游 `build.sh` 等价，只是在 Linux CI 上执行：

| 环节 | 做法 |
|---|---|
| 源码 | `git clone --depth 1` 上游，构建戳记用上游 commit |
| 工具链 | `rust-toolchain.toml` 指定的 Rust 1.98.1 + `x86_64-pc-windows-msvc` 目标 |
| Windows SDK | `xwin 0.10.0` 拉取 MSVC/Windows SDK，等价于 `./setup.sh sdk` |
| 编译器 | `clang-cl` / `lld-link` / `llvm-lib`，`-C target-cpu=x86-64-v3` |

与上游的区别仅在 CI 适配：不用 `systemd-run --user`（runner 没有用户级 systemd），改为直接调用 cargo；不构建 `deps/` 里的 Mesa、vkd3d-proton、Wine —— 这些是运行游戏用的运行时组件，上游 `setup.sh` 在用户机器上准备即可。

构建脚本见 [`ci/build.sh`](ci/build.sh)，工作流见 [`.github/workflows/build.yml`](.github/workflows/build.yml)。

## 说明

- 产物只由上游源码编译而成，不含任何游戏文件、密钥或素材。
- 上游为 GPL-3.0-or-later；如需分发请同时提供源码出处。
