#!/usr/bin/env bash
# Copyright (c) 2025 Salvo Giangreco
# SPDX-License-Identifier: GPL-3.0-or-later
#
# extract_fw.sh - orchestrator for firmware extraction (k4_un1ca)
#
# Responsibilities (only these):
#   - parse CLI args / SOURCE_FIRMWARE / TARGET_FIRMWARE
#   - decide skip vs force vs abort per firmware (via .extracted/.downloaded)
#   - locate BL_*.md5 / AP_*.md5 in ODIN_DIR
#   - call the three stages in order: kernel -> OS partitions -> AVB
#   - write .extracted only after all stages validated
#   - cleanup via trap (unmount + rm TMP_DIR) even on failure
#
# Heavy lifting lives in scripts/extract_fw-helper.sh (sourced below):
#   GET_IMAGE_FILE_SYSTEM, HELPER_MOUNT_IMAGE / HELPER_UNMOUNT_TMP,
#   HELPER_UNPACK_ONE_PARTITION, HELPER_GENERATE_FS_CONFIG,
#   STORE_KERNEL_IMAGE_METADATA, STORE_OS_PARTITION_METADATA,
#   HELPER_VALIDATE_*, HELPER_CHECK_TOOLS
#
# The helper is a required sibling file. It is NOT auto-generated with
# placeholder code: if it is missing the script aborts with a clear
# message (see _LOAD_HELPER). Ship both files together.

# [
source "$SRC_DIR/scripts/utils/firmware_utils.sh" || exit 1

FORCE=false

FIRMWARES=()
MODEL=""
CSC=""
LATEST_FIRMWARE=""
DOWNLOADED_FIRMWARE=""
BL_TAR=""
AP_TAR=""

TMP_DIR="$(mktemp -d)"
# TMP_DIR is private to this run. It is used as mount point (helper)
# and as scratch for unpack_bootimg subdirs (helper). Never shared
# between concurrent runs because mktemp -d is unique per invocation.

CLEANUP()
{
    # Unmount first (helper tracks state), then remove scratch.
    # Safe to call twice / when nothing is mounted.
    HELPER_UNMOUNT_TMP 2> /dev/null || true
    rm -rf "$TMP_DIR"
}
trap CLEANUP EXIT INT TERM

# _LOAD_HELPER: source sibling helper, abort if missing (no placeholders).
_LOAD_HELPER()
{
    local HELPER="$SRC_DIR/scripts/extract_fw-helper.sh"
    if [ ! -f "$HELPER" ]; then
        LOGE "Missing required helper: ${HELPER//$SRC_DIR\//}"
        LOGE "Ship scripts/extract_fw.sh together with scripts/extract_fw-helper.sh"
        return 1
    fi
    # shellcheck source=/dev/null
    source "$HELPER" || return 1
    return 0
}
_LOAD_HELPER || exit 1

EXTRACT_AVB_BINARIES()
{
    if FILE_EXISTS_IN_TAR "$BL_TAR" "vbmeta.img" || FILE_EXISTS_IN_TAR "$BL_TAR" "vbmeta.img.lz4"; then
        LOG_STEP_IN "- Extracting AVB binaries"
        mkdir -p "$FW_DIR/${MODEL}_${CSC}/avb" || return 1
        EXTRACT_FILE_FROM_TAR "$BL_TAR" "vbmeta.img" || return 1
        HELPER_VALIDATE_FILE "$FW_DIR/${MODEL}_${CSC}/vbmeta.img" 1 || return 1
        mv -f "$FW_DIR/${MODEL}_${CSC}/vbmeta.img" "$FW_DIR/${MODEL}_${CSC}/avb/vbmeta.img" || return 1
        [ -f "$FW_DIR/${MODEL}_${CSC}/avb/vbmeta_patched.img" ] && rm -f "$FW_DIR/${MODEL}_${CSC}/avb/vbmeta_patched.img"
        LOG "- Creating vbmeta_patched.img..."
        EVAL "cp -a \"$FW_DIR/${MODEL}_${CSC}/avb/vbmeta.img\" \"$FW_DIR/${MODEL}_${CSC}/avb/vbmeta_patched.img\"" || return 1
        # https://android.googlesource.com/platform/system/core/+/refs/tags/android-15.0.0_r1/fastboot/fastboot.cpp#1129
        EVAL "printf \"\x03\" | dd of=\"$FW_DIR/${MODEL}_${CSC}/avb/vbmeta_patched.img\" bs=1 seek=123 count=1 conv=notrunc" || return 1
        HELPER_VALIDATE_FILE "$FW_DIR/${MODEL}_${CSC}/avb/vbmeta_patched.img" 1 || return 1
        LOG_STEP_OUT
    fi
    return 0
}

EXTRACT_KERNEL_BINARIES()
{
    local FILES="boot.img dt.img dtbo.img init_boot.img vendor_boot.img recovery.img"
    local f=""
    LOG_STEP_IN "- Extracting kernel binaries"
    mkdir -p "$FW_DIR/${MODEL}_${CSC}/kernel" || return 1
    for f in $FILES; do
        [ -f "$FW_DIR/${MODEL}_${CSC}/${f}_metadata.txt" ] && rm -f "$FW_DIR/${MODEL}_${CSC}/${f}_metadata.txt"
        EXTRACT_FILE_FROM_TAR "$AP_TAR" "$f" || return 1
        [ -f "$FW_DIR/${MODEL}_${CSC}/$f" ] || continue
        mv -f "$FW_DIR/${MODEL}_${CSC}/$f" "$FW_DIR/${MODEL}_${CSC}/kernel/$f" || return 1
        HELPER_VALIDATE_FILE "$FW_DIR/${MODEL}_${CSC}/kernel/$f" 1 || return 1
        # FIX: pass basename explicitly, helper no longer reads global $f
        STORE_KERNEL_IMAGE_METADATA "$FW_DIR/${MODEL}_${CSC}/kernel/$f" "$f" || return 1
    done
    LOG_STEP_OUT
    return 0
}

EXTRACT_OS_PARTITIONS()
{
    # https://android.googlesource.com/platform/build/+/refs/tags/android-15.0.0_r1/tools/releasetools/common.py#131
    local FILES="system.img vendor.img product.img system_ext.img odm.img vendor_dlkm.img odm_dlkm.img system_dlkm.img"
    local f=""
    local PARTITION=""
    local p=""
    LOG_STEP_IN "- Extracting OS partitions"
    [ -f "$FW_DIR/${MODEL}_${CSC}/os_partitions_metadata.txt" ] && rm -f "$FW_DIR/${MODEL}_${CSC}/os_partitions_metadata.txt"

    if FILE_EXISTS_IN_TAR "$AP_TAR" "super.img" || FILE_EXISTS_IN_TAR "$AP_TAR" "super.img.lz4"; then
        EXTRACT_FILE_FROM_TAR "$AP_TAR" "super.img" || return 1
        HELPER_VALIDATE_FILE "$FW_DIR/${MODEL}_${CSC}/super.img" 1 || return 1
        UNSPARSE_IMAGE "$FW_DIR/${MODEL}_${CSC}/super.img" || return 1
        HELPER_VALIDATE_FILE "$FW_DIR/${MODEL}_${CSC}/super.img" 1 || return 1
        LOG "- Unpacking super.img..."
        STORE_OS_PARTITION_METADATA "$FW_DIR/${MODEL}_${CSC}/super.img" || return 1
        # shellcheck disable=SC2013
        for p in $(grep "partition_list" "$FW_DIR/${MODEL}_${CSC}/os_partitions_metadata.txt" | cut -d "=" -f 2 -s); do
            if grep -q "virtual_ab" "$FW_DIR/${MODEL}_${CSC}/os_partitions_metadata.txt"; then
                # In Virtual A/B devices only the A slot is filled
                EVAL "lpunpack -p \"${p}_a\" \"$FW_DIR/${MODEL}_${CSC}/super.img\" \"$FW_DIR/${MODEL}_${CSC}\"" || return 1
                HELPER_VALIDATE_FILE "$FW_DIR/${MODEL}_${CSC}/${p}_a.img" 1 || return 1
                mv -f "$FW_DIR/${MODEL}_${CSC}/${p}_a.img" "$FW_DIR/${MODEL}_${CSC}/${p}.img" || return 1
            else
                EVAL "lpunpack -p \"${p}\" \"$FW_DIR/${MODEL}_${CSC}/super.img\" \"$FW_DIR/${MODEL}_${CSC}\"" || return 1
                HELPER_VALIDATE_FILE "$FW_DIR/${MODEL}_${CSC}/${p}.img" 1 || return 1
            fi
        done
        rm -f "$FW_DIR/${MODEL}_${CSC}/super.img"
    else
        for f in $FILES; do
            EXTRACT_FILE_FROM_TAR "$AP_TAR" "$f" || return 1
            [ -f "$FW_DIR/${MODEL}_${CSC}/$f" ] || continue
            UNSPARSE_IMAGE "$FW_DIR/${MODEL}_${CSC}/$f" || return 1
            HELPER_VALIDATE_FILE "$FW_DIR/${MODEL}_${CSC}/$f" 1 || return 1
            STORE_OS_PARTITION_METADATA "$FW_DIR/${MODEL}_${CSC}/$f" || return 1
        done
    fi

    for f in $FILES; do
        PARTITION="${f%.img}"
        [ -f "$FW_DIR/${MODEL}_${CSC}/$f" ] || continue
        # Helper does: detect FS -> mount -> cp -a -> fs_config/file_context -> unmount -> validate dir
        HELPER_UNPACK_ONE_PARTITION "$FW_DIR/${MODEL}_${CSC}/$f" "$PARTITION" || return 1
        rm -f "$FW_DIR/${MODEL}_${CSC}/$f"
    done
    LOG_STEP_OUT
    return 0
}

PREPARE_SCRIPT()
{
    local EXTRA_FIRMWARES=()
    local IGNORE_SOURCE=false
    local IGNORE_TARGET=false
    while [ "$#" != 0 ]; do
        if [[ "$1" == "--force" ]] || [[ "$1" == "-f" ]]; then
            FORCE=true
        elif [[ "$1" == "--ignore-source" ]]; then
            IGNORE_SOURCE=true
        elif [[ "$1" == "--ignore-target" ]]; then
            IGNORE_TARGET=true
        elif [[ "$1" == "-"* ]]; then
            LOGE "Unknown option: $1"
            PRINT_USAGE
            exit 1
        else
            EXTRA_FIRMWARES+=("$1")
        fi
        shift
    done
    if ! $IGNORE_SOURCE; then
        _CHECK_NON_EMPTY_PARAM "SOURCE_FIRMWARE" "$SOURCE_FIRMWARE" || exit 1
        FIRMWARES+=("$SOURCE_FIRMWARE")
        IFS=':' read -r -a SOURCE_EXTRA_FIRMWARES <<< "$SOURCE_EXTRA_FIRMWARES"
        if [ "${#SOURCE_EXTRA_FIRMWARES[@]}" -ge 1 ]; then
            FIRMWARES+=("${SOURCE_EXTRA_FIRMWARES[@]}")
        fi
    fi
    if ! $IGNORE_TARGET; then
        _CHECK_NON_EMPTY_PARAM "TARGET_FIRMWARE" "$TARGET_FIRMWARE" || exit 1
        FIRMWARES+=("$TARGET_FIRMWARE")
        IFS=':' read -r -a TARGET_EXTRA_FIRMWARES <<< "$TARGET_EXTRA_FIRMWARES"
        if [ "${#TARGET_EXTRA_FIRMWARES[@]}" -ge 1 ]; then
            FIRMWARES+=("${TARGET_EXTRA_FIRMWARES[@]}")
        fi
    fi
    if [ "${#EXTRA_FIRMWARES[@]}" -ge 1 ]; then
        FIRMWARES+=("${EXTRA_FIRMWARES[@]}")
    fi
}

PRINT_USAGE()
{
    echo "Usage: extract_fw [options] <firmware>" >&2
    echo " --ignore-source : Skip parsing source firmware flags" >&2
    echo " --ignore-target : Skip parsing target firmware flags" >&2
    echo " -f, --force : Force firmware extract" >&2
}
# ]

PREPARE_SCRIPT "$@"
HELPER_CHECK_TOOLS || exit 1

for i in "${FIRMWARES[@]}"; do
    PARSE_FIRMWARE_STRING "$i" || exit 1
    LATEST_FIRMWARE="$(GET_LATEST_FIRMWARE "$MODEL" "$CSC")"
    if [ ! "$LATEST_FIRMWARE" ]; then
        LOGE "Latest available firmware could not be fetched"
        exit 1
    fi
    LOG_STEP_IN "- Processing $MODEL firmware with $CSC CSC"
    LOG "- Downloaded firmware: $(cat "$ODIN_DIR/${MODEL}_${CSC}/.downloaded" 2> /dev/null)"
    LOG "- Extracted firmware: $(cat "$FW_DIR/${MODEL}_${CSC}/.extracted" 2> /dev/null)"
    LOG "- Latest available firmware: $LATEST_FIRMWARE"
    LOG_STEP_IN
    if ! $FORCE; then
        if [ -f "$FW_DIR/${MODEL}_${CSC}/.extracted" ]; then
            if ! COMPARE_SEC_BUILD_VERSION "$(cat "$FW_DIR/${MODEL}_${CSC}/.extracted")" "$LATEST_FIRMWARE"; then
                if [ -f "$ODIN_DIR/${MODEL}_${CSC}/.downloaded" ] && \
                        ! COMPARE_SEC_BUILD_VERSION "$(cat "$FW_DIR/${MODEL}_${CSC}/.extracted")" "$(cat "$ODIN_DIR/${MODEL}_${CSC}/.downloaded")"; then
                    LOG "\033[0;33m! A newer firmware has been downloaded, use --force flag if you want to overwrite it\033[0m"
                else
                    LOG "\033[0;33m! A newer firmware is available for download\033[0m"
                fi
            else
                LOG "\033[0;33m! This firmware has already been extracted\033[0m"
            fi
            LOG_STEP_OUT; LOG_STEP_OUT
            continue
        fi
    fi
    if [ ! -f "$ODIN_DIR/${MODEL}_${CSC}/.downloaded" ]; then
        LOG "\033[0;31m! The firmware has not been downloaded\033[0m"
        exit 1
    fi
    [ -f "$FW_DIR/${MODEL}_${CSC}/.extracted" ] && rm -rf "$FW_DIR/${MODEL}_${CSC}"
    mkdir -p "$FW_DIR/${MODEL}_${CSC}"
    DOWNLOADED_FIRMWARE="$(cat "$ODIN_DIR/${MODEL}_${CSC}/.downloaded")"
    BL_TAR="$(find "$ODIN_DIR/${MODEL}_${CSC}" -name "BL_$(cut -d "/" -f 1 -s <<< "$DOWNLOADED_FIRMWARE")*.md5" | sort -r | head -n 1)"
    AP_TAR="$(find "$ODIN_DIR/${MODEL}_${CSC}" -name "AP_$(cut -d "/" -f 1 -s <<< "$DOWNLOADED_FIRMWARE")*.md5" | sort -r | head -n 1)"
    if [ ! "$BL_TAR" ]; then
        LOG "\033[0;31m! No BL tar found\033[0m"
        exit 1
    elif [ ! "$AP_TAR" ]; then
        LOG "\033[0;31m! No AP tar found\033[0m"
        exit 1
    fi
    EXTRACT_KERNEL_BINARIES || exit 1
    EXTRACT_OS_PARTITIONS || exit 1
    EXTRACT_AVB_BINARIES || exit 1
    echo -n "$DOWNLOADED_FIRMWARE" > "$FW_DIR/${MODEL}_${CSC}/.extracted"
    if [ -n "$GITHUB_ACTIONS" ]; then
        rm -rf "$ODIN_DIR/${MODEL}_${CSC}"
    fi
    LOG_STEP_OUT; LOG_STEP_OUT
done

exit 0

