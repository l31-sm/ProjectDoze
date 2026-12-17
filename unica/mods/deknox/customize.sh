# Fix SDHMS crash loop: siop_default.xml references OverheatComplexType.DEX which doesn't exist in the enum
DECODE_APK "system" "system/priv-app/SamsungDeviceHealthManagerService/SamsungDeviceHealthManagerService.apk" || return 1

_SDHMS_XML="$APKTOOL_DIR/system/priv-app/SamsungDeviceHealthManagerService/SamsungDeviceHealthManagerService.apk/assets/siop_default.xml"

if [ ! -f "$_SDHMS_XML" ]; then
    LOG "\033[0;31m! ERROR: SDHMS siop_default.xml not found\033[0m"
    unset _SDHMS_XML
    return 1
fi

if grep -q '<DEX ' "$_SDHMS_XML" 2>/dev/null; then
    LOG "- Removing unsupported DEX overheat complex type from SDHMS siop_default.xml"
    sed -i '/<DEX /d' "$_SDHMS_XML" || return 1
else
    LOG "- siop_default.xml: DEX entry not found (already removed or not present)"
fi

unset _SDHMS_XML


# Helper: patch a method inside a specific decoded APK/JAR.
# Automatically detects smali/, smali_classes2/, smali_classes3/, etc.
PATCH_KNOX_METHOD() {
    python3 - "$@" <<'PYEOF'
import re
import sys
from pathlib import Path

if len(sys.argv) != 4:
    print("ERROR: expected decoded_root, class_path and method_name", file=sys.stderr)
    sys.exit(2)

root = Path(sys.argv[1])
class_path = sys.argv[2]
method_name = sys.argv[3]

if not root.is_dir():
    print(f"ERROR: decoded directory not found: {root}", file=sys.stderr)
    sys.exit(1)

# Search only inside the current APK/JAR.
candidates = sorted(root.glob(f"smali*/{class_path}"))

if len(candidates) != 1:
    print(
        f"ERROR: expected exactly one {class_path} in {root}; "
        f"found {len(candidates)}",
        file=sys.stderr
    )
    for candidate in candidates:
        print(f"  {candidate}", file=sys.stderr)
    sys.exit(1)

smali_file = candidates[0]
content = smali_file.read_text(encoding="utf-8")

signature = re.escape(method_name) + r"\(\)Ljava/lang/String;"

pattern = re.compile(
    r"(?ms)^(\.method[^\n]*\b" + signature + r"[^\n]*\n)"
    r".*?"
    r"(^\.end method[ \t]*)"
)

matches = list(pattern.finditer(content))

if len(matches) != 1:
    print(
        f"ERROR: expected exactly one {method_name}()Ljava/lang/String; "
        f"in {smali_file}; found {len(matches)}",
        file=sys.stderr
    )
    sys.exit(1)

match = matches[0]

replacement = (
    match.group(1)
    + "    .locals 1\n\n"
    + "    const/4 v0, 0x0\n\n"
    + "    return-object v0\n"
    + match.group(2)
)

updated = (
    content[:match.start()]
    + replacement
    + content[match.end():]
)

smali_file.write_text(updated, encoding="utf-8")

print(f"Patched {method_name}(): {smali_file}")
PYEOF
}


# SecSettings
DECODE_APK "system" "system/priv-app/SecSettings/SecSettings.apk" || return 1

_SETTINGS_DIR="$APKTOOL_DIR/system/priv-app/SecSettings/SecSettings.apk"

LOG "- Nuking SecSettings HdmManager.getHdmVersion()"

PATCH_KNOX_METHOD "$_SETTINGS_DIR" \
    "com/samsung/android/knox/hdm/HdmManager.smali" \
    "getHdmVersion" || {
        LOG "\033[0;31m! ERROR: SecSettings HdmManager patch failed\033[0m"
        unset _SETTINGS_DIR
        return 1
    }

unset _SETTINGS_DIR


# SecSettingsIntelligence
DECODE_APK "system" "system/priv-app/SecSettingsIntelligence/SecSettingsIntelligence.apk" || return 1

_SSI_DIR="$APKTOOL_DIR/system/priv-app/SecSettingsIntelligence/SecSettingsIntelligence.apk"

LOG "- Nuking SecSettingsIntelligence DualDARPolicy.getDualDARVersion()"

PATCH_KNOX_METHOD "$_SSI_DIR" \
    "com/samsung/android/knox/ddar/DualDARPolicy.smali" \
    "getDualDARVersion" || {
        LOG "\033[0;31m! ERROR: SecSettingsIntelligence DualDARPolicy patch failed\033[0m"
        unset _SSI_DIR
        return 1
    }

LOG "- Nuking SecSettingsIntelligence HdmManager.getHdmVersion()"

PATCH_KNOX_METHOD "$_SSI_DIR" \
    "com/samsung/android/knox/hdm/HdmManager.smali" \
    "getHdmVersion" || {
        LOG "\033[0;31m! ERROR: SecSettingsIntelligence HdmManager patch failed\033[0m"
        unset _SSI_DIR
        return 1
    }

unset _SSI_DIR


# knoxsdk.jar
DECODE_APK "system" "system/framework/knoxsdk.jar" || return 1

_KNOX_DIR="$APKTOOL_DIR/system/framework/knoxsdk.jar"

LOG "- Nuking knoxsdk DualDARPolicy.getDualDARVersion()"

PATCH_KNOX_METHOD "$_KNOX_DIR" \
    "com/samsung/android/knox/ddar/DualDARPolicy.smali" \
    "getDualDARVersion" || {
        LOG "\033[0;31m! ERROR: knoxsdk DualDARPolicy patch failed\033[0m"
        unset _KNOX_DIR
        return 1
    }

LOG "- Nuking knoxsdk HdmManager.getHdmVersion()"

PATCH_KNOX_METHOD "$_KNOX_DIR" \
    "com/samsung/android/knox/hdm/HdmManager.smali" \
    "getHdmVersion" || {
        LOG "\033[0;31m! ERROR: knoxsdk HdmManager patch failed\033[0m"
        unset _KNOX_DIR
        return 1
    }

unset _KNOX_DIR


# StorageManager
DECODE_APK "system_ext" "priv-app/StorageManager/StorageManager.apk" || return 1

_SM_DIR="$APKTOOL_DIR/system_ext/priv-app/StorageManager/StorageManager.apk"

LOG "- Nuking StorageManager DualDARPolicy.getDualDARVersion()"

PATCH_KNOX_METHOD "$_SM_DIR" \
    "com/samsung/android/knox/ddar/DualDARPolicy.smali" \
    "getDualDARVersion" || {
        LOG "\033[0;31m! ERROR: StorageManager DualDARPolicy patch failed\033[0m"
        unset _SM_DIR
        return 1
    }

LOG "- Nuking StorageManager HdmManager.getHdmVersion()"

PATCH_KNOX_METHOD "$_SM_DIR" \
    "com/samsung/android/knox/hdm/HdmManager.smali" \
    "getHdmVersion" || {
        LOG "\033[0;31m! ERROR: StorageManager HdmManager patch failed\033[0m"
        unset _SM_DIR
        return 1
    }

unset _SM_DIR


# KnoxGuard
DELETE_FROM_WORK_DIR "system" "system/priv-app/KnoxGuard"
DELETE_FROM_WORK_DIR "system" "system/etc/permissions/privapp-permissions-com.samsung.android.kgclient.xml"

# DualDAR
DELETE_FROM_WORK_DIR "system" "system/bin/dualdard"
DELETE_FROM_WORK_DIR "system" "system/etc/init/dualdard.rc"
# DELETE_FROM_WORK_DIR "system" "system/lib64/libdualdar.so"
# DELETE_FROM_WORK_DIR "system" "system/lib64/aidl_comm_ddar_client.so"
# DELETE_FROM_WORK_DIR "system" "system/lib64/vendor.samsung.hardware.tlc.ddar-V1-ndk.so"

# Blockchain
DELETE_FROM_WORK_DIR "system" "system/app/BlockchainBasicKit"
DELETE_FROM_WORK_DIR "system" "system/framework/service-samsung-blockchain.jar"
DELETE_FROM_WORK_DIR "system" "system/etc/sysconfig/preinstalled-packages-com.samsung.android.coldwalletservice.xml"
# DELETE_FROM_WORK_DIR "system" "system/lib64/libtlc_blockchain_comm.so"
# DELETE_FROM_WORK_DIR "system" "system/lib64/libtlc_blockchain_keystore.so"
# DELETE_FROM_WORK_DIR "system" "system/lib64/libtlc_blockchain_direct_comm.so"
# DELETE_FROM_WORK_DIR "system" "system/lib64/vendor.samsung.hardware.tlc.blockchain@1.0.so"
SET_FLOATING_FEATURE_CONFIG "SEC_FLOATING_FEATURE_FRAMEWORK_SUPPORT_BLOCKCHAIN_SERVICE" --delete

# Payment
# DELETE_FROM_WORK_DIR "system" "system/lib64/libtlc_payment_direct_comm.so"
# DELETE_FROM_WORK_DIR "system" "system/lib64/libtlc_payment_spay.so"
# DELETE_FROM_WORK_DIR "system" "system/lib64/libtlc_payment_comm.so"
# DELETE_FROM_WORK_DIR "system" "system/lib64/vendor.samsung.hardware.tlc.payment@1.0.so"

# MPOS
DELETE_FROM_WORK_DIR "system" "system/etc/permissions/privapp-permissions-com.samsung.android.knox.mpos.xml"
# DELETE_FROM_WORK_DIR "system" "system/lib64/libhidl_comm_mpos_tui_client.so"
# DELETE_FROM_WORK_DIR "system" "system/lib64/vendor.samsung.hardware.mpos-V1-ndk.so"
# DELETE_FROM_WORK_DIR "system" "system/lib64/vendor.samsung.hardware.tlc.mpos_tui@1.0.so"
DELETE_FROM_WORK_DIR "system" "system/priv-app/KnoxMposAgent"

# eSE COS
DELETE_FROM_WORK_DIR "system" "system/bin/sem_daemon"
DELETE_FROM_WORK_DIR "system" "system/etc/init/sem_early.rc"
DELETE_FROM_WORK_DIR "system" "system/etc/permissions/privapp-permissions-com.sem.factoryapp.xml"
DELETE_FROM_WORK_DIR "system" "system/lib64/libsec_sem.so"
DELETE_FROM_WORK_DIR "system" "system/lib64/libsec_semAidl.so"
# DELETE_FROM_WORK_DIR "system" "system/lib64/libsec_semRil.so"
DELETE_FROM_WORK_DIR "system" "system/lib64/libsec_semTlc.so"
# DELETE_FROM_WORK_DIR "system" "system/lib64/libspictrl.so"
DELETE_FROM_WORK_DIR "system" "system/lib64/vendor.samsung.hardware.security.sem-V1-ndk.so"
DELETE_FROM_WORK_DIR "system" "system/priv-app/SEMFactoryApp"

# Weaver
# DELETE_FROM_WORK_DIR "system" "system/lib64/libhermes_cred.so"
# DELETE_FROM_WORK_DIR "system" "system/lib64/android.hardware.weaver-V2-ndk.so"

# HDM
DELETE_FROM_WORK_DIR "system" "system/priv-app/HdmApk"
DELETE_FROM_WORK_DIR "system" "system/etc/permissions/privapp-permissions-com.samsung.android.hdmapp.xml"

# WSM
DELETE_FROM_WORK_DIR "system" "system/etc/public.libraries-wsm.samsung.txt"
DELETE_FROM_WORK_DIR "system" "system/lib64/libhal.wsm.samsung.so"
DELETE_FROM_WORK_DIR "system" "system/lib64/vendor.samsung.hardware.security.wsm.service-V1-ndk.so"

# Knox ZeroTrust
DELETE_FROM_WORK_DIR "system" "system/etc/permissions/privapp-permissions-com.samsung.android.knox.zt.framework.xml"
DELETE_FROM_WORK_DIR "system" "system/priv-app/KnoxZtFramework"

# Knox Matrix
DELETE_FROM_WORK_DIR "system" "system/bin/fabric_crypto"
DELETE_FROM_WORK_DIR "system" "system/etc/init/fabric_crypto.rc"
DELETE_FROM_WORK_DIR "system" "system/etc/permissions/FabricCryptoLib.xml"
DELETE_FROM_WORK_DIR "system" "system/etc/permissions/privapp-permissions-com.samsung.android.kmxservice.xml"
DELETE_FROM_WORK_DIR "system" "system/etc/vintf/manifest/fabric_crypto_manifest.xml"
DELETE_FROM_WORK_DIR "system" "system/framework/FabricCryptoLib.jar"
DELETE_FROM_WORK_DIR "system" "system/lib64/com.samsung.security.fabric.cryptod-V1-cpp.so"
DELETE_FROM_WORK_DIR "system" "system/lib64/vendor.samsung.hardware.security.fkeymaster-V1-cpp.so"
DELETE_FROM_WORK_DIR "system" "system/lib64/vendor.samsung.hardware.security.fkeymaster-V1-ndk.so"
DELETE_FROM_WORK_DIR "system" "system/priv-app/KmxService"

# Other Knox APKs
DELETE_FROM_WORK_DIR "system" "system/priv-app/KPECore"
DELETE_FROM_WORK_DIR "system" "system/priv-app/KnoxCore"
DELETE_FROM_WORK_DIR "system" "system/priv-app/KnoxERAgent"
DELETE_FROM_WORK_DIR "system" "system/priv-app/KnoxFrameBufferProvider"
DELETE_FROM_WORK_DIR "system" "system/priv-app/KnoxNetworkFilter"
DELETE_FROM_WORK_DIR "system" "system/priv-app/KnoxNeuralNetworkRuntime"
DELETE_FROM_WORK_DIR "system" "system/priv-app/KnoxPushManager"
DELETE_FROM_WORK_DIR "system" "system/priv-app/KnoxSandbox"
DELETE_FROM_WORK_DIR "system" "system/priv-app/knoxanalyticsagent"
DELETE_FROM_WORK_DIR "system" "system/priv-app/knoxvpnproxyhandler"
DELETE_FROM_WORK_DIR "system" "system/etc/permissions/privapp-permissions-com.knox.vpn.proxyhandler.xml"
DELETE_FROM_WORK_DIR "system" "system/etc/permissions/privapp-permissions-com.samsung.android.knox.analytics.uploader.xml"
DELETE_FROM_WORK_DIR "system" "system/etc/permissions/privapp-permissions-com.samsung.android.knox.app.networkfilter.xml"
DELETE_FROM_WORK_DIR "system" "system/etc/permissions/privapp-permissions-com.samsung.android.knox.er.xml"
DELETE_FROM_WORK_DIR "system" "system/etc/permissions/privapp-permissions-com.samsung.android.knox.kfbp.xml"
DELETE_FROM_WORK_DIR "system" "system/etc/permissions/privapp-permissions-com.samsung.android.knox.knnr.xml"
DELETE_FROM_WORK_DIR "system" "system/etc/permissions/privapp-permissions-com.samsung.android.knox.kpecore.xml"
DELETE_FROM_WORK_DIR "system" "system/etc/permissions/privapp-permissions-com.samsung.android.knox.pushmanager.xml"
DELETE_FROM_WORK_DIR "system" "system/etc/permissions/privapp-permissions-com.samsung.android.knox.sandbox.xml"
