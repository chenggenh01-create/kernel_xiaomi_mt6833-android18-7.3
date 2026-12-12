# AstraCore Kernel

<p align="center">
  <img src="camellia/assets/astracore-kernel.jpg" width="420" alt="AstraCore Kernel · ChenXingHai">
</p>

[中文](#中文) · [English](#english)

## 中文

ChenXingHai 的小米 Camellia（MT6833）Android 内核。此分支基于 Android Common Kernel 7.3。

### 内核版本与 root 授权

Camellia 配置的内核版本为 `7.3.0-Astra Core`（4 KiB 页），内置 SukiSU Nova v3.0.0。通过官方 arm64 Manager（`com.sukisu.nova`）按应用管理 root 权限。板级配置关闭 KPM，保留 Manager 签名校验。驱动源码及对应的 UAPI 已随仓库提供。[上游固定版本](https://github.com/SukiSU-Nova/SukiSU-Nova/tree/c60f21b9e00e35e898f8d21e0612465b76b9beec) · [官方 Manager 下载](https://github.com/SukiSU-Nova/SukiSU-Nova/releases/tag/v3.0.0)

驱动沿用上游默认设置，挂载隐藏和 AVC 审计日志伪装均默认开启。

### 真机验证

在 Camellia 上使用 TWRP ramdisk 重打包的启动镜像进行了以下测试。

- Android 从 A 槽启动，加载了 272 个内核模块，SELinux 处于 `Enforcing`。已获授权的 ADB Shell 执行 `su -c id` 后返回 `uid=0(root)`。通过 Manager 对普通应用授权和撤销的完整流程仍待验证。
- 一个 LZ4 压缩的 EROFS 测试镜像在手机上成功只读挂载，读出的文件通过了 SHA-256 校验。测试 ROM 的 `system`、`system_ext`、`vendor` 和 `product` 分区使用 ext4，`/data` 使用 F2FS。
- 在一次 18 分 32 秒的观察中，设备持续运行。此前另一份启动镜像曾在约 11 分 48 秒时因 `hang_detect` 重启。

### 构建

在 Linux 中设置 `CLANG_BIN` 为包含 Clang、LLD 和 LLVM 工具的目录，再从仓库根目录执行以下命令。

```sh
export CLANG_BIN=/path/to/llvm/bin
bash camellia/build.sh
```

默认内核产物为 `out/kernel/arch/arm64/boot/Image`，构建脚本同时生成配套模块。制作 Android 启动镜像时，设置 `STOCK_BOOT` 为 Camellia 原厂 boot 镜像路径，`STOCK_VENDOR` 为原厂 vendor 的 raw ext4 镜像路径，然后运行 `bash camellia/mkboot.sh`。这个打包入口按设备清单校验并装入模块。

[Camellia 板级配置](camellia/android18-7.3.config) · [启动模块清单](camellia/ramdisk-modules.txt) · [Android Common Kernel 补丁指南](Documentation/android-common-kernel-patches.md)

## English

AstraCore Kernel is ChenXingHai’s Android kernel for Xiaomi Camellia (MT6833). This branch is based on Android Common Kernel 7.3.

### Kernel release and root access

The Camellia kernel reports `7.3.0-Astra Core`, uses 4 KiB pages, and includes SukiSU Nova v3.0.0. Use the official arm64 Manager (`com.sukisu.nova`) to manage root access for individual apps. The board configuration disables KPM and keeps Manager signature verification enabled. The repository includes the driver source and its UAPI headers. [Pinned upstream source](https://github.com/SukiSU-Nova/SukiSU-Nova/tree/c60f21b9e00e35e898f8d21e0612465b76b9beec) · [Official Manager download](https://github.com/SukiSU-Nova/SukiSU-Nova/releases/tag/v3.0.0)

Mount hiding and AVC audit log spoofing are enabled by default, as in the upstream driver.

### Device testing

The following checks used a boot image repacked with a TWRP ramdisk on Camellia.

- Android booted from slot A with 272 kernel modules loaded and SELinux in `Enforcing` mode. Running `su -c id` from an authorized ADB shell returned `uid=0(root)`. The full Manager workflow for granting and revoking root access for an ordinary app still needs testing.
- The device mounted an LZ4-compressed EROFS test image read-only, and the file read from it matched its SHA-256 checksum. The test ROM used ext4 for `system`, `system_ext`, `vendor`, and `product`, and F2FS for `/data`.
- The device ran for 18 minutes and 32 seconds without a reboot during one test. An earlier boot image had rebooted after about 11 minutes 48 seconds when `hang_detect` fired.

### Build

On Linux, point `CLANG_BIN` at the directory containing Clang, LLD, and the LLVM tools. Run the following commands from the repository root.

```sh
export CLANG_BIN=/path/to/llvm/bin
bash camellia/build.sh
```

By default, the kernel image is written to `out/kernel/arch/arm64/boot/Image`. The build also produces its matching modules. To create an Android boot image, set `STOCK_BOOT` to the stock Camellia boot image and `STOCK_VENDOR` to the stock vendor partition image in raw ext4 format. Then run `bash camellia/mkboot.sh`. The packaging script checks the modules against the device manifest and includes them in the image.

[Camellia board configuration](camellia/android18-7.3.config) · [Boot module manifest](camellia/ramdisk-modules.txt) · [Android Common Kernel patch guide](Documentation/android-common-kernel-patches.md)
