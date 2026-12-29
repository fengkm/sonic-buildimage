#!/bin/bash

# Import SONiC environment
[ -f /etc/sonic/sonic-environment ] && . /etc/sonic/sonic-environment

TRUE=0
FALSE=1

# Hardware revision definitions
PROTO=0
ALPHA=1
BETA=2
PVT=3

PLATFORM=${PLATFORM:-x86_64-ufispace_s9620_40dg-r0}
HWSKU=${HWSKU:-UFISPACE-S9620-40DG}
DEV_BASE="/usr/share/sonic/device/$PLATFORM"
BCM_CONF_FILE_PATH="$DEV_BASE/$HWSKU"
PDDF_BASE="$DEV_BASE/pddf"
IO_PORT_FILE="/dev/port"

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

# Function to detect hardware revision ID
function check_hw_rev_id {
    if _check_filepath "$IO_PORT_FILE"; then
        if ! REG=$(xxd -s 0xE01 -p -l 1 -c 1 "$IO_PORT_FILE" 2>/dev/null); then
            echo "[ERR] Failed to read from $IO_PORT_FILE"
            HW_REV_ID=$BETA
        else
            MASK=0x03
            HW_REV_ID=$(( 0x$REG & MASK ))
        fi
    else
        HW_REV_ID=$BETA
    fi
    echo "HW_REV_ID detected: $HW_REV_ID"
}

# Function to configure device JSON file
function config_device {
    local src
    case $HW_REV_ID in
        $ALPHA) src="$PDDF_BASE/pddf-device-alpha.json" ;;
        *)      src="$PDDF_BASE/pddf-device-beta.json" ;;
    esac
    _check_filepath "$src" && ln -rsf "$src" "$PDDF_BASE/pddf-device.json"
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

check_hw_rev_id
config_device
clean_pmon
echo "PDDF/PLATFORM/CONFIG pre-init completed"
