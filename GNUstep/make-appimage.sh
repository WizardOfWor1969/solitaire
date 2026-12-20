#!/bin/bash
#
# Package the GNUstep build of Solitaire.app as an AppImage.
# Run by "make appimage" from the top of the project, after "make".
#
# Everything the app needs that is not part of a normal Linux desktop goes
# in: the GNUstep libraries and their dependencies, the display backend,
# GNUstep's resources and the pasteboard and notification servers. The
# AppRun script points GNUstep at those copies, so a GNUstep installed on
# the host is never used.
#
# linuxdeploy (to collect libraries) and appimagetool (to pack the image)
# are downloaded into build/tools the first time.
#

set -euo pipefail

TOP="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="$TOP/build"
TOOLS="$BUILD/tools"
APPDIR="$BUILD/appimage/Solitaire.AppDir"
APP_SRC="$TOP/Solitaire App/Solitaire.app"

ARCH=x86_64
VERSION=4.0
OUTPUT="$BUILD/Solitaire-$VERSION-$ARCH.AppImage"

LINUXDEPLOY_URL="https://github.com/linuxdeploy/linuxdeploy/releases/download/continuous/linuxdeploy-$ARCH.AppImage"
APPIMAGETOOL_URL="https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-$ARCH.AppImage"

# The GNUstep the app was built against: where its system domain lives.
GS_LIBRARY="$(gnustep-config --variable=GNUSTEP_SYSTEM_LIBRARY)"
GS_TOOLS="$(gnustep-config --variable=GNUSTEP_SYSTEM_TOOLS)"
GUI_VERSION="$(ldd "$APP_SRC/Solitaire" | sed -n 's/.*libgnustep-gui\.so\.\([0-9.]*\) .*/\1/p')"
BASE_VERSION="$(ldd "$APP_SRC/Solitaire" | sed -n 's/.*libgnustep-base\.so\.\([0-9.]*\) .*/\1/p')"
# The backend is named after the gui version without dots: 0.31 -> 031.
BACK_NAME="libgnustep-back-$(echo "$GUI_VERSION" | tr -d .)"

die()
{
    echo "make-appimage: $*" >&2
    exit 1
}

[ -x "$APP_SRC/Solitaire" ] || die "build the app first (make)"
[ -n "$GUI_VERSION" ] && [ -n "$BASE_VERSION" ] || die "cannot tell which GNUstep the app uses"
[ -d "$GS_LIBRARY/Bundles/$BACK_NAME.bundle" ] || die "no backend at $GS_LIBRARY/Bundles/$BACK_NAME.bundle"

fetch()
{
    local url="$1" file="$TOOLS/$(basename "$1")"

    if [ ! -x "$file" ]
    then
        mkdir -p "$TOOLS"
        echo "Downloading $(basename "$file")"
        curl -fsSL --retry 3 -o "$file.part" "$url"
        mv "$file.part" "$file"
        chmod +x "$file"
    fi
    echo "$file"
}

LINUXDEPLOY="$(fetch "$LINUXDEPLOY_URL" | tail -1)"
APPIMAGETOOL="$(fetch "$APPIMAGETOOL_URL" | tail -1)"

# The tools are AppImages themselves; run them unpacked so FUSE is not needed.
export APPIMAGE_EXTRACT_AND_RUN=1

echo "Staging $APPDIR"
rm -rf "$APPDIR"
GS_DIR="$APPDIR/usr/lib/GNUstep"
mkdir -p "$APPDIR/usr/bin" "$GS_DIR/Applications" "$GS_DIR/Bundles" "$GS_DIR/Libraries"

cp -a "$APP_SRC" "$GS_DIR/Applications/"

# gnustep-make compiles with -g even without debug=yes; strip the app, the
# framework and the games in this copy only, so the build in the source
# tree keeps its symbols for debugging. (The GNUstep and system libraries
# added below come from distribution packages, already stripped.)
find "$GS_DIR/Applications/Solitaire.app" -type f -print0 |
    xargs -0 file -0 | awk -F'\0' '$2 ~ /ELF/ { printf "%s\0", $1 }' |
    xargs -0 strip --strip-unneeded

# Debian keeps much of the GNUstep system domain as symlinks into
# /usr/share and /etc/alternatives; copy what they point at.
cp -rL "$GS_LIBRARY/Bundles/$BACK_NAME.bundle" "$GS_DIR/Bundles/"
for sound in "$GS_LIBRARY"/Bundles/*.nssound
do
    [ -e "$sound" ] && cp -rL "$sound" "$GS_DIR/Bundles/"
done
# The gui reads and writes RTF (the Help window) through these plug-ins.
cp -rL "$GS_LIBRARY/Bundles/TextConverters" "$GS_DIR/Bundles/"
for lib in "gnustep-base/Versions/$BASE_VERSION" "gnustep-gui/Versions/$GUI_VERSION"
do
    mkdir -p "$GS_DIR/Libraries/$lib"
    cp -rL "$GS_LIBRARY/Libraries/$lib/Resources" "$GS_DIR/Libraries/$lib/"
done
# Images holds GNUstep's own control artwork (radio buttons, check boxes,
# arrows); Sounds the system sounds it plays by name, such as the beep.
for dir in ColorPickers Colors Images KeyBindings PostScript Sounds
do
    [ -e "$GS_LIBRARY/$dir" ] && cp -rL "$GS_LIBRARY/$dir" "$GS_DIR/"
done

# The pasteboard server (card dragging goes through the pasteboard) and the
# distributed notification server, which GNUstep starts on demand.
cp -L "$GS_TOOLS/gpbs" "$GS_TOOLS/gdnc" "$APPDIR/usr/bin/"

cp "$TOP/GNUstep/AppRun" "$APPDIR/AppRun"
chmod +x "$APPDIR/AppRun"

cat > "$APPDIR/solitaire.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Solitaire
Comment=Solitaire card games
Exec=Solitaire
Icon=solitaire
Categories=Game;CardGame;
Terminal=false
EOF

# The 256x256 PNG inside the Mac icon ('ic08' entry) is the AppImage icon.
python3 -I - "$TOP/Solitaire App/Solitaire/Solitaire.icns" "$APPDIR/solitaire.png" <<'EOF'
import struct, sys
data = open(sys.argv[1], 'rb').read()
offset = 8
while offset < len(data):
    kind, length = data[offset:offset + 4], struct.unpack('>I', data[offset + 4:offset + 8])[0]
    if kind == b'ic08':
        open(sys.argv[2], 'wb').write(data[offset + 8:offset + length])
        sys.exit(0)
    offset += length
sys.exit('no 256x256 icon in ' + sys.argv[1])
EOF
ln -s solitaire.png "$APPDIR/.DirIcon"

echo "Collecting libraries"
DEPS_ONLY=()
while IFS= read -r -d '' elf
do
    DEPS_ONLY+=(--deploy-deps-only "$elf")
done < <(find "$APPDIR/usr/bin" "$GS_DIR" -type f -print0 |
         xargs -0 file -0 | awk -F'\0' '$2 ~ /ELF/ { printf "%s\0", $1 }')

# The game bundles find SolitaireKit through the app; tell linuxdeploy too.
# SolitaireKit itself stays only in the app: GNUstep finds the framework's
# card pictures from where the library was loaded. A library the host
# preloads (LD_PRELOAD) would otherwise look like a dependency.
KIT_LIB="$GS_DIR/Applications/Solitaire.app/Frameworks/SolitaireKit.framework/Versions/Current"
env -u LD_PRELOAD \
LD_LIBRARY_PATH="$KIT_LIB${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
"$LINUXDEPLOY" --appdir "$APPDIR" "${DEPS_ONLY[@]}" \
    --exclude-library 'libSolitaireKit.so*' \
    --desktop-file "$APPDIR/solitaire.desktop" \
    --icon-file "$APPDIR/solitaire.png" \
    --custom-apprun "$TOP/GNUstep/AppRun"

echo "Packing $OUTPUT"
rm -f "$OUTPUT"
ARCH="$ARCH" "$APPIMAGETOOL" --no-appstream "$APPDIR" "$OUTPUT"
echo "Built $OUTPUT"
