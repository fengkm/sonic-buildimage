#!/bin/bash

# import sonic env
[ -f /etc/sonic/sonic-environment ] && . /etc/sonic/sonic-environment

TRUE=0
FALSE=1

PLATFORM=${PLATFORM:-x86_64-ufispace_s9620_54dc-r0}

platform_firmware_versions() {
    FIRMWARE_VERSION_FILE=/var/log/firmware_versions
    rm -rf ${FIRMWARE_VERSION_FILE}

    cpld1_ver=$(printf '%d.%02d.%03d' \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld1_major_ver) \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld1_minor_ver) \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld1_build_ver))
    echo "CPLD1: ${cpld1_ver}" >> $FIRMWARE_VERSION_FILE

    cpld2_ver=$(printf '%d.%02d.%03d' \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld2_major_ver) \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld2_minor_ver) \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld2_build_ver))
    echo "CPLD2: ${cpld2_ver}" >> $FIRMWARE_VERSION_FILE

    cpld3_ver=$(printf '%d.%02d.%03d' \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld3_major_ver) \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld3_minor_ver) \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld3_build_ver))
    echo "CPLD3: ${cpld3_ver}" >> $FIRMWARE_VERSION_FILE

    fpga_ver=$(printf '%d.%02d.%03d' \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/fpga_major_ver) \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/fpga_minor_ver) \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/fpga_build_ver))
    echo "FPGA: ${fpga_ver}" >> $FIRMWARE_VERSION_FILE

    bios_ver=$(cat /sys/class/dmi/id/bios_version)
    echo "BIOS: ${bios_ver}" >> $FIRMWARE_VERSION_FILE
    
    VERARR=(`ipmitool raw 0x6 0x1 2> /dev/null | cut -d ' ' -f 4,5,16,15,14`)
    echo "BMC: ${VERARR[0]}.${VERARR[1]}.${VERARR[4]}.${VERARR[3]}${VERARR[2]}" >> ${FIRMWARE_VERSION_FILE}
}

function check_filepath {
    local filepath="$1"
    local silent="${2:-0}"

    if [[ -z "$filepath" ]]; then
        (( silent )) || echo "[ERROR] The input string is empty!"
        return $FALSE
    fi

    if [[ ! -f "$filepath" ]]; then
        (( silent )) || echo "[ERROR] No such file: $filepath"
        return $FALSE
    fi

    return $TRUE
}

function enable_i2c_relay {
    local items=(
        "/sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld2_i2c_ctrl"
        "/sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld3_i2c_ctrl"
    )
    local i=""

    echo "Set i2c control enable"
    for i in "${items[@]}"
    do
        reg=$(cat ${i})
        set_reg=$(( $reg | 2#10000000 ))
        echo $set_reg > ${i}
    done
}

function enable_event_control {
    local items=(
        "/sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld1_evt_ctrl"
        "/sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld2_evt_ctrl"
        "/sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld3_evt_ctrl"
        "/sys/kernel/pddf/devices/sysstatus/sysstatus_data/fpga_evt_ctrl"
    )

    local i=""

    echo "Set event control enable"
    for i in "${items[@]}"
    do
        reg=$(cat ${i})
        set_reg=$(( $reg | 2#00000001 ))
        echo $set_reg > ${i}
    done
}

function set_led_default_val {
    pddf_ledutil setstatusled LOC_LED off > /dev/null
    pddf_ledutil setstatusled SYNC_LED off > /dev/null
}

function disable_bmc_watchdog {
    echo "Disable BMC watchdog"
    timeout 3 ipmitool mc watchdog off > /dev/null 2>&1
}

function set_bmc_sel_time {
    echo "Set BMC sel time"
    timeout 3 ipmitool sel time set now > /dev/null 2>&1
}

function disable_write_protect {
    echo "Disable write protect"
    local cpldx_sysfs="/sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld%d_write_protect"
    local cpld=(1 2 3)
    for index in "${cpld[@]}"; do
        cmd="echo 0xff > $(printf "$cpldx_sysfs" "$index")"
        eval "$cmd"
    done
}

function execute_post_device_init {
    local pddf_py_script="/usr/local/bin/pddf_post_device_create.py"

    if [ -f "$pddf_py_script" ]; then
        echo "Executing post device create Python script..."
        if ! python3 "$pddf_py_script"; then
            echo "[WARNING] Python script execution failed"
        fi
    fi
}


disable_bmc_watchdog
set_bmc_sel_time
enable_i2c_relay
enable_event_control
set_led_default_val
platform_firmware_versions
disable_write_protect
execute_post_device_init
echo "PDDF device post-create completed"
