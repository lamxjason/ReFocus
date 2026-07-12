#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: Tools/Release/build-xcode-from-temp-copy.sh [--list] [--ios] [--physical-ios] [--macos] [--all]

Copies the Xcode project and build source roots to a fresh /tmp path before
invoking xcodebuild. This avoids the Documents/File Provider NSFileCoordinator
hang seen when xcodebuild reads ReFocus.xcodeproj in-place, without walking
generated QA artifacts or repo metadata.

Options:
  --list    Run xcodebuild -list in the temporary copy.
  --ios     Build the ReFocus scheme for the iOS Simulator.
  --physical-ios
            Build the ReFocus scheme for a signed physical iOS destination.
            Requires REFOCUS_PHYSICAL_IOS_DESTINATION.
  --macos   Build the ReFocus scheme for macOS with CODE_SIGNING_ALLOWED=NO.
  --all     Run --list, --ios, and --macos.
  -h, --help

Environment:
  REFOCUS_XCODE_SCHEME            Scheme name. Default: ReFocus
  REFOCUS_IOS_DESTINATION         Default: platform=iOS Simulator,name=iPhone 17
  REFOCUS_PHYSICAL_IOS_DESTINATION
                                  Example: platform=iOS,id=<physical-device-id>
  REFOCUS_MACOS_DESTINATION       Default: platform=macOS
  REFOCUS_XCODEBUILD_BIN          Default: xcodebuild from PATH, or /usr/bin/xcodebuild
  REFOCUS_XCODE_COPY_TOOL         Default: ditto when available, otherwise rsync.
  REFOCUS_XCODE_COPY_TIMEOUT_SECONDS
                                  Per-source-root copy timeout. Default: 120
  REFOCUS_XCODE_TMP_PARENT        Parent temp dir. Default: /tmp
  REFOCUS_DERIVED_DATA_ROOT       Parent for DerivedData. Default: /tmp
EOF
}

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PROJECT="ReFocus.xcodeproj"
SCHEME="${REFOCUS_XCODE_SCHEME:-ReFocus}"
IOS_DESTINATION="${REFOCUS_IOS_DESTINATION:-platform=iOS Simulator,name=iPhone 17}"
PHYSICAL_IOS_DESTINATION="${REFOCUS_PHYSICAL_IOS_DESTINATION:-}"
MACOS_DESTINATION="${REFOCUS_MACOS_DESTINATION:-platform=macOS}"
XCODEBUILD_BIN="${REFOCUS_XCODEBUILD_BIN:-$(command -v xcodebuild 2>/dev/null || true)}"
if [[ -z "$XCODEBUILD_BIN" && -x /usr/bin/xcodebuild ]]; then
  XCODEBUILD_BIN="/usr/bin/xcodebuild"
fi
TMP_PARENT="${REFOCUS_XCODE_TMP_PARENT:-/tmp}"
DERIVED_ROOT="${REFOCUS_DERIVED_DATA_ROOT:-/tmp}"
COPY_TIMEOUT_SECONDS="${REFOCUS_XCODE_COPY_TIMEOUT_SECONDS:-120}"

if [[ -z "$XCODEBUILD_BIN" ]]; then
  echo "xcodebuild was not found. Set REFOCUS_XCODEBUILD_BIN=/path/to/xcodebuild." >&2
  exit 2
fi

run_list=0
run_ios=0
run_physical_ios=0
run_macos=0

if [[ $# -eq 0 ]]; then
  run_list=1
fi

while [[ $# -gt 0 ]]; do
  case "$1" in
    --list)
      run_list=1
      ;;
    --ios)
      run_ios=1
      ;;
    --physical-ios)
      run_physical_ios=1
      ;;
    --macos)
      run_macos=1
      ;;
    --all)
      run_list=1
      run_ios=1
      run_macos=1
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
  shift
done

COPY_ROOT="$(mktemp -d "${TMP_PARENT%/}/refocus-xcode-unblocked.XXXXXX")"
COPY_TOOL="${REFOCUS_XCODE_COPY_TOOL:-}"

if [[ -z "$COPY_TOOL" ]]; then
  if [[ -x /usr/bin/ditto ]]; then
    COPY_TOOL="ditto"
  elif command -v rsync >/dev/null 2>&1 || [[ -x /usr/bin/rsync ]]; then
    COPY_TOOL="rsync"
  else
    echo "No source copy tool found. Install ditto or rsync, or set REFOCUS_XCODE_COPY_TOOL." >&2
    exit 2
  fi
fi

echo "Copying ReFocus to temp source: $COPY_ROOT"
echo "Copy tool: $COPY_TOOL"
echo "Copy timeout: ${COPY_TIMEOUT_SECONDS}s per root"
copy_paths=(
  "Package.swift"
  "ReFocus.xcodeproj"
  "ReFocus"
  "ReFocusActivityReport"
  "ReFocusContentBlocker"
  "ReFocusDeviceMonitor"
  "ReFocusNetworkFilter"
  "ReFocusShield"
  "ReFocusWidget"
)

run_copy_with_timeout() {
  local timeout_seconds="$1"
  shift

  "$@" &
  local copy_pid=$!
  (
    sleep "$timeout_seconds"
    if kill -0 "$copy_pid" 2>/dev/null; then
      kill "$copy_pid" 2>/dev/null || true
      sleep 2
      kill -9 "$copy_pid" 2>/dev/null || true
    fi
  ) &
  local timeout_pid=$!

  local status=0
  wait "$copy_pid" || status=$?
  kill "$timeout_pid" >/dev/null 2>&1 || true
  wait "$timeout_pid" 2>/dev/null || true

  if [[ "$status" -eq 137 || "$status" -eq 143 ]]; then
    echo "Copy timed out after ${timeout_seconds}s: $*" >&2
    return 124
  fi

  return "$status"
}

copy_source_path() {
  local path="$1"
  local source="$ROOT/$path"
  local destination="$COPY_ROOT/$path"

  case "$COPY_TOOL" in
    ditto)
      run_copy_with_timeout "$COPY_TIMEOUT_SECONDS" /usr/bin/ditto --norsrc "$source" "$destination"
      ;;
    rsync)
      local rsync_bin
      rsync_bin="$(command -v rsync 2>/dev/null || true)"
      if [[ -z "$rsync_bin" && -x /usr/bin/rsync ]]; then
        rsync_bin="/usr/bin/rsync"
      fi
      if [[ -z "$rsync_bin" ]]; then
        echo "rsync was requested but was not found." >&2
        exit 2
      fi
      run_copy_with_timeout "$COPY_TIMEOUT_SECONDS" "$rsync_bin" -a --exclude ".DS_Store" "$source" "$COPY_ROOT"/
      ;;
    *)
      echo "Unsupported REFOCUS_XCODE_COPY_TOOL: $COPY_TOOL. Use ditto or rsync." >&2
      exit 2
      ;;
  esac
}

for path in "${copy_paths[@]}"; do
  if [[ -e "$ROOT/$path" ]]; then
    echo "  $path"
    copy_source_path "$path"
  fi
done

cd "$COPY_ROOT"

run() {
  echo
  echo "+ $*"
  "$@"
}

if [[ "$run_list" -eq 1 ]]; then
  run "$XCODEBUILD_BIN" -list -project "$PROJECT"
fi

if [[ "$run_ios" -eq 1 ]]; then
  run "$XCODEBUILD_BIN" \
    -scheme "$SCHEME" \
    -destination "$IOS_DESTINATION" \
    -derivedDataPath "$DERIVED_ROOT/refocus-dd-temp-ios" \
    build
fi

if [[ "$run_physical_ios" -eq 1 ]]; then
  if [[ -z "$PHYSICAL_IOS_DESTINATION" ]]; then
    echo "REFOCUS_PHYSICAL_IOS_DESTINATION is required for --physical-ios." >&2
    echo "Example: REFOCUS_PHYSICAL_IOS_DESTINATION='platform=iOS,id=<physical-device-id>' $0 --physical-ios" >&2
    exit 2
  fi

  run "$XCODEBUILD_BIN" \
    -scheme "$SCHEME" \
    -destination "$PHYSICAL_IOS_DESTINATION" \
    -derivedDataPath "$DERIVED_ROOT/refocus-dd-temp-physical-ios" \
    build
fi

if [[ "$run_macos" -eq 1 ]]; then
  run "$XCODEBUILD_BIN" \
    -scheme "$SCHEME" \
    -destination "$MACOS_DESTINATION" \
    -derivedDataPath "$DERIVED_ROOT/refocus-dd-temp-macos" \
    CODE_SIGNING_ALLOWED=NO \
    build
fi

echo
echo "Temp source copy kept at: $COPY_ROOT"
