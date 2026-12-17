#!/usr/bin/env bash
# Copyright (c) 2025 Salvo Giangreco
# SPDX-License-Identifier: GPL-3.0-or-later
#
# extract_fw-helper.sh - worker for scripts/extract_fw.sh
#
# Responsibilities (only these):
#   - detect filesystem of an .img
#   - mount / unmount one partition image safely (with trap-safe cleanup)
#   - copy mounted tree to FW_DIR/<MODEL>_<CSC>/<partition>/
#   - generate + validate fs_config-<partition> / file_context-<partition>
#   - store kernel and OS partition metadata
#   - validate results (never trust exit code alone)
#
# It does NOT parse CLI args, does NOT decide which firmware to process,
# does NOT touch ODIN_DIR / .downloaded / .extracted. That stays in
# scripts/extract_fw.sh (orchestrator).
#
# Expected env / globals set by the caller before sourcing / calling:
#   SRC_DIR, FW_DIR, MODEL, CSC, TMP_DIR (a private mktemp -d per run)
#   Functions from scripts/utils/firmware_utils.sh: LOG, LOGE,
#   LOG_STEP_IN, LOG_STEP_OUT, EVAL, READ_BYTES_AT
#   External tools: fuse.erofs, fusermount3, sudo, mount, umount,
#   lpdump, lpunpack, unpack_bootimg, avbtool, getfattr, stat, find, sort
#
# All functions return non-zero on failure and never call `exit`
# directly, so the orchestrator can clean up (unmount + rm TMP_DIR).

# _HELPER_MOUNTED - 1 if TMP_DIR is currently mounted, else 0
_HELPER_MOUNTED=0
_HELPER_MOUNT_TYPE=""

# ---------------------------------------------------------------------------
# GET_IMAGE_FILE_SYSTEM <image>
# Prints one of: ext4 | f2fs | erofs
# Returns 1 + prints nothing on unknown magic.
# Same offsets/magics as the original script (do not change):
#   ext4  offset 1080 len 2 == ef53
#   f2fs  offset 1024 len 4 == f2f52010
#   erofs offset 1024 len 4 == e0f5e1e2
# ---------------------------------------------------------------------------
GET_IMAGE_FILE_SYSTEM()
{
    local IMAGE="$1"
    if [ ! -f "$IMAGE" ]; then
        LOGE "GET_IMAGE_FILE_SYSTEM: file not found: ${IMAGE//$SRC_DIR\//}"
        return 1
    fi
    if [[ "$(READ_BYTES_AT "$IMAGE" "1080" "2")" == "ef53" ]]; then
        echo "ext4"
        return 0
    elif [[ "$(READ_BYTES_AT "$IMAGE" "1024" "4")" == "f2f52010" ]]; then
        echo "f2fs"
        return 0
    elif [[ "$(READ_BYTES_AT "$IMAGE" "1024" "4")" == "e0f5e1e2" ]]; then
        echo "erofs"
        return 0
    fi
    return 1
}

# ---------------------------------------------------------------------------
# HELPER_UNMOUNT_TMP
# Best-effort unmount of TMP_DIR. Safe to call when nothing is mounted.
# ---------------------------------------------------------------------------
HELPER_UNMOUNT_TMP()
{
    if [ "$_HELPER_MOUNTED" != "1" ]; then
        return 0
    fi
    if [[ "$_HELPER_MOUNT_TYPE" == "erofs" ]]; then
        sudo fusermount3 -u "$TMP_DIR" &> /dev/null || sudo umount "$TMP_DIR" &> /dev/null || true
    else
        sudo umount "$TMP_DIR" &> /dev/null || true
    fi
    _HELPER_MOUNTED=0
    _HELPER_MOUNT_TYPE=""
    return 0
}

# ---------------------------------------------------------------------------
# HELPER_MOUNT_IMAGE <image> <fs_type>
# Mounts image read-only on TMP_DIR. Sets _HELPER_MOUNTED=1 on success.
# erofs uses sudo fuse.erofs. f2fs/ext4 use sudo mount -o ro,loop.
# All find/stat/getfattr/cp run as sudo (root) so 751 dirs like vendor/bin are listed.
# ---------------------------------------------------------------------------
HELPER_MOUNT_IMAGE()
{
    local IMAGE="$1"
    local FS_TYPE="$2"
    HELPER_UNMOUNT_TMP
    case "$FS_TYPE" in
        erofs)
            EVAL "sudo env \"PATH=$PATH\" fuse.erofs \"$IMAGE\" \"$TMP_DIR\"" || return 1
            ;;
        f2fs)
            EVAL "sudo mount -t f2fs -o ro,loop \"$IMAGE\" \"$TMP_DIR\"" || return 1
            ;;
        ext4)
            EVAL "sudo mount -t ext4 -o ro,loop \"$IMAGE\" \"$TMP_DIR\"" || return 1
            ;;
        *)
            LOGE "HELPER_MOUNT_IMAGE: unsupported filesystem: $FS_TYPE"
            return 1
            ;;
    esac
    _HELPER_MOUNTED=1
    _HELPER_MOUNT_TYPE="$FS_TYPE"
    return 0
}

# ---------------------------------------------------------------------------
# HELPER_VALIDATE_FILE <path> [min_bytes]
# Fails if file is missing or smaller than min_bytes (default 1).
# This is the "do not trust exit code alone" check.
# ---------------------------------------------------------------------------
HELPER_VALIDATE_FILE()
{
    local FILE="$1"
    local MIN_BYTES="${2:-1}"
    local SIZE
    if [ ! -f "$FILE" ]; then
        LOGE "Validation failed: missing file: ${FILE//$SRC_DIR\//}"
        return 1
    fi
    SIZE="$(wc -c < "$FILE" | tr -d ' ')"
    if [ "${SIZE:-0}" -lt "$MIN_BYTES" ]; then
        LOGE "Validation failed: file too small (${SIZE} bytes < ${MIN_BYTES}): ${FILE//$SRC_DIR\//}"
        return 1
    fi
    return 0
}

# ---------------------------------------------------------------------------
# HELPER_VALIDATE_DIR_NOT_EMPTY <dir>
# ---------------------------------------------------------------------------
HELPER_VALIDATE_DIR_NOT_EMPTY()
{
    local DIR="$1"
    if [ ! -d "$DIR" ]; then
        LOGE "Validation failed: missing dir: ${DIR//$SRC_DIR\//}"
        return 1
    fi
    if [ -z "$(find "$DIR" -mindepth 1 -print -quit 2> /dev/null)" ]; then
        LOGE "Validation failed: empty dir: ${DIR//$SRC_DIR\//}"
        return 1
    fi
    return 0
}

# ---------------------------------------------------------------------------
# HELPER_GENERATE_FS_CONFIG <partition> <mount_point> <out_dir>
# Generates fs_config-<partition> and file_context-<partition> in <out_dir>
# from the *mounted* tree. Uses -print0 / xargs -0 so paths with spaces
# do not break (original used plain `find | xargs`).
# Keeps original semantics:
#   fs_config lines: "<path> <uid> <gid> <mode> capabilities=0x0"
#   file_context lines: "<path> <selinux-context>"
#   system-as-root rewrite when partition==system and system/system exists
#   escaping of . + [ ] * in file_context
#   run-as / simpleperf_app_runner capability fixup 0x0 -> 0xc0 in
#   fs_config-system (kept, same known-files TODO as original)
# Returns 1 if either output is missing/empty.
# ---------------------------------------------------------------------------
HELPER_GENERATE_FS_CONFIG()
{
    local PARTITION="$1"
    local MNT="$2"
    local OUT_DIR="$3"
    local FS_CONFIG="$OUT_DIR/fs_config-$PARTITION"
    local FILE_CONTEXT="$OUT_DIR/file_context-$PARTITION"

    LOG "- Generating fs_config/file_context for $PARTITION..."

    # FIX: xargs -P N com N processos escrevendo no mesmo > arquivo
    # intercala/trunca a saida. Em fs_config-vendor isso sumiu com
    # vendor/bin/* inteiro (storkd incluido). Geracao sequencial.
    local FS_TMP="$FS_CONFIG.tmp"
    local CTX_TMP="$FILE_CONTEXT.tmp"
    local F="" CTX=""
    local EXPECTED=0 ACTUAL=0 CTX_ACTUAL=0
    : > "$FS_TMP" || return 1
    : > "$CTX_TMP" || return 1
    while IFS= read -r -d "" F; do
        sudo stat -c "%n %u %g %a capabilities=0x0" "$F" >> "$FS_TMP" || return 1
        CTX="$(sudo getfattr -n security.selinux --only-values -h --absolute-names "$F" 2>/dev/null || true)"
        printf '%s %s\n' "$F" "$CTX" >> "$CTX_TMP" || return 1
    done < <(sudo find "$MNT" -print0)
    mv -f "$FS_TMP" "$FS_CONFIG" || return 1
    mv -f "$CTX_TMP" "$FILE_CONTEXT" || return 1

    sort -o "$FS_CONFIG" "$FS_CONFIG" || return 1
    sort -o "$FILE_CONTEXT" "$FILE_CONTEXT" || return 1

    # FIX: nunca confiar so no exit code. Contar arquivos reais vs linhas.
    EXPECTED="$(sudo find "$MNT" | wc -l | tr -d ' ')"
    ACTUAL="$(wc -l < "$FS_CONFIG" | tr -d ' ')"
    CTX_ACTUAL="$(wc -l < "$FILE_CONTEXT" | tr -d ' ')"
    if [ "$ACTUAL" -ne "$EXPECTED" ] || [ "$CTX_ACTUAL" -ne "$EXPECTED" ]; then
        LOGE "HELPER_GENERATE_FS_CONFIG: count mismatch $PARTITION: found=$EXPECTED fs_config=$ACTUAL file_context=$CTX_ACTUAL"
        return 1
    fi

    # https://source.android.com/docs/core/architecture/partitions/system-as-root
    if [[ "$PARTITION" == "system" ]] && [ -d "$OUT_DIR/system/system" ]; then
        sed -i -e "s|$MNT |/ |g" -e "s|$MNT||g" "$FILE_CONTEXT"
        sed -i -e "s|$MNT | |g" -e "s|$MNT/||g" "$FS_CONFIG"
    else
        sed -i "s|$MNT|/$PARTITION|g" "$FILE_CONTEXT"
        sed -i -e "s|$MNT | |g" -e "s|$MNT|$PARTITION|g" "$FS_CONFIG"
    fi
    sed -i -e "s|\.|\\\.|g" -e "s|\+|\\\+|g" -e "s|\[|\\\[|g" \
        -e "s|\]|\\\]|g" -e "s|\*|\\\*|g" "$FILE_CONTEXT"

    # TODO a way to determine file capabilities has yet to be found, for now let's set it for the only known files
    if [ -f "$OUT_DIR/fs_config-system" ]; then
        if grep -q "run-as" "$OUT_DIR/fs_config-system"; then
            sed -i "$(sed -n "/run-as/=" "$OUT_DIR/fs_config-system" | head -n 1) s/0x0/0xc0/g" "$OUT_DIR/fs_config-system"
        fi
        if grep -q "simpleperf_app_runner" "$OUT_DIR/fs_config-system"; then
            sed -i "$(sed -n "/simpleperf_app_runner/=" "$OUT_DIR/fs_config-system" | head -n 1) s/0x0/0xc0/g" "$OUT_DIR/fs_config-system"
        fi
    fi

    HELPER_VALIDATE_FILE "$FS_CONFIG" 1 || return 1
    HELPER_VALIDATE_FILE "$FILE_CONTEXT" 1 || return 1
    return 0
}

# ---------------------------------------------------------------------------
# HELPER_UNPACK_ONE_PARTITION <image_path> <partition>
# Mounts <image>, copies tree to FW_DIR/<MODEL>_<CSC>/<partition>/,
# generates fs_config/file_context, unmounts, validates.
# image_path is FW_DIR/<MODEL>_<CSC>/<partition>.img (caller removes it
# after success, same as original).
# ---------------------------------------------------------------------------
HELPER_UNPACK_ONE_PARTITION()
{
    local IMAGE="$1"
    local PARTITION="$2"
    local DEST="$FW_DIR/${MODEL}_${CSC}/$PARTITION"
    local FS_TYPE=""

    LOG "- Unpacking $(basename "$IMAGE")..."
    if [ -e "$DEST" ]; then
        sudo rm -rf -- "$DEST" || return 1
    fi
    mkdir -p "$DEST" || return 1
    # DEST must be owned by the user, otherwise plain cp (erofs/FUSE) fails
    # with Permissao negada on DEST even if the mount itself is readable.
    sudo chown -hR "$(whoami):$(whoami)" "$DEST" || return 1

    FS_TYPE="$(GET_IMAGE_FILE_SYSTEM "$IMAGE")" || {
        LOGE "Unsupported filesystem for $PARTITION (image: $(basename "$IMAGE"))"
        return 1
    }

    HELPER_MOUNT_IMAGE "$IMAGE" "$FS_TYPE" || {
        HELPER_UNMOUNT_TMP
        return 1
    }

    # All mounts are sudo (root-owned). All cp run as sudo so 751 dirs
    # like vendor/bin are copied. DEST is chowned back to the user after.
    if [[ "$FS_TYPE" == "erofs" ]]; then
        EVAL "sudo cp -a -T \"$TMP_DIR\" \"$DEST\"" || {
            HELPER_UNMOUNT_TMP
            return 1
        }
        sudo chown -hR "$(whoami):$(whoami)" "$DEST" || {
            HELPER_UNMOUNT_TMP
            return 1
        }
    else
        EVAL "sudo cp -a -T \"$TMP_DIR\" \"$DEST\"" || {
            HELPER_UNMOUNT_TMP
            return 1
        }
        sudo chown -hR "$(whoami):$(whoami)" "$DEST" || {
            HELPER_UNMOUNT_TMP
            return 1
        }
    fi

    [ -d "$DEST/lost+found" ] && rm -rf -- "$DEST/lost+found"

    HELPER_GENERATE_FS_CONFIG "$PARTITION" "$TMP_DIR" "$FW_DIR/${MODEL}_${CSC}" || {
        HELPER_UNMOUNT_TMP
        return 1
    }

    HELPER_UNMOUNT_TMP
    HELPER_VALIDATE_DIR_NOT_EMPTY "$DEST" || return 1
    return 0
}

# ---------------------------------------------------------------------------
# STORE_KERNEL_IMAGE_METADATA <file> <basename>
# FIX vs original: original used global $f (caller loop var) inside the
# function, which breaks if called from any other context. Now takes
# the basename explicitly as $2.
# Writes to FW_DIR/<MODEL>_<CSC>/<basename>_metadata.txt
# Uses a private subdir under TMP_DIR for unpack_bootimg output so it
# never clobbers the mount point.
# ---------------------------------------------------------------------------
STORE_KERNEL_IMAGE_METADATA()
{
    local FILE="$1"
    local BASENAME="${2:-$(basename "$FILE")}"
    local META="$FW_DIR/${MODEL}_${CSC}/${BASENAME}_metadata.txt"
    local BOOTINFO_DIR=""

    if [ ! -f "$FILE" ]; then
        LOGE "File not found: ${FILE//$SRC_DIR\//}"
        return 1
    fi
    : > "$META" || return 1

    if avbtool info_image --image "$FILE" &> /dev/null; then
        echo "partition_size=$(wc -c < "$FILE" | tr -d ' ')" >> "$META"
    fi

    if [[ "$BASENAME" == *"boot.img" ]] || [[ "$BASENAME" == "recovery.img" ]]; then
        local INFO=""
        BOOTINFO_DIR="$(mktemp -d "$TMP_DIR/bootinfo.XXXXXX")" || return 1
        INFO="$(unpack_bootimg --boot_img "$FILE" --out "$BOOTINFO_DIR" 2>&1)" || {
            EVAL "unpack_bootimg --boot_img \"$FILE\" --out \"$BOOTINFO_DIR\""
            rm -rf "$BOOTINFO_DIR"
            return 1
        }
        rm -rf "$BOOTINFO_DIR"

        while IFS= read -r l; do
            if [[ "$l" == *"command line args"* ]]; then
                { echo -n "cmdline="; cut -d ":" -f 2- <<< "$l" | awk '{$1=$1;print}'; } >> "$META"
            elif [[ "$l" == *"dtb address"* ]]; then
                { echo -n "dtb_offset="; tr -d " " <<< "$l" | cut -d ":" -f 2-; } >> "$META"
            elif [[ "$l" == *"header version"* ]]; then
                { echo -n "header_version="; tr -d " " <<< "$l" | cut -d ":" -f 2-; } >> "$META"
            elif [[ "$l" == *"kernel load address"* ]]; then
                { echo -n "kernel_offset="; tr -d " " <<< "$l" | cut -d ":" -f 2-; } >> "$META"
            elif [[ "$l" == *"kernel tags load address"* ]]; then
                { echo -n "tags_offset="; tr -d " " <<< "$l" | cut -d ":" -f 2-; } >> "$META"
            elif [[ "$l" == *"os patch level"* ]]; then
                { echo -n "os_patch_level="; tr -d " " <<< "$l" | cut -d ":" -f 2-; } >> "$META"
            elif [[ "$l" == *"os version"* ]]; then
                { echo -n "os_version="; tr -d " " <<< "$l" | cut -d ":" -f 2-; } >> "$META"
            elif [[ "$l" == *"page size"* ]]; then
                { echo -n "pagesize="; tr -d " " <<< "$l" | cut -d ":" -f 2-; } >> "$META"
            elif [[ "$l" == *"product name"* ]]; then
                { echo -n "board="; tr -d " " <<< "$l" | cut -d ":" -f 2-; } >> "$META"
            elif [[ "$l" == *"ramdisk load address"* ]]; then
                { echo -n "ramdisk_offset="; tr -d " " <<< "$l" | cut -d ":" -f 2-; } >> "$META"
            fi
        done <<< "$INFO"
    fi
    HELPER_VALIDATE_FILE "$META" 0 || return 1
    return 0
}

# ---------------------------------------------------------------------------
# STORE_OS_PARTITION_METADATA <file>
# Same output as original: super.img -> os_partitions_metadata.txt with
# use_dynamic_partitions / virtual_ab / super_partition_* ;
# single .img -> "<name>_size=<bytes>" appended.
# ---------------------------------------------------------------------------
STORE_OS_PARTITION_METADATA()
{
    local FILE="$1"
    if [ ! -f "$FILE" ]; then
        LOGE "File not found: ${FILE//$SRC_DIR\//}"
        return 1
    fi
    local PARTITION_SIZE
    PARTITION_SIZE="$(wc -c < "$FILE" | tr -d ' ')"
    if [[ "$FILE" == *"super.img" ]]; then
        local LPDUMP=""
        LPDUMP="$(lpdump "$FILE" 2>&1)" || {
            EVAL "lpdump \"$FILE\""
            return 1
        }
        local GROUP_NAME
        GROUP_NAME="$(grep -F "Group: " <<< "$LPDUMP" | tr -d " " | cut -d ":" -f 2 | sed -e "s/_a$//" -e "s/_b$//" | sort -u)"
        {
            echo "use_dynamic_partitions=true"
            if grep -q -w "virtual_ab_device" <<< "$LPDUMP"; then
                echo "virtual_ab=true"
            fi
            echo "super_partition_size=$PARTITION_SIZE"
            echo "super_partition_group=$GROUP_NAME"
            echo -n "super_${GROUP_NAME}_group_size="
            grep -F "Maximum size: " <<< "$LPDUMP" | tr -d " " | cut -d ":" -f 2 | sed "s/bytes//" | sort -n -r | head -n 1
            echo -n "super_${GROUP_NAME}_partition_list="
            grep -F "Name: " <<< "$LPDUMP" | tr -d " " | cut -d ":" -f 2 | sed -e "s/_a$//" -e "s/_b$//" -e "/default/d" -e "/$GROUP_NAME/d" | awk '!visited[$0]++' | tr "\n" " " | xargs
        } > "$FW_DIR/${MODEL}_${CSC}/os_partitions_metadata.txt"
    else
        echo "$(basename "${FILE%.img}")_size=$PARTITION_SIZE" >> "$FW_DIR/${MODEL}_${CSC}/os_partitions_metadata.txt"
    fi
    HELPER_VALIDATE_FILE "$FW_DIR/${MODEL}_${CSC}/os_partitions_metadata.txt" 1 || return 1
    return 0
}

# ---------------------------------------------------------------------------
# HELPER_CHECK_TOOLS
# Fails early with a clear message if a required external tool is missing,
# instead of failing halfway through a mount / lpunpack.
# ---------------------------------------------------------------------------
HELPER_CHECK_TOOLS()
{
    local MISSING=()
    local t=""
    for t in lpdump lpunpack unpack_bootimg avbtool fuse.erofs fusermount3 getfattr; do
        command -v "$t" &> /dev/null || MISSING+=("$t")
    done
    if [ "${#MISSING[@]}" -gt 0 ]; then
        LOGE "Missing required tools: ${MISSING[*]}"
        return 1
    fi
    return 0
}
