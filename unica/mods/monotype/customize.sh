_MONOTYPE_RETURN_PATCH()
{
    local PARTITION="system"
    local FILE="system/priv-app/SecSettings/SecSettings.apk"
    local SMALI="smali_classes3/com/samsung/android/settings/display/SecDisplayUtils.smali"
    local METHOD='isInvalidFont(Landroid/content/Context;Ljava/lang/String;)Z'
    local FILE_PATH BODY

    DECODE_APK "$PARTITION" "$FILE" || return 1

    FILE_PATH="$APKTOOL_DIR/$PARTITION/${FILE//system\//}"

    if [ -f "$FILE_PATH/$SMALI" ]; then
        BODY="$(awk -v FN="$METHOD" '
            /^\.method/ && index($0, FN) { inside=1 }
            inside { print }
            inside && /^\.end method/ { exit }
        ' "$FILE_PATH/$SMALI")"

        if grep -Eq '^[[:space:]]*const/4[[:space:]]+p0,[[:space:]]*0x0[[:space:]]*$' <<< "$BODY" &&
           grep -Eq '^[[:space:]]*return[[:space:]]+p0[[:space:]]*$' <<< "$BODY"; then
            LOG "- Monotype: method already patched, skipping"
            return 0
        fi
    fi

    SMALI_PATCH "$PARTITION" "$FILE" "$SMALI" "return" "$METHOD" "false"
}

_MONOTYPE_RETURN_PATCH
