# AstraCore Kernel

<p align="center">
  <img src="camellia/assets/astracore-kernel.jpg" width="420" alt="AstraCore Kernel · ChenXingHai">
</p>

ChenXingHai 的小米 Camellia（MT6833）Android 内核。此分支基于 Android Common Kernel 7.3。

## 内核版本与 root 授权

Camellia 配置的内核版本为 `7.3.0-Astra Core`（4 KiB 页），内置 SukiSU Nova v3.0.0。通过官方 arm64 Manager（`com.sukisu.nova`）按应用管理 root 权限。板级配置关闭 KPM，保留 Manager 签名校验。驱动源码及对应的 UAPI 已随仓库提供。[上游固定版本](https://github.com/SukiSU-Nova/SukiSU-Nova/tree/c60f21b9e00e35e898f8d21e0612465b76b9beec) · [官方 Manager 下载](https://github.com/SukiSU-Nova/SukiSU-Nova/releases/tag/v3.0.0)

驱动沿用上游的功能默认值，其中挂载隐藏和 AVC 审计日志伪装的开关默认为开。本版本已完成 ARM64 内核和模块编译，真机 Manager 授权仍待验证。

## 构建

在 Linux 中设置 `CLANG_BIN` 为包含 Clang、LLD 和 LLVM 工具的目录，再从仓库根目录执行以下命令。

```sh
export CLANG_BIN=/path/to/llvm/bin
bash camellia/build.sh
```

构建脚本输出内核和配套模块。制作 Android 启动镜像时，设置 `STOCK_BOOT` 为 Camellia 原厂 boot 镜像路径，`STOCK_VENDOR` 为原厂 vendor 的 raw ext4 镜像路径，然后运行 `bash camellia/mkboot.sh`。这个打包入口按设备清单校验并装入模块。

[Camellia 板级配置](camellia/android18-7.3.config) · [启动模块清单](camellia/ramdisk-modules.txt) · [Android Common Kernel 补丁指南](Documentation/android-common-kernel-patches.md)
