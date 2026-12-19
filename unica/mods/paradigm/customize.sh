# shellcheck disable=SC2034
# Prebuilt-only staging for the S22/S23 adaptation.
# QPR2 checks, source/target validation, patches, feature flags, downloads,
# property changes and destructive removals are intentionally disabled.
SKIPUNZIP=1

LOG_STEP_IN "- Staging Samsung S25+ (pa2qxxx-sdk37-full) prebuilts"

# === PHASE 1 (ACTIVE): Safe assets & S25+ SDK 37 exclusives ===

# 2025 / S25+ audio assets
ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" \
    "system/hidden/INTERNAL_SDCARD/Music/Samsung/Over_the_Horizon.m4a" 0 0 644 "u:object_r:system_file:s0"
ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/etc/ringtones_count_list.txt" 0 0 644 "u:object_r:system_file:s0"
ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/media/audio/notifications" 0 0 755 "u:object_r:system_file:s0"
ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/media/audio/ringtones" 0 0 755 "u:object_r:system_file:s0"
ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" \
    "system/media/audio/ui/Media_preview_Over_the_horizon.ogg" 0 0 644 "u:object_r:system_file:s0"

# Adaptive colour tone prebuilts (SDK 37)
ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/etc/permissions/privapp-permissions-com.samsung.android.sead.xml" 0 0 644 "u:object_r:system_file:s0"
ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/priv-app/EnvironmentAdaptiveDisplay/EnvironmentAdaptiveDisplay.apk" 0 0 644 "u:object_r:system_file:s0"

# SketchBook prebuilt (SDK 37)
ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/app/SketchBook/SketchBook.apk" 0 0 644 "u:object_r:system_file:s0"

# Now Brief (Moments) prebuilts (SDK 37)
ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/etc/default-permissions/default-permissions-com.samsung.android.app.moments.xml" 0 0 644 "u:object_r:system_file:s0"
ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/etc/permissions/privapp-permissions-com.samsung.android.app.moments.xml" 0 0 644 "u:object_r:system_file:s0"
ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/etc/sysconfig/moments.xml" 0 0 644 "u:object_r:system_file:s0"
ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/priv-app/Moments/Moments.apk" 0 0 644 "u:object_r:system_file:s0"

# SemanticSearchCore-Stub (SDK 37)
ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/priv-app/SemanticSearchCore-Stub/SemanticSearchCore-Stub.apk" 0 0 644 "u:object_r:system_file:s0"

# === PHASE 2 (COMMENTED FOR STABLE BOOT FIRST - UNCOMMENT IN STAGES AFTER BOOT) ===

# [Stage 2A] Media Context Analyzer (a56xnaxx generic .tflite models - S25+ uses incompatible SM8750 SNPE .dlc)
# ADD_TO_WORK_DIR "a56xnaxx" "system" "system/etc/mediacontextanalyzer/Detection.tflite" 0 0 644 "u:object_r:system_file:s0"
# ADD_TO_WORK_DIR "a56xnaxx" "system" "system/etc/mediacontextanalyzer/human-pet-det_SR-V131.tflite" 0 0 644 "u:object_r:system_file:s0"
# ADD_TO_WORK_DIR "a56xnaxx" "system" "system/etc/mediacontextanalyzer/human-pet-pose_SR-V200.tflite" 0 0 644 "u:object_r:system_file:s0"
# ADD_TO_WORK_DIR "a56xnaxx" "system" "system/etc/mediacontextanalyzer/Keyword.tflite" 0 0 644 "u:object_r:system_file:s0"
# ADD_TO_WORK_DIR "a56xnaxx" "system" "system/etc/mediacontextanalyzer/keyword-classification_SR-V031.tflite" 0 0 644 "u:object_r:system_file:s0"
# ADD_TO_WORK_DIR "a56xnaxx" "system" "system/lib64/libcontextanalyzer_jni.media.samsung.so" 0 0 644 "u:object_r:system_lib_file:s0"
# ADD_TO_WORK_DIR "a56xnaxx" "system" "system/lib64/libmediacontextanalyzer.so" 0 0 644 "u:object_r:system_lib_file:s0"
# ADD_TO_WORK_DIR "a56xnaxx" "system" "system/lib64/libvideo-highlight-arm64-v8a.so" 0 0 644 "u:object_r:system_lib_file:s0"

# [Stage 2B] Audio Eraser & Video Editor cohort (S25+ SDK 37 - SM-S918B base already ships working native libs)
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/etc/audio_ae_intervals.conf" 0 0 644 "u:object_r:system_file:s0"
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/etc/fastScanner.tflite" 0 0 644 "u:object_r:system_file:s0"
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/etc/mss_v0.23.0_VMWO_2_fp32.sorione" 0 0 644 "u:object_r:system_file:s0"
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/etc/public.libraries-audio.samsung.txt" 0 0 644 "u:object_r:system_file:s0"
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/lib64/libmediasndk.mediacore.samsung.so" 0 0 644 "u:object_r:system_lib_file:s0"
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/lib64/libmediasndk.so" 0 0 644 "u:object_r:system_lib_file:s0"
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/lib64/libmultisourceseparator.audio.samsung.so" 0 0 644 "u:object_r:system_lib_file:s0"
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/lib64/libmultisourceseparator.so" 0 0 644 "u:object_r:system_lib_file:s0"
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/lib64/libsbs.so" 0 0 644 "u:object_r:system_lib_file:s0"
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/lib64/libtensorflowlite_gpu_delegate.so" 0 0 644 "u:object_r:system_lib_file:s0"
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/lib64/libveframework.videoeditor.samsung.so" 0 0 644 "u:object_r:system_lib_file:s0"

# [Stage 2C] SamsungSmartSuggestions & MediaSearch overrides (SM-S918B One UI 9 base already ships native SDK 37 versions)
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/etc/default-permissions/default-permissions-com.samsung.android.smartsuggestions.xml" 0 0 644 "u:object_r:system_file:s0"
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/etc/permissions/privapp-permissions-com.samsung.android.smartsuggestions.xml" 0 0 644 "u:object_r:system_file:s0"
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/etc/sysconfig/preinstalled-packages-com.samsung.android.smartsuggestions.xml" 0 0 644 "u:object_r:system_file:s0"
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/etc/sysconfig/samsungsmartsuggestions.xml" 0 0 644 "u:object_r:system_file:s0"
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/priv-app/SamsungSmartSuggestions/SamsungSmartSuggestions.apk" 0 0 644 "u:object_r:system_file:s0"
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/etc/default-permissions/default-permissions-com.samsung.mediasearch.xml" 0 0 644 "u:object_r:system_file:s0"
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/etc/permissions/privapp-permissions-com.samsung.mediasearch.xml" 0 0 644 "u:object_r:system_file:s0"
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/etc/sysconfig/preinstalled-packages-com.samsung.mediasearch.xml" 0 0 644 "u:object_r:system_file:s0"
# ADD_TO_WORK_DIR "pa2qxxx-sdk37-full" "system" "system/priv-app/MediaSearch/MediaSearch.apk" 0 0 644 "u:object_r:system_file:s0"

# [Skipped] Pet Detector vendor files: identical MD5 to SM-S918B base; keeping b0q vendor untouched.

LOG_STEP_OUT
