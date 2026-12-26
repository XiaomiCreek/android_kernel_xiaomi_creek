#!/bin/bash
# build-kernel.sh TOP OBJ: build the kernel and external modules from device/xiaomi/creek-kernel and stage them for the ROM.
set -euo pipefail

TOP=$(cd "$1" && pwd)
mkdir -p "$2"
OBJ=$(cd "$2" && pwd)
K=$TOP/device/xiaomi/creek-kernel
export TC=$K/toolchains/clang-r450784e/bin
export PATH="$TC:$TOP/prebuilts/build-tools/linux-x86/bin:$TOP/prebuilts/kernel-build-tools/linux-x86/bin:$PATH"

J=${KERNEL_JOBS:-$(nproc)}
LOG=$OBJ/logs
ST=$OBJ/stage
mkdir -p "$LOG"

die() { echo "creek-kernel: $*" >&2; exit 1; }
[ -x "$TC/clang" ] || die "no compiler in $TC (run scripts/fetch.sh)"
[ -f "$K/scripts/build.sh" ] || die "no scripts/build.sh in $K"
for t in make bc bison flex perl python3 rsync pahole modprobe; do
    command -v "$t" >/dev/null || die "host tool missing: $t"
done
rm -rf "$ST"

echo "creek-kernel: kernel (log: $LOG/kernel.log)"
"$K/scripts/build.sh" "$K/src/kernel" "$OBJ/out" "$J" > "$LOG/kernel.log" 2>&1 || {
    tail -n 40 "$LOG/kernel.log" >&2
    die "kernel build failed"
}

# External modules build inside their source folder, so copy src/ (excluding kernel and .git)
mkdir -p "$OBJ/src"
rsync -a --delete --exclude=/kernel --exclude=.git "$K/src/" "$OBJ/src/"
ln -sfn "$K/src/kernel" "$OBJ/src/kernel"

NOERR=""
for w in strict-prototypes implicit-enum-enum-cast deprecated-non-prototype enum-compare-conditional \
         unused-but-set-variable unused-but-set-parameter void-pointer-to-enum-cast \
         default-const-init-var-unsafe default-const-init-field-unsafe; do
    echo 'int x;' | "$TC/clang" -Werror -W"$w" -x c -c -o /dev/null - 2>/dev/null && NOERR+=" -Wno-error=$w" || true
done

S=$OBJ/src
KSRC=$K/src/kernel
O=$OBJ/out
I=$S/dataipa/drivers/platform/msm

build_ext() {
    local name="$1" dir="$2"; shift 2
    echo "--- $name ($dir)" >> "$LOG/modules.log"
    [ -d "$dir" ] || { echo "SKIP $name (no $dir)" >> "$LOG/modules.log"; return 0; }
    find -H "$dir" -name '*.ko' -delete
    make -C "$KSRC" O="$O" ARCH=arm64 LLVM=1 LLVM_IAS=1 CROSS_COMPILE=aarch64-linux-gnu- \
        -j"$J" M="$dir" KCFLAGS="-D__ANDROID_COMMON_KERNEL__$NOERR ${INC:-}" "$@" modules \
        >> "$LOG/modules.log" 2>&1 || {
            echo "FAIL $name (see $LOG/modules.log)" >&2
            grep -hE 'error:|ERROR:|undefined!|No rule' "$LOG/modules.log" | tail -10 >&2
            return 1
        }
}

echo "creek-kernel: external modules (log: $LOG/modules.log)"
: > "$LOG/modules.log"

build_ext mmrm "$S/mmrm-driver" MMRM_ROOT="$S/mmrm-driver" CONFIG_MSM_MMRM=m
build_ext securemsm "$S/securemsm-kernel" SSG_MODULE_ROOT="$S/securemsm-kernel" CONFIG_CRYPTO_DEV_QCEDEV=m CONFIG_CRYPTO_DEV_QCRYPTO=m
build_ext wlanplat "$S/wlan-src/platform" WLAN_PLATFORM_ROOT="$S/wlan-src/platform" \
    CONFIG_CNSS_OUT_OF_TREE=y CONFIG_ICNSS2=m CONFIG_ICNSS2_QMI=y CONFIG_CNSS2_QMI=y \
    CONFIG_CNSS_QMI_SVC=m CONFIG_CNSS_PLAT_IPC_QMI_SVC=m CONFIG_CNSS_GENL=m \
    CONFIG_WCNSS_MEM_PRE_ALLOC=m CONFIG_CNSS_UTILS=m
build_ext dataipa "$I"
INC="-fmacro-prefix-map=$S/=../../vendor/qcom/opensource/" \
    build_ext rmnet_core "$S/datarmnet/core" KBUILD_EXTRA_SYMBOLS="$I/Module.symvers"
INC=""
build_ext rmnet_wlan "$S/datarmnet-ext/wlan" CONFIG_RMNET_WLAN=m KBUILD_EXTRA_SYMBOLS="$S/datarmnet/core/Module.symvers"
build_ext video "$S/video-driver" VIDEO_ROOT="$S/video-driver" KBUILD_EXTRA_SYMBOLS="$S/mmrm-driver/Module.symvers"
build_ext audio "$S/audio-kernel" AUDIO_ROOT="$S/audio-kernel" MODNAME=audio UAPI_OUT="$S/audio-kernel"
build_ext camera "$S/camera-kernel" CAMERA_KERNEL_ROOT="$S/camera-kernel" KERNEL_ROOT="$KSRC" MODNAME=camera
for xm in bootinfo hardwareinfo swinfo mi_memory; do
    build_ext "xiaomi_$xm" "$S/xiaomi-modules/$xm" KBUILD_MODPOST_WARN=1
done

if [ -d "$S/wlan-src/qcacld-3.0" ]; then
    A="$O/wlan-alias"; mkdir -p "$A"
    for d in qcacld-3.0 fw-api platform; do
        ln -sfn "$(realpath "$S/wlan-src/$d")" "$A/$d"
    done
    V=vendor/qcom/opensource/wlan
    INC="-fmacro-prefix-map=$S/wlan-src/=../../$V/ -fmacro-prefix-map=$A/=../../../../../../../../$V/" \
    build_ext wlan "$S/wlan-src/qcacld-3.0" WLAN_ROOT="$A/qcacld-3.0/" WLAN_COMMON_ROOT=cmn \
        WLAN_COMMON_INC="$A/qcacld-3.0/cmn" WLAN_FW_API="$A/fw-api" WLAN_PROFILE=default \
        MODNAME=wlan DEVNAME=wlan WLAN_CTRL_NAME=wlan TARGET_BUILD_VARIANT=user \
        BOARD_PLATFORM=bengal CONFIG_QCA_CLD_WLAN=m CONFIG_CNSS_OUT_OF_TREE=y \
        CONFIG_ICNSS2=m CONFIG_ICNSS2_QMI=y CONFIG_CNSS_UTILS=m CONFIG_CNSS_GENL=m \
        CONFIG_WCNSS_MEM_PRE_ALLOC=m KBUILD_EXTRA_SYMBOLS="$S/wlan-src/platform/Module.symvers"
    INC=""
fi

mkdir -p "$ST.tmp"; rm -rf "$ST.tmp"
python3 -I "$K/stage.py" "$OBJ/out" "$OBJ/src" "$K/prebuilts" "$K" "$ST.tmp"
find "$ST.tmp" -name '*.ko' -print0 | xargs -0 -n 40 "$TC/llvm-strip" --strip-debug
for m in $(find "$ST.tmp/system_dlkm" -name '*.ko'); do
    "$OBJ/out/scripts/sign-file" sha1 "$OBJ/out/certs/signing_key.pem" "$OBJ/out/certs/signing_key.x509" "$m"
done
cp "$OBJ/out/arch/arm64/boot/Image" "$ST.tmp/kernel"
mv "$ST.tmp" "$ST"
echo "creek-kernel: done, $(find "$ST" -name '*.ko' | wc -l) modules"
