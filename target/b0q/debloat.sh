# Copyright (c) 2026 Salvo Giangreco
# SPDX-License-Identifier: GPL-3.0-or-later

# Debloat list for Galaxy S22 Ultra (Snapdragon) (b0q)
# - Add entries inside the specific partition containing that file (<PARTITION>_DEBLOAT+="")
# - DO NOT add the partition name at the start of any entry (eg. "/system/dpolicy_system")
# - DO NOT add a slash at the start of any entry (eg. "/dpolicy_system")

# Overlays
SYSTEM_DEBLOAT+="
system/app/WifiRROverlayAppLls
"
PRODUCT_DEBLOAT+="
overlay/SoftapOverlayQC
"

# Bixby, User Guide, SmartThings, Smart View and Smart Switch
# Resolve app directory names dynamically; Samsung changes them between firmware builds.
SYSTEM_DEBLOAT+="$(find "$WORK_DIR/system/system/app" "$WORK_DIR/system/system/priv-app" \
    -mindepth 1 -maxdepth 1 -type d \
    \( -iname 'Bixby*' \
       -o -iname 'VoiceWakeUp*' \
       -o -iname 'UserManual*' \
       -o -iname 'WebManual*' \
       -o -iname 'STPlatform*' \
       -o -iname 'SmartMirroring*' \
       -o -iname 'SmartSwitch*' \
       -o -iname 'EasyMover*' \) \
    2>/dev/null | sed "s|$WORK_DIR/system/||g")"

PRODUCT_DEBLOAT+="$(find "$WORK_DIR/product/app" "$WORK_DIR/product/priv-app" \
    -mindepth 1 -maxdepth 1 -type d \
    \( -iname 'Bixby*' \
       -o -iname 'VoiceWakeUp*' \
       -o -iname 'UserManual*' \
       -o -iname 'WebManual*' \
       -o -iname 'STPlatform*' \
       -o -iname 'SmartMirroring*' \
       -o -iname 'SmartSwitch*' \
       -o -iname 'EasyMover*' \) \
    2>/dev/null | sed "s|$WORK_DIR/product/||g")"
