# AstraCore Kernel

<p align="center">
  <img src="camellia/assets/astracore-kernel.jpg" width="420" alt="AstraCore Kernel · ChenXingHai">
</p>

ChenXingHai 的小米 Camellia（MT6833）Android 内核。此分支基于 Android Common Kernel 7.3，采用 4 KiB 页。

## 构建

在 Linux 中设置 `CLANG_BIN` 为包含 Clang、LLD 和 LLVM 工具的目录，再从仓库根目录执行以下命令。

```sh
export CLANG_BIN=/path/to/llvm/bin
bash camellia/build.sh
```

构建脚本输出内核和配套模块。制作 Android 启动镜像时，设置 `STOCK_BOOT` 为 Camellia 原厂 boot 镜像路径，`STOCK_VENDOR` 为原厂 vendor 的 raw ext4 镜像路径，然后运行 `bash camellia/mkboot.sh`。这个打包入口按设备清单校验并装入模块。

[Camellia 板级配置](camellia/android18-7.3.config) · [启动模块清单](camellia/ramdisk-modules.txt) · [Android Common Kernel 补丁指南](Documentation/android-common-kernel-patches.md)
