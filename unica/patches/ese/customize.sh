# SEC_PRODUCT_FEATURE_SECURITY_CONFIG_ESE_CHIP_VENDOR
# Pair: source JCOP -> target JCOP, SDK 37, NXP - snapdragon only
# SEC_PRODUCT_FEATURE_SECURITY_CONFIG_ESE_COS_NAME

if ! [[ "$SOURCE_PLATFORM_SDK_VERSION" =~ ^[0-9]+$ ]]; then
    ABORT "Invalid source platform SDK for eSE patches: $SOURCE_PLATFORM_SDK_VERSION"
elif [ "$SOURCE_PLATFORM_SDK_VERSION" -gt "37" ]; then
    ABORT "eSE patches have not been audited for source SDK $SOURCE_PLATFORM_SDK_VERSION"
fi

if [[ "$SOURCE_SECURITY_CONFIG_ESE_CHIP_VENDOR" == "$TARGET_SECURITY_CONFIG_ESE_CHIP_VENDOR" ]] && \
   [[ "$SOURCE_SECURITY_CONFIG_ESE_COS_NAME" == "$TARGET_SECURITY_CONFIG_ESE_COS_NAME" ]]; then
    LOG "\033[0;33m! Nothing to do\033[0m"
    return 0
fi

LOG_MISSING_PATCHES()
{
    local MESSAGE="Missing SPF patches for condition ($1: [${!1}], $2: [${!2}])"
    if $DEBUG; then LOGW "$MESSAGE"; else ABORT "${MESSAGE}. Aborting"; fi
}

# ============================================================
# COMMON eSE ASSERTION HELPERS - ANDROID 17 / snapdragon (FIXED)
# Fixes vs ChatGPT version:
#  - _ESE_ASSERT_INTERPRETER64 / _ESE_ASSERT_NEEDED used echo instead of ABORT (silent fail)
#  - _ESE_ASSERT_EXPORT_ABI used $NF on nm output (wrong column with posix format)
#  - _ESE_REPLACE_EXACT_LINE used read_text() (breaks CRLF / non-UTF8)
#  - counts were not validated as numeric
# ============================================================

_ESE_ASSERT_FIXED_COUNT()
{
    local FILE="$1" NEEDLE="$2" EXPECTED="$3" LABEL="$4" COUNT
    [ -f "$FILE" ] || ABORT "Missing file for $LABEL: $FILE"
    COUNT="$(python3 - "$FILE" "$NEEDLE" <<'PYEOF'
import pathlib, sys
print(pathlib.Path(sys.argv[1]).read_bytes().count(sys.argv[2].encode()))
PYEOF
)" || ABORT "Unable to inspect $LABEL"
    [[ "$COUNT" =~ ^[0-9]+$ ]] || ABORT "$LABEL: invalid count returned: $COUNT"
    [ "$COUNT" -eq "$EXPECTED" ] || ABORT "$LABEL: expected $EXPECTED occurrences, found $COUNT"
}

_ESE_ASSERT_BINARY_COUNT()
{
    local FILE="$1" NEEDLE="$2" EXPECTED="$3" LABEL="$4" COUNT
    [ -f "$FILE" ] || ABORT "Missing binary for $LABEL: $FILE"
    COUNT="$(python3 - "$FILE" "$NEEDLE" <<'PYEOF'
import pathlib, sys
print(pathlib.Path(sys.argv[1]).read_bytes().count(sys.argv[2].encode()))
PYEOF
)" || ABORT "Unable to inspect binary for $LABEL"
    [[ "$COUNT" =~ ^[0-9]+$ ]] || ABORT "$LABEL: invalid binary count returned: $COUNT"
    [ "$COUNT" -eq "$EXPECTED" ] || ABORT "$LABEL: expected $EXPECTED binary occurrences, found $COUNT"
}

_ESE_ASSERT_INTERPRETER64()
{
    local FILE="$1" LABEL="$2" INTERP HEADER
    [ -f "$FILE" ] || ABORT "Missing ELF for $LABEL: $FILE"
    HEADER="$(readelf -h "$FILE" 2>/dev/null)" || ABORT "Unable to read ELF header for $LABEL: $FILE"
    INTERP="$(readelf -l "$FILE" 2>/dev/null)" || ABORT "Unable to read ELF program headers for $LABEL: $FILE"
    grep -Eq 'Class:[[:space:]]+ELF64' <<< "$HEADER" || ABORT "$LABEL is not ELF64: $FILE"
    grep -Fq '/system/bin/linker64' <<< "$INTERP" || ABORT "$LABEL does not use Android linker64: $FILE"
}

_ESE_ASSERT_EXPORT_ABI()
{
    local SOURCE="$1" TARGET="$2" PREFIX="$3" EXPECTED="$4" LABEL="$5"
    local SOURCE_LIST TARGET_LIST SOURCE_COUNT TARGET_COUNT
    [ -f "$SOURCE" ] || ABORT "Missing source ELF for $LABEL: $SOURCE"
    [ -f "$TARGET" ] || ABORT "Missing target ELF for $LABEL: $TARGET"
    SOURCE_LIST="$(mktemp)" || ABORT "Cannot create source ABI temp file"
    TARGET_LIST="$(mktemp)" || { rm -f "$SOURCE_LIST"; ABORT "Cannot create target ABI temp file"; }
    # nm --format=posix puts the symbol in $1, NOT $NF. Filter by prefix with index().
    if ! nm -D --defined-only --format=posix "$SOURCE" 2>/dev/null | awk -v p="$PREFIX" '{ s=$1; if (p == "" || index(s,p) == 1) print s }' | LC_ALL=C sort -u > "$SOURCE_LIST"; then
        rm -f "$SOURCE_LIST" "$TARGET_LIST"; ABORT "Cannot inspect source exports for $LABEL"
    fi
    if ! nm -D --defined-only --format=posix "$TARGET" 2>/dev/null | awk -v p="$PREFIX" '{ s=$1; if (p == "" || index(s,p) == 1) print s }' | LC_ALL=C sort -u > "$TARGET_LIST"; then
        rm -f "$SOURCE_LIST" "$TARGET_LIST"; ABORT "Cannot inspect target exports for $LABEL"
    fi
    SOURCE_COUNT="$(wc -l < "$SOURCE_LIST")"; TARGET_COUNT="$(wc -l < "$TARGET_LIST")"
    if [ "$SOURCE_COUNT" -ne "$EXPECTED" ] || [ "$TARGET_COUNT" -ne "$EXPECTED" ]; then
        rm -f "$SOURCE_LIST" "$TARGET_LIST"; ABORT "$LABEL: expected $EXPECTED exports; source=$SOURCE_COUNT target=$TARGET_COUNT"
    fi
    if ! cmp -s "$SOURCE_LIST" "$TARGET_LIST"; then
        rm -f "$SOURCE_LIST" "$TARGET_LIST"; ABORT "$LABEL: source and target exported ABI symbols differ"
    fi
    rm -f "$SOURCE_LIST" "$TARGET_LIST"
}

_ESE_ASSERT_NEEDED()
{
    local ELF="$1" SONAME="$2" EXPECTED="$3" LABEL="$4" OUTPUT COUNT
    [ -f "$ELF" ] || ABORT "Missing ELF for $LABEL: $ELF"
    OUTPUT="$(readelf -d "$ELF" 2>/dev/null)" || ABORT "readelf failed while inspecting DT_NEEDED for $LABEL: $ELF"
    COUNT="$(printf '%s\n' "$OUTPUT" | awk -v s="$SONAME" 'index($0, "Shared library: [" s "]") { n++ } END { print n+0 }')"
    [[ "$COUNT" =~ ^[0-9]+$ ]] || ABORT "$LABEL: invalid DT_NEEDED count: $COUNT"
    [ "$COUNT" -eq "$EXPECTED" ] || ABORT "$LABEL: expected $EXPECTED DT_NEEDED entries for $SONAME, found $COUNT"
}

_ESE_REPLACE_EXACT_LINE()
{
    local FILE="$1" OLD="$2" NEW="$3"
    [ -f "$FILE" ] || ABORT "Missing file for exact-line replacement: $FILE"
    python3 - "$FILE" "$OLD" "$NEW" <<'PYEOF'
import pathlib, sys
path = pathlib.Path(sys.argv[1]); old, new = sys.argv[2], sys.argv[3]
raw = path.read_bytes()
try: text = raw.decode()
except UnicodeDecodeError: print("File is not valid text"); sys.exit(1)
lines = text.splitlines(keepends=True)
matches = [i for i, line in enumerate(lines) if line.rstrip("\r\n") == old]
if len(matches) != 1:
    print(f"Expected exactly one matching line, found {len(matches)}: {old}"); sys.exit(1)
i = matches[0]
ending = "\r\n" if lines[i].endswith("\r\n") else "\n" if lines[i].endswith("\n") else ""
lines[i] = new + ending
path.write_bytes("".join(lines).encode())
PYEOF
    [ "$?" -eq 0 ] || ABORT "Exact-line replacement failed: $FILE"
}

# ============================================================
# LOAD snapdragon-ONLY ANDROID 17 eSE HIDL BRIDGE
# ============================================================
. "$MODPATH/ese_hidl_bridge.sh" || ABORT "Failed to load snapdragon eSE HIDL bridge"

if [[ "$SOURCE_SECURITY_CONFIG_ESE_CHIP_VENDOR" == "NXP" ]] && \
   [[ "$SOURCE_SECURITY_CONFIG_ESE_COS_NAME" =~ ^JCOP(6.2|6.3|7.2)U$ ]] && \
   [[ "$TARGET_SECURITY_CONFIG_ESE_CHIP_VENDOR" == "none" ]] && \
   [[ "$TARGET_SECURITY_CONFIG_ESE_COS_NAME" == "none" ]]; then
    # --- target sem eSE: desabilita tudo (mesma logica original, sem mudanca de comportamento) ---
    if [ "$SOURCE_PLATFORM_SDK_VERSION" -ge "37" ]; then
        DECODE_APK "system" "system/app/SecureElement/SecureElement.apk"
        UTILEXT="$APKTOOL_DIR/system/app/SecureElement/SecureElement.apk/smali/com/android/se/internal/UtilExtension.smali"
        grep -Fq -- "$SOURCE_SECURITY_CONFIG_ESE_COS_NAME" "$UTILEXT" || ABORT "eSE COS literal not found in UtilExtension.smali"
        LOG "- Disabling eSE HAL support in SecureElement.apk"
        sed -i -e "s|$SOURCE_SECURITY_CONFIG_ESE_COS_NAME||g" -e "s|eSE_COS: $SOURCE_SECURITY_CONFIG_ESE_COS_NAME|eSE_COS: |g" -e "s|eSE_Vendor: $SOURCE_SECURITY_CONFIG_ESE_CHIP_VENDOR|eSE_Vendor: |g" "$UTILEXT"
        unset UTILEXT
    else
        APPLY_PATCH "system" "system/app/SecureElement/SecureElement.apk" "$MODPATH/ese/SecureElement.apk/0001-Disable-eSE-support.patch"
    fi
    DELETE_FROM_WORK_DIR "system" "system/bin/sem_daemon"
    DELETE_FROM_WORK_DIR "system" "system/etc/init/sem.rc" 2>&1 | sed "/File not found/d"
    DELETE_FROM_WORK_DIR "system" "system/etc/init/sem_early.rc" 2>&1 | sed "/File not found/d"
    DELETE_FROM_WORK_DIR "system" "system/etc/permissions/privapp-permissions-com.samsung.android.ese.xml"
    DELETE_FROM_WORK_DIR "system" "system/etc/permissions/privapp-permissions-com.sem.factoryapp.xml"
    if [ "$SOURCE_PLATFORM_SDK_VERSION" -ge "37" ]; then
        DECODE_APK "system" "system/framework/framework.jar"
        FW="$APKTOOL_DIR/system/framework/framework.jar"
        RUNE="$(grep -rl "SEM_DAEMON:Z = true" "$FW"/smali*/com/samsung/android/ProductPackagesRune.smali)"
        SSM="$(find "$FW" -path "*/com/samsung/android/service/SemService/SemServiceManager.smali" | head -n 1)"
        [ -n "$RUNE" ] && [ -n "$SSM" ] || ABORT "SemService smali not found in framework.jar"
        LOG "- Disabling SemService in framework.jar"
        sed -i "s|SEM_DAEMON:Z = true|SEM_DAEMON:Z = false|" "$RUNE"
        sed -i "s|isSupportSemService:Z = true|isSupportSemService:Z = false|" "$SSM"
        python3 - "$SSM" "$SOURCE_SECURITY_CONFIG_ESE_COS_NAME" "$SOURCE_SECURITY_CONFIG_ESE_CHIP_VENDOR" <<'PYEOF' || ABORT "Failed to patch SemServiceManager.smali"
import re, sys
p, cos, vendor = sys.argv[1:]
s = open(p).read()
match = re.search(r".method static constructor (?:\w+ )?<clinit>\(\)V", s)
assert match, "SemServiceManager static constructor not found"
i = match.start(); j = s.index(".end method", i); c = s[i:j]
c, n = re.subn(r"const/4 (v\d+), 0x1(\s+sput-boolean \1, Lcom/samsung/android/service/SemService/SemServiceManager;->isSupportSemServiceManager:Z)", r"const/4 \1, 0x0\2", c)
assert n == 1, "isSupportSemServiceManager"
c = c.replace('"%s"' % cos, '""'); c = c.replace('"%s"' % vendor, '""')
open(p, "w").write(s[:i] + c + s[j:])
PYEOF
        unset FW RUNE SSM
    else
        APPLY_PATCH "system" "system/framework/framework.jar" "$MODPATH/ese/framework.jar/0001-Disable-SemService.patch"
        EVAL "cp -a \"$MODPATH/framework.jar/SemService.smali\" \"$APKTOOL_DIR/system/framework/framework.jar/smali_classes6/com/android/server/SemService.smali\""
        APPLY_PATCH "system" "system/framework/services.jar" "$MODPATH/ese/services.jar/0001-Disable-SemService.patch"
    fi
    if [ "$SOURCE_PLATFORM_SDK_VERSION" -lt "37" ]; then
        ADD_TO_WORK_DIR "$([[ "$TARGET_OS_SINGLE_SYSTEM_IMAGE" == "qssi" ]] && echo "a73xqxx" || echo "a54xnsxx")" "system" "system/lib/libsec_semRil.so" 0 0 644 "u:object_r:system_lib_file:s0"
        ADD_TO_WORK_DIR "$([[ "$TARGET_OS_SINGLE_SYSTEM_IMAGE" == "qssi" ]] && echo "a73xqxx" || echo "a54xnsxx")" "system" "system/lib/libtlc_blockchain_keystore.so" 0 0 644 "u:object_r:system_lib_file:s0"
        ADD_TO_WORK_DIR "$([[ "$TARGET_OS_SINGLE_SYSTEM_IMAGE" == "qssi" ]] && echo "a73xqxx" || echo "a54xnsxx")" "system" "system/lib/libtlc_payment_spay.so" 0 0 644 "u:object_r:system_lib_file:s0"
        ADD_TO_WORK_DIR "$([[ "$TARGET_OS_SINGLE_SYSTEM_IMAGE" == "qssi" ]] && echo "a73xqxx" || echo "a54xnsxx")" "system" "system/lib64/libtlc_blockchain_keystore.so" 0 0 644 "u:object_r:system_lib_file:s0"
        ADD_TO_WORK_DIR "$([[ "$TARGET_OS_SINGLE_SYSTEM_IMAGE" == "qssi" ]] && echo "a73xqxx" || echo "a54xnsxx")" "system" "system/lib64/libtlc_payment_spay.so" 0 0 644 "u:object_r:system_lib_file:s0"
        ADD_TO_WORK_DIR "$([[ "$TARGET_OS_SINGLE_SYSTEM_IMAGE" == "qssi" ]] && echo "a73xqxx" || echo "a54xnsxx")" "system" "system/lib64/libsec_semRil.so" 0 0 644 "u:object_r:system_lib_file:s0"
    fi
    DELETE_FROM_WORK_DIR "system" "system/priv-app/SEMFactoryApp"
    DELETE_FROM_WORK_DIR "system" "system/priv-app/SamsungSeAgent"

elif [[ "$SOURCE_SECURITY_CONFIG_ESE_CHIP_VENDOR" != "none" ]] && [[ "$SOURCE_SECURITY_CONFIG_ESE_COS_NAME" != "none" ]]; then
    if [ "$SOURCE_PLATFORM_SDK_VERSION" -eq "37" ]; then
    echo "Skipping eSE snapdragon-only check for $TARGET_CODENAME"
        _ESE_PORT_ANDROID17_SNAPDRAGON_HIDL_STACK
    fi
    # Troca COS / vendor nos smali (mesma logica original, condensada)
    if [[ "$SOURCE_SECURITY_CONFIG_ESE_COS_NAME" != "$TARGET_SECURITY_CONFIG_ESE_COS_NAME" ]]; then
        SMALI_PATCH "system" "system/app/SecureElement/SecureElement.apk" "smali/com/android/se/internal/UtilExtension.smali" "replace" "<clinit>()V" "$SOURCE_SECURITY_CONFIG_ESE_COS_NAME" "${TARGET_SECURITY_CONFIG_ESE_COS_NAME//none/}"
        SMALI_PATCH "system" "system/app/SecureElement/SecureElement.apk" "smali/com/android/se/internal/UtilExtension.smali" "replace" "supportEse(Landroid/content/Context;)Z" "eSE_COS: $SOURCE_SECURITY_CONFIG_ESE_COS_NAME" "eSE_COS: ${TARGET_SECURITY_CONFIG_ESE_COS_NAME//none/}"
        if [ "$SOURCE_PLATFORM_SDK_VERSION" -ge "37" ]; then
            SMALI_PATCH "system" "system/app/SecureElement/SecureElement.apk" "smali/com/android/se/internal/UtilExtension.smali" "replace" "supportEseHal()Z" ", eSE_COS: $SOURCE_SECURITY_CONFIG_ESE_COS_NAME" ", eSE_COS: ${TARGET_SECURITY_CONFIG_ESE_COS_NAME//none/}"
        else
            SMALI_PATCH "system" "system/app/SecureElement/SecureElement.apk" "smali/com/android/se/internal/UtilExtension.smali" "replace" "supportEseHal()Z" "$SOURCE_SECURITY_CONFIG_ESE_COS_NAME" "${TARGET_SECURITY_CONFIG_ESE_COS_NAME//none/}"
        fi
        SMALI_PATCH "system" "system/framework/framework.jar" "smali_classes6/com/android/server/SemService.smali" "replaceall" "$SOURCE_SECURITY_CONFIG_ESE_COS_NAME" "${TARGET_SECURITY_CONFIG_ESE_COS_NAME//none/}"
        SMALI_PATCH "system" "system/framework/framework.jar" "smali_classes6/com/samsung/android/service/SemService/SemServiceManager.smali" "replaceall" "$SOURCE_SECURITY_CONFIG_ESE_COS_NAME" "${TARGET_SECURITY_CONFIG_ESE_COS_NAME//none/}"
    fi
    if [[ "$SOURCE_SECURITY_CONFIG_ESE_CHIP_VENDOR" != "$TARGET_SECURITY_CONFIG_ESE_CHIP_VENDOR" ]]; then
        SMALI_PATCH "system" "system/app/SecureElement/SecureElement.apk" "smali/com/android/se/internal/UtilExtension.smali" "replace" "supportEse(Landroid/content/Context;)Z" "eSE_Vendor: $SOURCE_SECURITY_CONFIG_ESE_CHIP_VENDOR" "eSE_Vendor: ${TARGET_SECURITY_CONFIG_ESE_CHIP_VENDOR//none/}"
        SMALI_PATCH "system" "system/framework/framework.jar" "smali_classes6/com/android/server/SemService.smali" "replaceall" "$SOURCE_SECURITY_CONFIG_ESE_CHIP_VENDOR" "${TARGET_SECURITY_CONFIG_ESE_CHIP_VENDOR//none/}"
        SMALI_PATCH "system" "system/framework/framework.jar" "smali_classes6/com/samsung/android/service/SemService/SemServiceManager.smali" "replaceall" "$SOURCE_SECURITY_CONFIG_ESE_CHIP_VENDOR" "${TARGET_SECURITY_CONFIG_ESE_CHIP_VENDOR//none/}"
        SMALI_PATCH "system" "system/framework/services.jar" "smali_classes2/com/samsung/ucm/ucmservice/CredentialManagerService.smali" "replaceall" "$SOURCE_SECURITY_CONFIG_ESE_CHIP_VENDOR" "${TARGET_SECURITY_CONFIG_ESE_CHIP_VENDOR//none/}"
    fi
else
    LOG_MISSING_PATCHES "SOURCE_SECURITY_CONFIG_ESE_CHIP_VENDOR" "TARGET_SECURITY_CONFIG_ESE_CHIP_VENDOR" || true
    LOG_MISSING_PATCHES "SOURCE_SECURITY_CONFIG_ESE_COS_NAME" "TARGET_SECURITY_CONFIG_ESE_COS_NAME"
fi

# Cleanup: lista COMPLETA, sem truncar no meio como na versao do ChatGPT.
unset -f LOG_MISSING_PATCHES \
    _ESE_ASSERT_FIXED_COUNT \
    _ESE_ASSERT_BINARY_COUNT \
    _ESE_ASSERT_INTERPRETER64 \
    _ESE_ASSERT_EXPORT_ABI \
    _ESE_ASSERT_NEEDED \
    _ESE_REPLACE_EXACT_LINE \
    _ESE_SNAPDRAGON_REWRITE_NEEDED \
    _ESE_SNAPDRAGON_REPLACE_IRREMOVABLE_IF_PRESENT \
    _ESE_PORT_ANDROID17_SNAPDRAGON_HIDL_STACK
