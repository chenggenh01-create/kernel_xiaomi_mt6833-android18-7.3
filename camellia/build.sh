#!/bin/bash
TC="${CLANG_BIN:?set CLANG_BIN to the bin/ of a compatible clang toolchain (android18-7.3 uses r596125)}"
TC="$(cd "$TC" 2>/dev/null && pwd)" || { echo "CLANG_BIN must name an existing toolchain directory" >&2; exit 1; }
for tool in clang ld.lld llvm-ar llvm-nm llvm-objcopy llvm-objdump llvm-readelf llvm-strip; do
    tool_path="$TC/$tool"
    [ -x "$tool_path" ] || { echo "missing executable tool: $tool_path" >&2; exit 1; }
done
"$TC/clang" --version >/dev/null 2>&1 || { echo "cannot execute clang: $TC/clang" >&2; exit 1; }
export PATH="$TC:$PATH"
# An explicitly empty LOCALVERSION suppresses SCM suffixes on untagged builds.
export LOCALVERSION=
JOBS="${JOBS:-$(nproc)}"
[[ "$JOBS" =~ ^[1-9][0-9]*$ ]] || { echo "JOBS must be a positive integer" >&2; exit 1; }
R="$(cd "$(dirname "$0")/.." && pwd)"
K=$R; DM=$R/kernel_device_modules-6.6
O="${OUT:-$R/out}/kernel"
[[ "$O" == /* ]] || O="$PWD/$O"
A=(-C "$K" O="$O" ARCH=arm64 LLVM=1 LLVM_IAS=1 KCONFIG_EXT_PREFIX="kernel_device_modules-6.6/")
if [ "${1:-}" = mtk-only ]; then
    for file in .config Module.symvers include/config/auto.conf include/generated/autoconf.h include/config/kernel.release; do
        [ -s "$O/$file" ] || { echo "mtk-only requires $O/$file; run the full build first" >&2; exit 1; }
    done
    [ -x "$O/scripts/mod/modpost" ] || { echo "mtk-only requires $O/scripts/mod/modpost; run the full build first" >&2; exit 1; }
fi
if [ "$1" != mtk-only ]; then
mkdir -p "$O"; : > "$O/.config"
( cd "$O" && make "${A[@]}" gki_defconfig > config.log 2>&1 && \
  bash "$K/scripts/kconfig/merge_config.sh" -m .config "$DM/arch/arm64/configs/mgk_64_k66_defconfig" \
     "$DM/kernel/configs/mt6833_overlay.config" "$DM/kernel/configs/sign.config" "$DM/kernel/configs/userdebug.config" "$R/camellia/android18-7.3.config" >> config.log 2>&1 ) || exit $?
"$K/scripts/config" --file "$O/.config" -d WERROR -d DEBUG_INFO_BTF -d MMC_DW -d MODULE_SIG_FORCE -d TRIM_UNUSED_KSYMS -d DEBUG_DRIVER --set-str MICROTRUST_TEE_VERSION 400 --set-str MODULE_SIG_KEY certs/signing_key.pem -d MTK_CROSS_SCHEDULER -d CSA37F71_SENSOR_NDT -d CHARGER_MT6379 -m MTK_IMGSENSOR_ISP6S_MON -e MACH_CAMERA_MT6833 --set-str CUSTOM_KERNEL_IMGSENSOR "ov48b_qtech_main_mipi_raw ov48b_aac_main_mipi_raw ov8856_ofilm_front_mipi_raw ov8856_aac_front_mipi_raw gc02m1b_qtech_depth_mipi_mono gc02m1b_aac_depth_mipi_mono hi259h_qtech_macro_mipi_raw hi259h_aac_macro_mipi_raw ov02b10_aac_macro_mipi_raw" -d DEVICE_MODULES_CHARGER_MT6370 -m CUSTOM_KERNEL_SENSORHUB -d CAMERA_PMIC_ENABLE -d MTK_LENS -d SND_SOC_SIA91XX_V3_1_0 -d DEVICE_MODULES_SND_SOC_MT6991 -m DRM_PANEL_CAMELLIA -m NFC_ST21NFC
# Keep the stock 4 KiB userspace ABI and the C Binder/ashmem implementations.
"$K/scripts/config" --file "$O/.config" -d RUST -d ANDROID_BINDER_IPC_RUST -e ANDROID_BINDER_IPC -e ANDROID_BINDERFS -e ASHMEM -d ASHMEM_RUST -e ARM64_4K_PAGES -d ARM64_16K_PAGES -d ARM64_64K_PAGES -d KVM -d LTO_CLANG_THIN -e LTO_NONE
# The vendor pinctrl module must be the sole provider; do not disable its
# CONFIG_PINCTRL_MT6833 selection while removing the kernel's own providers.
while read -r sym; do
    "$K/scripts/config" --file "$O/.config" --disable "$sym"
done < <(sed -n 's/^config \(PINCTRL_MT[A-Z0-9_]*\)$/\1/p' "$K/drivers/pinctrl/mediatek/Kconfig")
make "${A[@]}" olddefconfig >> "$O/config.log" 2>&1 || exit $?
"$K/scripts/config" --file "$O/.config" -e SDCARD_FS -e PSTORE -e PSTORE_RAM -e PSTORE_CONSOLE -e PSTORE_PMSG -e PSTORE_FTRACE \
  -e SERIAL_8250 -e SERIAL_8250_CONSOLE -e SERIAL_8250_MT6577 -e SERIAL_EARLYCON \
  --set-str CMDLINE "stack_depot_disable=on cgroup_disable=pressure kasan.stacktrace=off bootconfig mem_sleep_default=s2idle"
"$K/scripts/config" --file "$O/.config" -e FB -e FB_DEVICE -e DRM_FBDEV_EMULATION -d FRAMEBUFFER_CONSOLE
"$K/scripts/config" --file "$O/.config" -d ZRAM_DEF_COMP_LZORLE -e ZRAM_DEF_COMP_LZ4 --set-str ZRAM_DEF_COMP lz4
make "${A[@]}" olddefconfig >> "$O/config.log" 2>&1 || exit $?
fi
start=$(date +%s)
if [ "${1:-}" != mtk-only ]; then
    # The preinit runner needs exported UAPI, and the driver includes the
    # generated SELinux class headers. Prepare both before building drivers.
    make "${A[@]}" -j"$JOBS" headers security/selinux/ > "$O/build-headers.log" 2>&1 || {
        tail -40 "$O/build-headers.log" >&2; exit 1;
    }
    make "${A[@]}" -k -j"$JOBS" Image modules > "$O/build-kernel.log" 2>&1
    kernel_rc=$?
    echo "kernel exit $kernel_rc" >> "$O/build-kernel.log"
    if [ "$kernel_rc" != 0 ]; then tail -40 "$O/build-kernel.log" >&2; exit "$kernel_rc"; fi
fi
REL=kernel_device_modules-6.6
mkdir -p "$O/$REL" "$O/vendor"
for d in "$REL" vendor; do [ -L "$O/../$d" ] || ln -s "kernel/$d" "$O/../$d"; done
MTK=(DEVICE_MODULES_REL_DIR="$REL" DEVICE_MODULES_PATH="$DM" DEVCIE_MODULES_INCLUDE="-I$DM/include")
[ "$1" = mtk-only ] || true
make "${A[@]}" "${MTK[@]}" -k -j"$JOBS" M="$DM" MO="$O/$REL" modules > "$O/build-mtk.log" 2>&1; rc=$?; echo "mtk exit $rc" >> "$O/build-mtk.log"
make "${A[@]}" "${MTK[@]}" -k -j"$JOBS" M="$R/vendor/mediatek/kernel_modules/gpu" MO="$O/vendor/mediatek/kernel_modules/gpu" BUILD_RULE=OOT \
  CONFIG_MALI_MEMORY_GROUP_MANAGER=y CONFIG_MALI_PROTECTED_MEMORY_ALLOCATOR=y CONFIG_DMA_SHARED_BUFFER_TEST_EXPORTER=y \
  KBUILD_EXTRA_SYMBOLS="$O/$REL/Module.symvers" modules > "$O/build-gpu.log" 2>&1 || rc=$?
CN=vendor/mediatek/kernel_modules/connectivity; CO="$O/../vendor/mediatek/kernel_modules/connectivity"
conn() { local d=$1; shift; make "${A[@]}" "${MTK[@]}" TOP="$R" -j"$JOBS" M="$R/$CN/$d" MO="$O/$CN/$d" KCFLAGS="-Wno-missing-prototypes -Wno-missing-declarations" "$@" modules > "$O/build-conn-${d//\//_}.log" 2>&1 || rc=$?; }
conn common KBUILD_EXTRA_SYMBOLS="$O/$REL/Module.symvers"
conn wlan/adaptor/build/connac1x KBUILD_EXTRA_SYMBOLS="$O/$REL/Module.symvers $CO/common/Module.symvers"
conn wlan/core/gen4m MODULE_NAME=wlan_drv_gen4m_6833 SEGMENT=SP \
  KBUILD_EXTRA_SYMBOLS="$O/$REL/Module.symvers $CO/common/Module.symvers $CO/wlan/adaptor/build/connac1x/Module.symvers"
conn bt/mt66xx/wmt BT_PLATFORM=connac1x LOG_TAG="[BT_Drv][wmt]" KBUILD_EXTRA_SYMBOLS="$O/$REL/Module.symvers $CO/common/Module.symvers"
conn gps/gps_stp MODULE_NAME=gps_drv KBUILD_EXTRA_SYMBOLS="$O/$REL/Module.symvers $CO/common/Module.symvers"
conn fmradio/Build/mt6631_6635 KCFLAGS=-DMT6631_FM KBUILD_EXTRA_SYMBOLS="$O/$REL/Module.symvers $CO/common/Module.symvers"
echo "total $(( $(date +%s) - start ))s" >> "$O/build-mtk.log"
if [ "$1" != mtk-only ] && ! grep -q "^kernel exit 0$" "$O/build-kernel.log"; then grep -m5 "error:" "$O/build-kernel.log" >&2; echo "kernel build failed" >&2; exit 1; fi
if [ "$rc" != 0 ]; then grep -m5 "error:" "$O/build-mtk.log" "$O/build-gpu.log" >&2; echo "mtk module build failed" >&2; exit 1; fi
