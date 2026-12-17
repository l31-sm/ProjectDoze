# Target device image - manual PNG when the firmware does not provide DeviceImage.png

# Resolve the project root so relative output paths always point to k4_un1ca/out,
# never to the mod's current working directory.
if [ -n "${ANDROID_BUILD_TOP:-}" ] && [ -d "$ANDROID_BUILD_TOP" ]; then
    PROJECT_ROOT="$(cd "$ANDROID_BUILD_TOP" && pwd -P)"
elif PROJECT_ROOT="$(git -C "${MODPATH:-$PWD}" rev-parse --show-toplevel 2>/dev/null)" && [ -n "$PROJECT_ROOT" ]; then
    :
else
    # Fallback: walk upward from MODPATH (or the current directory) looking
    # for the repository root.
    SEARCH_DIR="$(cd "${MODPATH:-$PWD}" 2>/dev/null && pwd -P)"
    PROJECT_ROOT=""
    while [ -n "$SEARCH_DIR" ] && [ "$SEARCH_DIR" != "/" ]; do
        if [ -d "$SEARCH_DIR/out" ] && { [ -d "$SEARCH_DIR/unica" ] || [ -d "$SEARCH_DIR/prebuilts" ] || [ -f "$SEARCH_DIR/build.sh" ]; }; then
            PROJECT_ROOT="$SEARCH_DIR"
            break
        fi
        SEARCH_DIR="$(dirname "$SEARCH_DIR")"
    done
fi

if [ -z "${PROJECT_ROOT:-}" ]; then
    LOG "- ERROR: could not determine k4_un1ca project root"
    return 1
fi

if [ -z "${TARGET_DIR:-}" ]; then
    TARGET_DIR="$PROJECT_ROOT/out/target/${TARGET_CODENAME}"
elif [ "${TARGET_DIR#/}" = "$TARGET_DIR" ]; then
    TARGET_DIR="$PROJECT_ROOT/$TARGET_DIR"
fi

IMAGE_SRC="$MODPATH/images/${TARGET_CODENAME}.png"
IMAGE_DST="$TARGET_DIR/work_dir/system/system/etc/DeviceImage.png"
SMALI_SAMSUNG="$APKTOOL_DIR/system/priv-app/SecSettings/SecSettings.apk/smali_classes3/com/samsung/android/settings/deviceinfo/aboutphone/DeviceImageFileUtils.smali"
SMALI_AOSP="$APKTOOL_DIR/system/priv-app/Settings/Settings.apk/smali_classes3/com/android/settings/deviceinfo/aboutphone/DeviceImageFileUtils.smali"

if [ ! -f "$IMAGE_SRC" ]; then
    LOG "- Target image not found, skipping mod"
    return 0
fi

LOG "- Using target image for $TARGET_CODENAME"

mkdir -p "$(dirname "$IMAGE_DST")" || {
    LOG "- ERROR: could not create DeviceImage destination directory"
    return 1
}
cp -f "$IMAGE_SRC" "$IMAGE_DST" || {
    LOG "- ERROR: could not copy target image to $IMAGE_DST"
    return 1
}

FS_CONFIG="$PROJECT_ROOT/out/target/${TARGET_CODENAME}/work_dir/configs/fs_config-system"
FILE_CONTEXT="$PROJECT_ROOT/out/target/${TARGET_CODENAME}/work_dir/configs/file_context-system"

if [ ! -f "$FS_CONFIG" ]; then
    LOG "- ERROR: fs_config-system not found: $FS_CONFIG"
    return 1
fi

if [ ! -f "$FILE_CONTEXT" ]; then
    LOG "- ERROR: file_context-system not found: $FILE_CONTEXT"
    return 1
fi

FS_ENTRY="system/etc/DeviceImage.png 0 0 644 capabilities=0x0"
FC_ENTRY="/system/etc/DeviceImage.png u:object_r:system_file:s0"

if ! grep -qxF "$FS_ENTRY" "$FS_CONFIG"; then
    printf '%s\n' "$FS_ENTRY" >> "$FS_CONFIG" || return 1
    sort -o "$FS_CONFIG" "$FS_CONFIG" || return 1
fi

if ! grep -qxF "$FC_ENTRY" "$FILE_CONTEXT"; then
    printf '%s\n' "$FC_ENTRY" >> "$FILE_CONTEXT" || return 1
    sort -o "$FILE_CONTEXT" "$FILE_CONTEXT" || return 1
fi

for SMALI in "$SMALI_SAMSUNG" "$SMALI_AOSP"; do
    [ -f "$SMALI" ] || continue

    python3 - "$SMALI" <<'PY'
import pathlib
import re
import sys

path = pathlib.Path(sys.argv[1])
try:
    lines = path.read_text(encoding="utf-8").splitlines()
except (OSError, UnicodeError) as exc:
    print(f"ERROR: cannot read {path}: {exc}", file=sys.stderr)
    sys.exit(1)

# Find the exact method and its complete body.
method_start = next(
    (i for i, line in enumerate(lines)
     if re.match(r"\s*\.method\b.*\bgetImageFilePath\s*\(", line)),
    None,
)
if method_start is None:
    print(f"method getImageFilePath() not found in {path}; skipped")
    sys.exit(0)

method_end = next(
    (i for i in range(method_start + 1, len(lines))
     if re.match(r"\s*\.end method\b", lines[i])),
    None,
)
if method_end is None:
    print(f"ERROR: unterminated getImageFilePath() in {path}", file=sys.stderr)
    sys.exit(1)

method = lines[method_start:method_end + 1]
method_header = method[0]

# This patch returns a String path, so reject unexpected method signatures.
if not re.search(r"\)Ljava/lang/String;\s*$", method_header):
    print(f"method has an unexpected return type in {path}; skipped")
    sys.exit(0)

# Idempotency check is deliberately limited to this method.
if any("/system/etc/DeviceImage.png" in line for line in method):
    print(f"already patched {path}")
    sys.exit(0)

# Locate the register declaration and calculate the original local-register count.
reg_index = next(
    (i for i, line in enumerate(method)
     if re.match(r"\s*\.(locals|registers)\s+\d+\s*(?:#.*)?$", line)),
    None,
)
if reg_index is None:
    print(f"ERROR: .locals/.registers declaration not found in {path}", file=sys.stderr)
    sys.exit(1)

reg_match = re.match(r"\s*\.(locals|registers)\s+(\d+)", method[reg_index])
reg_kind, declared_count = reg_match.group(1), int(reg_match.group(2))

# Count parameter words from the method prototype (J and D occupy two words).
prototype = method_header.split("->", 1)[-1]
params = re.search(r"\((.*?)\)", prototype)
if params is None:
    print(f"ERROR: cannot parse method prototype in {path}", file=sys.stderr)
    sys.exit(1)

param_words = 0
signature = params.group(1)
i = 0
while i < len(signature):
    while i < len(signature) and signature[i] == '[':
        i += 1
    if i >= len(signature):
        break
    kind = signature[i]
    if kind == 'L':
        end = signature.find(';', i)
        if end < 0:
            print(f"ERROR: malformed object parameter in {path}", file=sys.stderr)
            sys.exit(1)
        i = end + 1
        param_words += 1
    elif kind in "ZBSCIF":
        i += 1
        param_words += 1
    elif kind in "JD":
        i += 1
        param_words += 2
    else:
        print(f"ERROR: unknown parameter type {kind!r} in {path}", file=sys.stderr)
        sys.exit(1)

is_static = bool(re.search(r"(?:^|\s)static(?:\s|$)", method_header))
if not is_static:
    param_words += 1  # 'this'

old_locals = declared_count if reg_kind == "locals" else declared_count - param_words
if old_locals < 0:
    print(f"ERROR: invalid register count in {path}", file=sys.stderr)
    sys.exit(1)

# Reserve three NEW locals, rather than overwriting registers used by the method.
new_locals = old_locals + 3
if reg_kind == "locals":
    method[reg_index] = re.sub(r"(\.locals\s+)\d+", rf"\g<1>{new_locals}", method[reg_index])
else:
    method[reg_index] = re.sub(r"(\.registers\s+)\d+", rf"\g<1>{declared_count + 3}", method[reg_index])

# Increasing locals moves the physical v-register numbers for parameters.
# Convert old explicit v-parameter references to stable p-register aliases.
def convert_parameter_registers(line: str) -> str:
    # Do not rewrite register-like text inside quoted strings or comments.
    out = []
    quoted = False
    escaped = False
    code_end = len(line)
    for pos, char in enumerate(line):
        if not quoted and char == '#':
            code_end = pos
            break
        if char == '"' and not escaped:
            quoted = not quoted
        if char == '\\' and not escaped:
            escaped = True
        else:
            escaped = False
    code, comment = line[:code_end], line[code_end:]
    parts = re.split(r'("(?:\\.|[^"\\])*")', code)
    for n, part in enumerate(parts):
        if n % 2 == 0:
            def replace(match):
                register = int(match.group(1))
                if old_locals <= register < old_locals + param_words:
                    return f"p{register - old_locals}"
                return match.group(0)
            parts[n] = re.sub(r"(?<![A-Za-z0-9_])v(\d+)(?![A-Za-z0-9_])", replace, part)
    return "".join(parts) + comment

# Only original method lines are converted; the injected code uses the new locals.
for index in range(reg_index + 1, len(method)):
    method[index] = convert_parameter_registers(method[index])

# Pick a label that cannot collide with an existing label in this method.
label = ":cond_device_image_missing"
number = 0
while any(re.match(r"\s*" + re.escape(label) + r"\s*$", line) for line in method):
    number += 1
    label = f":cond_device_image_missing_{number}"

# The three newly allocated locals are at old_locals..old_locals+2.
v_file, v_path, v_exists = (f"v{old_locals + n}" for n in range(3))
injection = [
    f"    new-instance {v_file}, Ljava/io/File;",
    f'    const-string {v_path}, "/system/etc/DeviceImage.png"',
    f"    invoke-direct {{{v_file}, {v_path}}}, Ljava/io/File;-><init>(Ljava/lang/String;)V",
    f"    invoke-virtual {{{v_file}}}, Ljava/io/File;->exists()Z",
    f"    move-result {v_exists}",
    f"    if-eqz {v_exists}, {label}",
    f"    return-object {v_path}",
    f"    {label}",
]

# Insert immediately after the register declaration, before the original method body.
method[reg_index + 1:reg_index + 1] = injection
lines[method_start:method_end + 1] = method

try:
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")
except OSError as exc:
    print(f"ERROR: cannot write {path}: {exc}", file=sys.stderr)
    sys.exit(1)

print(f"   - Patched {path} (reserved 3 new locals; preserved original registers)")
PY
    PATCH_STATUS=$?
    if [ "$PATCH_STATUS" -ne 0 ]; then
        LOG "- ERROR: failed to patch $SMALI"
        return "$PATCH_STATUS"
    fi
done

LOG "- Target device image mod done for $TARGET_CODENAME"
return 0
