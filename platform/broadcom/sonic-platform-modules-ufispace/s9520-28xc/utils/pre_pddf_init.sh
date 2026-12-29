#!/bin/bash
TRUE=0
FALSE=1

# CPU VENDOR ID definitions
CPU_VENDOR_INTEL=0
CPU_VENDOR_AMD=2

# CPU MODEL ID definitions (Arrays to support multiple models)
# 95 (0x5F) is Denverton
CPU_MODELS_DENVERTON=(95)
# 106 (0x6A) is Ice Lake SP, 108 (0x6C) is Ice Lake D
CPU_MODELS_ICELAKE=(106 108)

CPU_MODEL_ID=-1
CPU_VENDOR_ID=-1

PLATFORM=${PLATFORM:-x86_64-ufispace_s9520_28xc-r0}
DEV_BASE="/usr/share/sonic/device/$PLATFORM"
PDDF_BASE="$DEV_BASE/pddf"

# Function to check file existence
function _check_filepath {
    local filepath=$1
    if [ -z "$filepath" ]; then
        echo "[ERR] The input string is empty!"
        return $FALSE
    elif [ ! -f "$filepath" ] && [ ! -c "$filepath" ]; then
        echo "[ERR] No such file: $filepath"
        return $FALSE
    else
        return $TRUE
    fi
}

# Helper function to check if a value exists in an array
function _in_array {
    local target="$1"
    shift
    local element
    for element in "$@"; do
        if [[ "$element" == "$target" ]]; then
            return 0
        fi
    done
    return 1
}

# Function to detect both CPU Vendor ID and Model ID
get_cpu_info() {
    local modalias_file="/sys/devices/system/cpu/modalias"

    if [[ ! -r "$modalias_file" ]]; then
        echo "[ERR] Cannot read $modalias_file" >&2
        return 1
    fi

    # Read the first line of the file
    read -r modalias_string < "$modalias_file"

    if [[ -z "$modalias_string" ]]; then
        echo "[ERR] Modalias file is empty" >&2
        return 1
    fi

    local hex_vendor hex_model

    if [[ $modalias_string =~ ven([0-9A-Fa-f]{4}).*mod([0-9A-Fa-f]{4}) ]]; then
        hex_vendor="${BASH_REMATCH[1]}"
        hex_model="${BASH_REMATCH[2]}"

        CPU_VENDOR_ID=$((16#$hex_vendor))
        CPU_MODEL_ID=$((16#$hex_model))

        echo "CPU_VENDOR_ID: $CPU_VENDOR_ID (Hex: $hex_vendor)"
        echo "CPU_MODEL_ID: $CPU_MODEL_ID (Hex: $hex_model)"
    else
        echo "[ERR] Could not parse CPU identifiers from modalias"
        CPU_VENDOR_ID=-1
        CPU_MODEL_ID=-1
    fi

    return 0
}

# Function to configure device JSON file based on Vendor and Model
function config_device {
    local src

    # First verify the CPU Vendor is Intel
    if [[ "$CPU_VENDOR_ID" -eq "$CPU_VENDOR_INTEL" ]]; then
        # Then check the specific Intel models
        if _in_array "$CPU_MODEL_ID" "${CPU_MODELS_ICELAKE[@]}"; then
            src="$PDDF_BASE/pddf-device-icelake-lcc.json"
        elif _in_array "$CPU_MODEL_ID" "${CPU_MODELS_DENVERTON[@]}"; then
            src="$PDDF_BASE/pddf-device-denverton.json"
        else
            echo "[ERR] Unsupported Intel CPU_MODEL_ID: $CPU_MODEL_ID, falling back to default pddf-device-icelake-lcc.json"
            src="$PDDF_BASE/pddf-device-icelake-lcc.json"
        fi
    else
        echo "[ERR] Unsupported CPU_VENDOR_ID: $CPU_VENDOR_ID. Expected Intel ($CPU_VENDOR_INTEL). Falling back to default pddf-device-icelake-lcc.json"
        src="$PDDF_BASE/pddf-device-icelake-lcc.json"
    fi

    _check_filepath "$src" && ln -rsf "$src" "$PDDF_BASE/pddf-device.json"
    echo "pddf-device.json: $src"
}

# Ensure a clean state by removing pmon container and its hardware mounts
function clean_pmon() {
    local max_retries=15
    local count=0

    while [ $count -lt $max_retries ]; do
        if timeout 3 docker info > /dev/null 2>&1; then
            break
        fi
        sleep 1
        ((count++))
    done

    if [ $count -eq $max_retries ]; then
        echo "Docker socket timed out!"
        return 1
    fi

    docker rm -f pmon > /dev/null 2>&1
}

get_cpu_info
config_device
clean_pmon

echo "PDDF/PLATFORM/CONFIG pre-init completed"
