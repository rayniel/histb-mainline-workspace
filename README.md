# HiSTB mainline workspace

用于 HiSilicon Hi3798MV100 等 HiSTB 平台的主线 Linux 实验工作区。它通过
Podman/Docker 提供可重复的 32 位 ARM 构建环境，并把
`rayniel/histb-patches` 作为 Git submodule。

- Fork：[rayniel/histb-patches](https://github.com/rayniel/histb-patches)
- Upstream：[histb-mainline/patches](https://github.com/histb-mainline/patches)
- 当前基线：Linux `7.4-rc4`，提交由 `patches/baseline` 固定

## 仓库布局

```text
.
├── Containerfile
├── patches/                 # submodule: rayniel/histb-patches
├── scripts/
│   ├── build.sh
│   ├── check.sh
│   ├── entrypoint.sh
│   ├── menuconfig.sh
│   ├── prepare.sh
│   ├── run.sh
│   ├── series.sh
│   ├── status.sh
│   ├── clean.sh
│   └── sync-upstream.sh
├── linux/                   # 忽略的已打补丁源码
├── out/                     # 忽略的构建输出
└── .cache/                  # 忽略的 Linux bare cache
```

本仓库不包含 Linux 源码归档、SDK、厂商预编译固件、密钥或生成的镜像。

> 社区提交 `64336a8` 的 README 声明有 `series`，但原仓库缺少该文件。
> workspace 的 `hi3798mv100-work` 分支通过 `scripts/series.sh` 补齐并提交它。
> `prepare.sh` 会拒绝缺失或不完整的 `series`，避免依赖隐式顺序。

## 首次克隆

```bash
git clone --recurse-submodules \
  https://github.com/rayniel/histb-mainline-workspace.git
cd histb-mainline-workspace
```

已有 clone 可执行：

```bash
git submodule update --init --recursive
```

## Patch 仓库分支

`patches` 应保留两个远端：

```text
origin    https://github.com/rayniel/histb-patches.git
upstream  https://github.com/histb-mainline/patches.git
```

检查或添加 upstream：

```bash
git -C patches remote -v
git -C patches remote add upstream \
  https://github.com/histb-mainline/patches.git
```

`master` 只同步社区；自己的修改使用独立分支：

```bash
git -C patches switch -c hi3798mv100-work
```

## 构建容器

宿主机需要 Podman 或 Docker：

```bash
./scripts/run.sh --build-image
```

容器提供：

```text
ARCH=arm
CROSS_COMPILE=arm-linux-gnueabihf-
```

验证环境：

```bash
./scripts/run.sh ./scripts/check.sh
```

## 准备 Linux 源码

脚本从 `patches/baseline` 读取 `BASE_SHA`，提取指定上游源码，并用 quilt
应用完整 patch series：

```bash
./scripts/run.sh ./scripts/prepare.sh
```

首次获取 Linux 源码较慢，后续使用 `.cache/linux.git`。默认从 Torvalds 的
GitHub 镜像获取同一个 `BASE_SHA`；可通过 `KERNEL_REPOSITORY` 切换镜像。

已经存在 `linux/` 时默认拒绝覆盖。确认可删除生成源码后：

```bash
FORCE=1 ./scripts/run.sh ./scripts/prepare.sh
```

## 编译

默认使用 `multi_v7_defconfig`：

```bash
./scripts/run.sh ./scripts/build.sh zImage modules dtbs
```

默认并行数取容器可见的全部 CPU 核心；可用 `JOBS=N` 限制并行度：

```bash
JOBS=4 ./scripts/run.sh ./scripts/build.sh zImage modules dtbs
```

构建带 Docker/cgroup v2 选项的 Hi3798MV100 配置：

```bash
CONFIG_FRAGMENT=configs/hi3798mv100-docker.config \
  ./scripts/run.sh ./scripts/build.sh zImage modules dtbs
```

配置片段只会在输出目录还没有 `.config` 时合并。修改片段后，先确认备份
需要保留的配置，再删除 `out/arm/.config` 重新生成。

已有 `.config` 时不会重新生成。指定其他配置：

```bash
CONFIG=multi_v7_defconfig \
  JOBS=4 \
  ./scripts/run.sh ./scripts/build.sh zImage modules dtbs
```

输出位于 `out/arm/`。进入容器：

```bash
./scripts/run.sh bash
```

## 打包旧 Fastboot 可加载镜像

主线产物是分离的 `zImage` 和 DTB，旧 SDK 使用 legacy U-Boot image。根据
真实 Hi3798MV100 Fastboot 日志，使用 load/entry address `0x02000000`，将
HG680-J DTB 追加到 zImage 后生成兼容镜像：

```bash
./scripts/run.sh ./scripts/package.sh
```

生成：

```text
out/images/hi3798mv100-zImage-dtb.bin
out/images/hi_kernel.bin
out/images/hi3798mv100-modules.tar.xz
```

如需重新打包 EC6108V9C，显式选择旧板 DTB：

```bash
DTB_NAME=hi3798mv100-ec6108v9c.dtb \
  ./scripts/run.sh ./scripts/package.sh
```

模块包解压到根文件系统的 `/`。RTL8188ETV 和 RTL8188FTV 都使用主线
`rtl8xxxu` 驱动，同时需要 `firmware-realtek` 提供的固件：

```bash
sudo tar -C / -xJf out/images/hi3798mv100-modules.tar.xz
sudo apt install firmware-realtek
sudo modprobe rtl8xxxu
```

所需固件分别为：

```text
RTL8188ETV/RTL8188EU: /lib/firmware/rtlwifi/rtl8188eufw.bin
RTL8188FTV/RTL8188FU: /lib/firmware/rtlwifi/rtl8188fufw.bin
```

可用以下命令验证识别结果：

```bash
lsusb -nn
dmesg | grep -Ei 'rtl8xxxu|8188'
ip -br link
```

其中 RTL8188ETV 常见 ID 为 `0bda:0179`，RTL8188FTV 常见 ID 为
`0bda:f179`。

默认限制为当前启动参数中 `20M(kernel)` 所允许的大小。确认了不同分区表后，
可覆盖：

```bash
MAX_SIZE=$((32 * 1024 * 1024)) \
  ./scripts/run.sh ./scripts/package.sh
```

首轮测试建议只通过 Fastboot/TFTP 内存加载，不要覆盖当前 eMMC kernel 分区。
确保使用与你的硬件匹配的 DTB；当前脚本对应
`hi3798mv100-ec6108v9c.dtb`。

## 配置内核驱动

打开图形化配置菜单：

```bash
./scripts/run.sh --menuconfig
```

修改后保存退出，再运行：

```bash
./scripts/run.sh ./scripts/build.sh zImage modules dtbs
```

配置位于 `out/arm/.config`，不会因为退出容器而丢失。日常驱动调整不需要重做
`prepare.sh`，也不会覆盖 quilt 补丁。

稳定、需要版本控制的选项应整理到 `configs/*.config`，不要只保留本地
`.config`。例如：

```bash
grep '^CONFIG_USB' out/arm/.config
```

确定需要的选项后，加入对应配置片段：

```bash
CONFIG_FRAGMENT=configs/hi3798mv100-docker.config \
  ./scripts/run.sh ./scripts/build.sh zImage modules dtbs
```

底层 Make 调用已由 `--menuconfig` 封装，日常使用不需要手工输入 `ARCH`、
`CROSS_COMPILE` 或 `O=`。

## 增量编译和持久缓存

以下目录全部挂载在宿主机 workspace 中，不会因容器退出而消失：

```text
linux/          # 已打补丁源码和 quilt .pc 状态
out/arm/        # Kconfig、对象文件和最终镜像
.cache/linux.git# 固定上游提交的本地缓存
.cache/ccache   # GCC 编译器缓存
```

首次编译后，修改驱动或 DTS 可继续运行原构建命令，只重新编译受影响目标。
不要重新运行 `FORCE=1 prepare.sh`；该命令会删除整个源码树和 quilt 状态。

查看持久化状态和 ccache 命中：

```bash
./scripts/run.sh ./scripts/status.sh
```

显式清理构建目录或编译器缓存：

```bash
./scripts/clean.sh build
./scripts/run.sh ./scripts/clean.sh ccache
```

## series 维护

补丁文件命名已经包含社区要求的依赖顺序。补全或重排 `patches/series`：

```bash
./scripts/series.sh
./scripts/series.sh --check
```

只检查当前顺序是否覆盖全部 `.patch`：

```bash
./scripts/series.sh --check
```

检查通过后提交 `patches/series` 到 patch Fork 的开发分支，再提交 workspace
中的 submodule 指针。

## quilt 工作流

将要提交社区的源码修改必须成为 quilt patch：

```bash
cd linux
quilt --quiltrc=../patches/quilt.conf \
  new 8xx-xx-hi3798mv100-board.patch
quilt --quiltrc=../patches/quilt.conf \
  add arch/arm/boot/dts/your-board.dts
# 修改文件
quilt --quiltrc=../patches/quilt.conf refresh
```

提交 patch submodule：

```bash
cd ../patches
git add series '*.patch'
git commit -m "Add Hi3798MV100 board support"
git push -u origin hi3798mv100-work
```

提交 workspace 中的 submodule 指针：

```bash
cd ..
git add patches
git commit -m "Update HiSTB patch series"
git push
```

## 同步社区上游

同步 patch 仓库的 `master`：

```bash
./scripts/sync-upstream.sh
git add patches
git commit -m "Update patches from upstream"
git push
```

更新工作分支：

```bash
git -C patches switch hi3798mv100-work
git -C patches rebase upstream/master
git -C patches push --force-with-lease origin hi3798mv100-work
```

## Hi3798MV100 推荐里程碑

1. 完整社区 patch series 编译通过。
2. EC6108V9C DTS 编译并确认可加载。
3. 添加实际板卡的独立 DTS。
4. UART 和 earlycon 输出。
5. GIC、SMP、定时器稳定。
6. NAND/UBI 或 eMMC 启动。
7. Ethernet、USB 和可写数据分区。
8. cgroup v2、overlayfs、namespaces、seccomp。
9. containerd、runc、Docker。
10. 最后验证 HDMI、音频和编解码。

第一阶段建议只做 headless，并保留旧 Linux 4.4 系统作为回退基线。

Hi3798MV100 eMMC 的 DTS 使用 `hisilicon,hi3798cv200-dw-mshc`。它必须同时
启用 `CONFIG_MMC_DW_HI3798CV200`；否则仅会枚举 SD 控制器，内核会停在
`Waiting for root device /dev/mmcblk0pX...`。

## 安全边界

- 不提交 CA 密钥、私有证书、bootloader 签名密钥。
- 不提交 SDK 专有源码、预编译工具链或受限固件。
- 仅提交已确认可公开的 DTS、驱动和自编写脚本。
