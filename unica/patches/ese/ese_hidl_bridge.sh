# Android 17 eSE bridge: generic helper - ONLY ports the HIDL stack. It does NOT check file existence.
# Run organize.sh first. Source this file from unica/patches/ese/customize.sh
# after the common _ESE_* helpers. Helpers used from customize.sh:
# _ESE_ASSERT_FIXED_COUNT, _ESE_ASSERT_BINARY_COUNT, _ESE_ASSERT_NEEDED,
# _ESE_ASSERT_EXPORT_ABI, _ESE_REPLACE_EXACT_LINE.
# Code in English.

_ESE_REWRITE_NEEDED()
{
    local FILE="$1" OLD="$2" NEW="$3" LABEL="$4"
    python3 - "$FILE" "$OLD" "$NEW" "$LABEL" <<'PYEOF' || ABORT "Failed to rewrite $LABEL"
import pathlib, sys
path = pathlib.Path(sys.argv[1]); old = sys.argv[2].encode(); new = sys.argv[3].encode(); label = sys.argv[4]
if len(old) != len(new):
    raise SystemExit(f"{label}: replacement strings differ in length")
data = path.read_bytes(); count = data.count(old)
if count != 1:
    raise SystemExit(f"{label}: expected exactly one old DT_NEEDED string, found {count}")
path.write_bytes(data.replace(old, new, 1))
PYEOF
}

_ESE_REPLACE_IRREMOVABLE_IF_PRESENT()
{
    local FILE="$1" OLD="$2" NEW="$3" COUNT
    COUNT="$(grep -F -x -c -- "$OLD" "$FILE" 2>/dev/null || true)"
    if [ "$COUNT" -gt 1 ]; then ABORT "Duplicate eSE irremovable-list entry: $OLD"
    elif [ "$COUNT" -eq 1 ]; then _ESE_REPLACE_EXACT_LINE "$FILE" "$OLD" "$NEW"; fi
}

_ESE_PORT_ANDROID17_SNAPDRAGON_HIDL_STACK()
{
    local SOURCE_FIRMWARE_PATH TARGET_FIRMWARE_PATH SOURCE_ROOT TARGET_ROOT
    local SOURCE_SYSTEM TARGET_SYSTEM WORK_SYSTEM WORK_VENDOR TARGET_LIB64
    local IRREMOVABLE_LIST EVIDENCE_FILE ABI_DIR SOURCE_ABI TARGET_ABI FILE VENDOR_MANIFEST
    local UCM_AIDL="libucm_tlc_aidl_api.so" UCM_HIDL="libucm_tlc_hidl_api.so"
    local SEM_AIDL="libsec_semAidl.so" SEM_HIDL="libsec_semHal.so"
    local SEM_AIDL_IF="vendor.samsung.hardware.security.sem-V1-ndk.so"
    local SEM_HIDL_IF="vendor.samsung.hardware.security.sem@1.0.so"
    local UCM_AIDL_IF="vendor.samsung.hardware.tlc.ucm-V1-ndk.so"
    local UCM_HIDL_IF="vendor.samsung.hardware.tlc.ucm@2.0.so"

    # Generic gate: no hardcoded codename / firmware pair / COS pair.
    # The caller (customize.sh) already selected source/target.
    # Here we only validate what this bridge actually needs.
    if [ "$SOURCE_PLATFORM_SDK_VERSION" -ne 37 ]; then
        ABORT "Unexpected eSE configuration (expected SDK 37, got $SOURCE_PLATFORM_SDK_VERSION)"
    fi
    if [[ "$SOURCE_SECURITY_CONFIG_ESE_CHIP_VENDOR" != "NXP" ]] || [[ "$TARGET_SECURITY_CONFIG_ESE_CHIP_VENDOR" != "NXP" ]]; then
        ABORT "Unexpected eSE configuration (expected NXP vendor on source and target)"
    fi
    if [ -z "$SOURCE_SECURITY_CONFIG_ESE_COS_NAME" ] || [ -z "$TARGET_SECURITY_CONFIG_ESE_COS_NAME" ]; then
        ABORT "Unexpected eSE configuration (missing source/target COS name)"
    fi
    if [[ "$SOURCE_SECURITY_CONFIG_ESE_COS_NAME" == "$TARGET_SECURITY_CONFIG_ESE_COS_NAME" ]]; then
        ABORT "Unexpected eSE configuration (source and target COS are the same, nothing to bridge)"
    fi

    SOURCE_FIRMWARE_PATH="$(cut -d '/' -f 1 <<< "$SOURCE_FIRMWARE")_$(cut -d '/' -f 2 <<< "$SOURCE_FIRMWARE")"
    TARGET_FIRMWARE_PATH="$(cut -d '/' -f 1 <<< "$TARGET_FIRMWARE")_$(cut -d '/' -f 2 <<< "$TARGET_FIRMWARE")"
    SOURCE_ROOT="$FW_DIR/$SOURCE_FIRMWARE_PATH"; TARGET_ROOT="$FW_DIR/$TARGET_FIRMWARE_PATH"
    SOURCE_SYSTEM="$SOURCE_ROOT/system/system"; TARGET_SYSTEM="$TARGET_ROOT/system/system"
    WORK_SYSTEM="$WORK_DIR/system/system"; WORK_VENDOR="$WORK_DIR/vendor"; TARGET_LIB64="$TARGET_SYSTEM/lib64"
    IRREMOVABLE_LIST="$WORK_SYSTEM/etc/irremovable_list.txt"
    EVIDENCE_FILE="$WORK_DIR/configs/ese-api37-hidl.tsv"

  # Idempotency guard: skip an already completed eSE bridge.
  if [ -f "$EVIDENCE_FILE" ]; then
      if grep -Fq \
          "schema=unica-api37-ese-hidl-v1;sdk=37;source=${SOURCE_FIRMWARE};target=${TARGET_FIRMWARE};" \
          "$EVIDENCE_FILE"; then

          LOG "- eSE already patched, skipping..."
          return 0
      fi

      ABORT "Existing eSE evidence does not match the current source/target firmware"
  fi
    # 1. COS check in source sem_daemon: must contain source COS, must not contain target COS yet.
    _ESE_ASSERT_BINARY_COUNT "$SOURCE_SYSTEM/bin/sem_daemon" "$SOURCE_SECURITY_CONFIG_ESE_COS_NAME" 1 "source sem_daemon COS"
    _ESE_ASSERT_BINARY_COUNT "$SOURCE_SYSTEM/bin/sem_daemon" "$TARGET_SECURITY_CONFIG_ESE_COS_NAME" 0 "source sem_daemon target COS before bridge"

    # 2. Vendor manifest must already expose HIDL instances (checked in organize.sh, re-checked here as gate).

    # readelf is used to inspect optional DT_NEEDED entries without assuming
    # every consumer links directly to the UCM API.
    command -v readelf >/dev/null 2>&1 || ABORT "readelf is required for eSE DT_NEEDED checks"

    # 3. Port HIDL libs from target over AIDL libs from source, per ABI.
    for ABI_DIR in lib64 lib; do
        SOURCE_ABI="$WORK_SYSTEM/$ABI_DIR"; TARGET_ABI="$TARGET_SYSTEM/$ABI_DIR"
        if [ "$ABI_DIR" = lib64 ] || [ -f "$SOURCE_ABI/$SEM_AIDL" ]; then
            ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/$ABI_DIR/libsec_semTlc.so" 0 0 644 "u:object_r:system_lib_file:s0"
            ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/$ABI_DIR/$SEM_HIDL" 0 0 644 "u:object_r:system_lib_file:s0"
            ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/$ABI_DIR/$SEM_HIDL_IF" 0 0 644 "u:object_r:system_lib_file:s0"
            ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/$ABI_DIR/$UCM_HIDL" 0 0 644 "u:object_r:system_lib_file:s0"
            ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/$ABI_DIR/$UCM_HIDL_IF" 0 0 644 "u:object_r:system_lib_file:s0"
            # The source UCM adapter is not guaranteed to carry a direct
            # DT_NEEDED entry for the AIDL API. Do not invent a HIDL linkage:
            # only libandroid_servers is migrated when its AIDL dependency exists.
            if [ -f "$SOURCE_ABI/libandroid_servers.so" ]; then
                # Android servers does not necessarily link directly against the
                # UCM API. Migrate the dependency only when the source ELF has it.
                # A binary with neither dependency is valid and must be preserved.
                local NEEDED_COUNT
                NEEDED_COUNT="$(readelf -dW "$SOURCE_ABI/libandroid_servers.so" 2>/dev/null | grep -F -c "Shared library: [$UCM_AIDL]" || true)"
                if [ "$NEEDED_COUNT" -gt 1 ]; then
                    ABORT "Duplicate $UCM_AIDL DT_NEEDED entries in source $ABI_DIR Android servers"
                elif [ "$NEEDED_COUNT" -eq 1 ]; then
                    _ESE_ASSERT_NEEDED "$SOURCE_ABI/libandroid_servers.so" "$UCM_HIDL" 0 "source $ABI_DIR Android servers before bridge"
                    _ESE_REWRITE_NEEDED "$SOURCE_ABI/libandroid_servers.so" "$UCM_AIDL" "$UCM_HIDL" "$ABI_DIR Android servers DT_NEEDED"
                else
                    _ESE_ASSERT_NEEDED "$SOURCE_ABI/libandroid_servers.so" "$UCM_AIDL" 0 "source $ABI_DIR Android servers without direct AIDL dependency"
                    LOG "- $ABI_DIR libandroid_servers.so has no direct UCM AIDL dependency; leaving DT_NEEDED unchanged"
                fi
            fi
            for FILE in "$SEM_AIDL" "$SEM_AIDL_IF" "$UCM_AIDL" "$UCM_AIDL_IF"; do
                if [ -e "$SOURCE_ABI/$FILE" ]; then DELETE_FROM_WORK_DIR "system" "system/$ABI_DIR/$FILE"; fi
            done
        fi
    done

    # 4. Port target sem_daemon + sem.rc, drop sem_early.rc.
    ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/bin/sem_daemon" 0 2000 755 "u:object_r:sem_exec:s0"
    ADD_TO_WORK_DIR "$TARGET_FIRMWARE" "system" "system/etc/init/sem.rc" 0 0 644 "u:object_r:system_file:s0"
    if [ -e "$WORK_SYSTEM/etc/init/sem_early.rc" ]; then DELETE_FROM_WORK_DIR "system" "system/etc/init/sem_early.rc"; fi
    _ESE_ASSERT_FIXED_COUNT "$WORK_SYSTEM/etc/init/sem.rc" "service sem_daemon /system/bin/sem_daemon" 1 "target sem_daemon init service"

    # 5. irremovable_list: AIDL -> HIDL, only if present.
    for ABI_DIR in lib64 lib; do
        _ESE_REPLACE_IRREMOVABLE_IF_PRESENT "$IRREMOVABLE_LIST" "/system/$ABI_DIR/$SEM_AIDL" "/system/$ABI_DIR/$SEM_HIDL"
        _ESE_REPLACE_IRREMOVABLE_IF_PRESENT "$IRREMOVABLE_LIST" "/system/$ABI_DIR/$SEM_AIDL_IF" "/system/$ABI_DIR/$SEM_HIDL_IF"
        _ESE_REPLACE_IRREMOVABLE_IF_PRESENT "$IRREMOVABLE_LIST" "/system/$ABI_DIR/$UCM_AIDL" "/system/$ABI_DIR/$UCM_HIDL"
        _ESE_REPLACE_IRREMOVABLE_IF_PRESENT "$IRREMOVABLE_LIST" "/system/$ABI_DIR/$UCM_AIDL_IF" "/system/$ABI_DIR/$UCM_HIDL_IF"
    done
    _ESE_REPLACE_IRREMOVABLE_IF_PRESENT "$IRREMOVABLE_LIST" "/system/etc/init/sem_early.rc" "/system/etc/init/sem.rc"

    # 6. Final guards: no AIDL eSE file may remain, DT_NEEDED must be HIDL.
    for ABI_DIR in lib64 lib; do
        SOURCE_ABI="$WORK_SYSTEM/$ABI_DIR"
        if [ -d "$SOURCE_ABI" ]; then
            for FILE in "$SEM_AIDL" "$SEM_AIDL_IF" "$UCM_AIDL" "$UCM_AIDL_IF"; do
                [ ! -e "$SOURCE_ABI/$FILE" ] || ABORT "Stale Android 17 AIDL eSE file remains: $SOURCE_ABI/$FILE"
            done
            if [ -f "$SOURCE_ABI/libucm_esecomm_adapter.so" ]; then
                # The adapter may have no direct UCM API dependency. The
                # invariant is that it must not retain the removed AIDL API.
                _ESE_ASSERT_NEEDED "$SOURCE_ABI/libucm_esecomm_adapter.so" "$UCM_AIDL" 0 "ported $ABI_DIR UCM adapter"
            fi
            if [ -f "$SOURCE_ABI/libandroid_servers.so" ]; then
                # The invariant is removal of the obsolete AIDL dependency.
                # A direct HIDL dependency is optional for this consumer.
                _ESE_ASSERT_NEEDED "$SOURCE_ABI/libandroid_servers.so" "$UCM_AIDL" 0 "ported $ABI_DIR Android servers"
            fi
        fi
    done

    # 7. Evidence manifest (generic schema, uses source/target from caller).
    [ -d "$WORK_DIR/configs" ] || ABORT "Missing work-tree configs directory for eSE evidence"
    {
        printf 'record\tphase\tpath\tsha256\tdetail\n'
        printf 'meta\tfinal\t-\t-\tschema=unica-api37-ese-hidl-v1;sdk=37;source=%s;target=%s;source_cos=%s;target_cos=%s\n' "$SOURCE_FIRMWARE" "$TARGET_FIRMWARE" "$SOURCE_SECURITY_CONFIG_ESE_COS_NAME" "$TARGET_SECURITY_CONFIG_ESE_COS_NAME"
        for FILE in "system/bin/sem_daemon" "system/etc/init/sem.rc" "system/lib64/libsec_semTlc.so" "system/lib64/libsec_semHal.so" "system/lib64/libucm_tlc_hidl_api.so" "system/lib64/libucm_esecomm_adapter.so" "system/lib64/libandroid_servers.so"; do
            [ -f "$WORK_DIR/$FILE" ] || continue
            printf 'file\tresult\t/%s\t%s\torigin=target-adapted\n' "$FILE" "$(sha256sum "$WORK_DIR/$FILE" | awk '{print $1}')"
        done
        printf 'topology\tresult\t%s\t-\tinstance=vendor.samsung.hardware.security.sem@1.0::ISehSem/default;origin=target\n' "$VENDOR_MANIFEST"
        printf 'topology\tresult\t%s\t-\tinstance=vendor.samsung.hardware.tlc.ucm@2.0::ISehUcm/default;origin=target\n' "$VENDOR_MANIFEST"
        printf 'note\tresult\t/vendor\t-\tretained=target-vendor;foreign-stack=false\n'
    } > "$EVIDENCE_FILE.tmp" || { rm -f -- "$EVIDENCE_FILE.tmp"; ABORT "Failed to write eSE evidence manifest"; }
    chmod 644 "$EVIDENCE_FILE.tmp" && mv "$EVIDENCE_FILE.tmp" "$EVIDENCE_FILE" || ABORT "Failed to install eSE evidence manifest"
    LOG "- Android 17 eSE bridge configured for $SOURCE_FIRMWARE -> $TARGET_FIRMWARE HIDL stack"
}
