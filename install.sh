#!/usr/bin/env bash
#
# s&box Claude Bridge Installer (Linux/WSL/Mac)
#
# Installs the bridge into your project's Editor/ClaudeBridge folder (s&box 26.12
# removed the library system; Libraries/ is no longer compiled). Never put it in
# s&box's global addons folder.
#
# Usage:
#   ./install.sh                                 # Auto-detects single project
#   ./install.sh /path/to/your/sbox/project      # Explicit project path
#   ./install.sh --list                          # List projects, then exit
#   ./install.sh --remove-stale                  # Also delete old wrong-location installs
#   ./install.sh --lean                          # Verification tools only (see sbox-bridge-addon/lean-exclude.txt)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ADDON_SOURCE="$SCRIPT_DIR/sbox-bridge-addon"
PROJECTS_ROOT="${HOME}/Documents/s&box projects"

REMOVE_STALE=0
LIST_ONLY=0
LEAN=0
PROJECT_PATH=""

for arg in "$@"; do
    case "$arg" in
        --remove-stale) REMOVE_STALE=1 ;;
        --list)         LIST_ONLY=1 ;;
        --lean)         LEAN=1 ;;
        -*)             echo "Unknown flag: $arg" >&2; exit 1 ;;
        *)              PROJECT_PATH="$arg" ;;
    esac
done

echo ""
echo "=== s&box Claude Bridge Installer ==="
echo ""

# ── List mode ─────────────────────────────────────────────────────
if [[ "$LIST_ONLY" -eq 1 ]]; then
    if [[ ! -d "$PROJECTS_ROOT" ]]; then
        echo "No projects directory at: $PROJECTS_ROOT"
        exit 1
    fi
    echo "Projects under $PROJECTS_ROOT :"
    for d in "$PROJECTS_ROOT"/*/; do
        [[ -d "$d" ]] || continue
        if compgen -G "$d"*.sbproj > /dev/null; then
            echo "  $(basename "$d")"
        fi
    done
    exit 0
fi

# ── Auto-detect project if none was given ─────────────────────────
if [[ -z "$PROJECT_PATH" ]]; then
    if [[ ! -d "$PROJECTS_ROOT" ]]; then
        echo "Could not find $PROJECTS_ROOT"
        echo "Pass a project explicitly:  ./install.sh /path/to/project"
        exit 1
    fi
    candidates=()
    for d in "$PROJECTS_ROOT"/*/; do
        [[ -d "$d" ]] || continue
        if compgen -G "${d}*.sbproj" > /dev/null; then
            candidates+=("$d")
        fi
    done
    if [[ "${#candidates[@]}" -eq 0 ]]; then
        echo "No s&box projects found under $PROJECTS_ROOT"
        exit 1
    fi
    if [[ "${#candidates[@]}" -eq 1 ]]; then
        PROJECT_PATH="${candidates[0]%/}"
        echo "Auto-detected project: $(basename "$PROJECT_PATH")"
    else
        echo "Multiple projects found — specify one:"
        for c in "${candidates[@]}"; do echo "  $c"; done
        exit 1
    fi
fi

# ── Validate ─────────────────────────────────────────────────────
if [[ ! -d "$PROJECT_PATH" ]]; then
    echo "Project path not found: $PROJECT_PATH"
    exit 1
fi
PROJECT_PATH="$(cd "$PROJECT_PATH" && pwd)"  # absolute: the copy below runs from another folder
if ! compgen -G "$PROJECT_PATH/*.sbproj" > /dev/null; then
    echo "No .sbproj in: $PROJECT_PATH"
    echo "Doesn't look like an s&box project folder."
    exit 1
fi

echo "Project: $(basename "$PROJECT_PATH")"
echo "Path:    $PROJECT_PATH"
echo ""

# ── Confirm addon source ─────────────────────────────────────────
ADDON_EDITOR="$ADDON_SOURCE/Editor"
[[ -f "$ADDON_EDITOR/MyEditorMenu.cs" ]] || { echo "Missing: $ADDON_EDITOR/MyEditorMenu.cs"; exit 1; }

# ── Install into <Project>/Editor/ClaudeBridge/ ───────────────────
# s&box 26.12 removed the library system: Libraries/ is no longer compiled. The project's own
# Editor/ folder (its editor project, subfolders included) is where editor code compiles now.
EDITOR_ROOT="$PROJECT_PATH/Editor"
DEST_DIR="$EDITOR_ROOT/ClaudeBridge"

# A second bridge copy anywhere else under Editor/ would compile twice (ambiguity errors, and
# then none of the project's code loads). Refuse rather than guess which to delete.
if [[ -d "$EDITOR_ROOT" ]]; then
    OTHER_COPIES="$(find "$EDITOR_ROOT" -name MyEditorMenu.cs -not -path "$DEST_DIR/*")"
    if [[ -n "$OTHER_COPIES" ]]; then
        echo "Another copy of the bridge is already in this project's Editor folder:"
        echo "$OTHER_COPIES" | while read -r f; do echo "  $(dirname "$f")"; done
        echo "Delete that folder (or move it out of the project), then re-run."
        exit 1
    fi
fi

# Replace the folder wholesale so files removed upstream don't linger and compile.
rm -rf "$DEST_DIR"
mkdir -p "$DEST_DIR"
(cd "$ADDON_EDITOR" && find . -name '*.cs' -not -path '*/bin/*' -not -path '*/obj/*' -print0 \
    | while IFS= read -r -d '' f; do mkdir -p "$DEST_DIR/$(dirname "$f")"; cp -f "$f" "$DEST_DIR/$f"; done)
if [[ "$LEAN" -eq 1 ]]; then
    # Lean: drop the scene-building toolset wrappers; handlers stay, the tools just aren't exposed.
    grep -v '^#' "$ADDON_SOURCE/lean-exclude.txt" | while read -r f; do [[ -n "$f" ]] && rm -f "$DEST_DIR/Mcp/$f"; done
    echo "Lean install: scene-building toolsets left out (re-run without --lean for all tools)."
fi
echo "Installed $(find "$DEST_DIR" -name '*.cs' | wc -l | tr -d ' ') files into $DEST_DIR"
echo ""

# ── Disable a stale Libraries/ copy ───────────────────────────────
# 26.12 ignores Libraries/, but an older engine would compile it next to Editor/ClaudeBridge and
# fail on duplicate types. Renaming the .sbproj disables it on every engine and deletes nothing.
for lib in "$PROJECT_PATH"/Libraries/*claudebridge*/; do
    [[ -d "$lib" ]] || continue
    for sbproj in "$lib"*.sbproj; do
        [[ -f "$sbproj" ]] || continue
        mv "$sbproj" "$sbproj.disabled"
        echo "Disabled old library copy: ${lib%/} (safe to delete that folder)"
    done
done
# ── Check for old wrong-location installs ─────────────────────────
declare -a CANDIDATES
CANDIDATES=(
    "$HOME/.steam/steam/steamapps/common/sbox/addons/sbox-bridge-addon"
    "$HOME/.local/share/Steam/steamapps/common/sbox/addons/sbox-bridge-addon"
    "/mnt/c/Program Files (x86)/Steam/steamapps/common/sbox/addons/sbox-bridge-addon"
)
BAD_INSTALLS=()
for p in "${CANDIDATES[@]}"; do
    [[ -d "$p" ]] && BAD_INSTALLS+=("$p")
done
if [[ "${#BAD_INSTALLS[@]}" -gt 0 ]]; then
    echo "Found prior install(s) in s&box's global addons folder (these never compile):"
    for p in "${BAD_INSTALLS[@]}"; do echo "  $p"; done
    if [[ "$REMOVE_STALE" -eq 1 ]]; then
        for p in "${BAD_INSTALLS[@]}"; do
            rm -rf "$p"
            echo "Removed: $p"
        done
    else
        echo "Re-run with --remove-stale to delete them."
    fi
    echo ""
fi

echo "Installation successful."
echo ""
echo "Next steps:"
echo "  1. With the project open in s&box, the editor recompiles the Editor folder by itself."
echo "     If the bridge tools don't appear, restart the editor once."
echo "  2. Connect Claude Code (one-time), either the plugin:"
echo "       /plugin marketplace add LouSputthole/Sbox-Claude"
echo "       /plugin install sbox-claude"
echo "     or manually:  claude mcp add sbox -- npx -y sbox-mcp-server@3.0.1 --cli"
echo "  3. Start Claude Code in the project folder and ask: 'check the bridge status'"
echo ""
echo "If the bridge tools are missing, ask for compile_status (or the lifeline's"
echo "get_compile_errors), or look in <sbox>/logs/sbox-dev.log for compile errors."
