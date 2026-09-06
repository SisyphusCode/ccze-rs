#!/bin/sh
set -eu

strict=${1:-}
idris2_cmd=${IDRIS2:-idris2}
agda_cmd=${AGDA:-agda}

build_dir=$(mktemp -d "${TMPDIR:-/tmp}/ccze-formal.XXXXXXXX")
trap 'find "$build_dir" -depth -delete 2>/dev/null || :' EXIT HUP INT TERM
idris_source_dir="$build_dir/idris2"
agda_source_dir="$build_dir/agda"
agda_data_dir="$build_dir/agda-data"
agda_config_dir="$build_dir/agda-config"
mkdir -p "$idris_source_dir" "$agda_source_dir" "$agda_data_dir" "$agda_config_dir"

check_tool() {
    tool=$1
    if command -v "$tool" >/dev/null 2>&1; then
        return 0
    fi
    if [ "$strict" = "--strict" ]; then
        echo "$tool is required for strict formal verification" >&2
        exit 1
    fi
    echo "skipping $tool verification: compiler not installed" >&2
    return 1
}

if check_tool "$idris2_cmd"; then
    cp native/idris/Protocol.idr "$idris_source_dir/"
    (cd "$idris_source_dir" && "$idris2_cmd" --total --check Protocol.idr)
fi

if check_tool "$agda_cmd"; then
    cp native/agda/Severity.agda "$agda_source_dir/"
    Agda_datadir="$agda_data_dir" "$agda_cmd" --setup >/dev/null 2>&1
    Agda_datadir="$agda_data_dir" \
    XDG_DATA_HOME="$agda_data_dir" \
    XDG_CONFIG_HOME="$agda_config_dir" \
        "$agda_cmd" --safe --no-libraries -i "$agda_source_dir" \
        "$agda_source_dir/Severity.agda"
fi
