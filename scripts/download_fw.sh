#!/usr/bin/env bash
# Copyright (c) 2025 Salvo Giangreco
# SPDX-License-Identifier: GPL-3.0-or-later

# [
source "$SRC_DIR/scripts/utils/firmware_utils.sh" || exit 1

# Load Cargo environment if available
[ -f "$HOME/.cargo/env" ] && source "$HOME/.cargo/env"

# Check samloader-rs
if ! command -v samloader >/dev/null 2>&1; then
    LOGE "samloader-rs is not installed or is not in PATH"
    exit 1
fi

FORCE=false

FIRMWARES=()
MODEL=""
CSC=""
TAC=""
LATEST_FIRMWARE=""
ZIP_FILE=""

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
    echo "Usage: download_fw [options] <firmware>" >&2
    echo " --ignore-source : Skip parsing source firmware flags" >&2
    echo " --ignore-target : Skip parsing target firmware flags" >&2
    echo " -f, --force : Force firmware download" >&2
}

# Parse MODEL/REGION/TAC
PARSE_FIRMWARE()
{
    local FIRMWARE="$1"
    local EXTRA=""

    IFS='/' read -r MODEL CSC TAC EXTRA <<< "$FIRMWARE"

    if [ -z "$MODEL" ] || [ -z "$CSC" ] || [ -z "$TAC" ] || [ -n "$EXTRA" ]; then
        LOGE "Invalid firmware format: $FIRMWARE"
        LOGE "Expected: MODEL/REGION/TAC"
        return 1
    fi

    if [[ ! "$TAC" =~ ^[0-9]+$ ]]; then
        LOGE "Invalid TAC: $TAC"
        return 1
    fi

    return 0
}

VERIFY_ODIN_PACKAGES()
{
    local FILE_NAME
    local LENGTH
    local STORED_HASH
    local CALCULATED_HASH

    while IFS= read -r f; do
        FILE_NAME="$(basename "$f")"
        LOG_STEP_IN "- Verifying $FILE_NAME..."

        FILE_NAME="${FILE_NAME%.md5}"

        # Samsung stores the output of md5sum at the end of the file
        LENGTH="32"
        LENGTH="$((LENGTH + 2))"
        LENGTH="$((LENGTH + ${#FILE_NAME}))"
        LENGTH="$((LENGTH + 1))"

        STORED_HASH="$(tail -c "$LENGTH" "$f" | cut -d " " -f 1 -s)"

        if [ ! "$STORED_HASH" ] || [[ "${#STORED_HASH}" != "32" ]]; then
            LOG "\033[0;31m! Expected hash could not be parsed\033[0m"
            exit 1
        fi

        CALCULATED_HASH="$(head -c-$LENGTH "$f" | md5sum | cut -d " " -f 1 -s)"

        if [[ "$STORED_HASH" != "$CALCULATED_HASH" ]]; then
            LOG "\033[0;31m! File is damaged\033[0m"
            exit 1
        fi

        LOG_STEP_OUT
    done < <(find "$ODIN_DIR/${MODEL}_${CSC}" -type f -name "*.md5")
}
# ]

PREPARE_SCRIPT "$@"

for i in "${FIRMWARES[@]}"; do
    PARSE_FIRMWARE "$i" || exit 1

    LATEST_FIRMWARE="$(
        samloader check-update \
            --model "$MODEL" \
            --region "$CSC" 2>/dev/null
    )"

    if [ -z "$LATEST_FIRMWARE" ]; then
        LOGE "Latest available firmware could not be fetched for $MODEL/$CSC"
        exit 1
    fi

    LOG_STEP_IN "- Processing $MODEL firmware with $CSC CSC"
    LOG "- TAC: $TAC"
    LOG "- Downloaded firmware: $(cat "$ODIN_DIR/${MODEL}_${CSC}/.downloaded" 2>/dev/null)"
    LOG "- Extracted firmware: $(cat "$FW_DIR/${MODEL}_${CSC}/.extracted" 2>/dev/null)"
    LOG "- Latest available firmware: $LATEST_FIRMWARE"

    LOG_STEP_IN

    if ! $FORCE; then
        # Skip if firmware has been extracted and is equal/newer than FUS
        if [ -f "$FW_DIR/${MODEL}_${CSC}/.extracted" ]; then
            if COMPARE_SEC_BUILD_VERSION "$(cat "$FW_DIR/${MODEL}_${CSC}/.extracted")" "$LATEST_FIRMWARE"; then
                LOG "\033[0;33m! This firmware has already been extracted, skipping\033[0m"
                LOG_STEP_OUT
                LOG_STEP_OUT
                continue
            fi
        fi

        # Skip if firmware has already been downloaded
        if [ -f "$ODIN_DIR/${MODEL}_${CSC}/.downloaded" ]; then
            if ! COMPARE_SEC_BUILD_VERSION "$(cat "$ODIN_DIR/${MODEL}_${CSC}/.downloaded")" "$LATEST_FIRMWARE"; then
                LOG "\033[0;33m! A newer firmware is available for download, use --force to overwrite it\033[0m"
            else
                LOG "\033[0;33m! This firmware has already been downloaded\033[0m"
            fi

            LOG_STEP_OUT
            LOG_STEP_OUT
            continue
        fi
    fi

    LOG "- Downloading firmware..."

    # Remove previous/incomplete download
    rm -rf "$ODIN_DIR/${MODEL}_${CSC}"
    mkdir -p "$ODIN_DIR/${MODEL}_${CSC}" || exit 1

    # samloader-rs downloads and decrypts the firmware automatically
    samloader download \
        --model "$MODEL" \
        --region "$CSC" \
        --out-dir "$ODIN_DIR/${MODEL}_${CSC}" \
        || {
            LOGE "Firmware download failed"
            exit 1
        }

    ZIP_FILE="$(find "$ODIN_DIR/${MODEL}_${CSC}" -maxdepth 1 -type f -name "*.zip" | sort -r | head -n 1)"

    if [ -z "$ZIP_FILE" ] || [ ! -f "$ZIP_FILE" ]; then
        LOGE "Downloaded firmware ZIP could not be found"
        exit 1
    fi

    LOG "- Extracting $(basename "$ZIP_FILE")..."

    EVAL "unzip -o \"$ZIP_FILE\" -d \"$ODIN_DIR/${MODEL}_${CSC}\" && rm -f \"$ZIP_FILE\"" || exit 1

    VERIFY_ODIN_PACKAGES

    echo -n "$LATEST_FIRMWARE" > "$ODIN_DIR/${MODEL}_${CSC}/.downloaded"

    LOG_STEP_OUT
    LOG_STEP_OUT
done

exit 0
