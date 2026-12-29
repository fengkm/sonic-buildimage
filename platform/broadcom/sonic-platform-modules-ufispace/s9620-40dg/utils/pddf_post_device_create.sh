#!/bin/bash

platform_firmware_versions() {
    FIRMWARE_VERSION_FILE=/var/log/firmware_versions
    rm -rf ${FIRMWARE_VERSION_FILE}

    cpld1_ver=$(printf '%d.%02d.%03d' \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld1_major_ver) \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld1_minor_ver) \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld1_build))
    echo "CPLD1: ${cpld1_ver}" >> $FIRMWARE_VERSION_FILE

    cpld2_ver=$(printf '%d.%02d.%03d' \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld2_major_ver) \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld2_minor_ver) \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld2_build))
    echo "CPLD2: ${cpld2_ver}" >> $FIRMWARE_VERSION_FILE

    cpld3_ver=$(printf '%d.%02d.%03d' \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld3_major_ver) \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld3_minor_ver) \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld3_build))
    echo "CPLD3: ${cpld3_ver}" >> $FIRMWARE_VERSION_FILE

    cpld4_ver=$(printf '%d.%02d.%03d' \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld4_major_ver) \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld4_minor_ver) \
                $(cat /sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld4_build))
    echo "CPLD4: ${cpld4_ver}" >> $FIRMWARE_VERSION_FILE

    bios_ver=$(cat /sys/class/dmi/id/bios_version)
    echo "BIOS: ${bios_ver}" >> $FIRMWARE_VERSION_FILE

    VERARR=(`ipmitool raw 0x6 0x1 2> /dev/null | cut -d ' ' -f 4,5,16,15,14`)
    echo "BMC: ${VERARR[0]}.${VERARR[1]}.${VERARR[4]}.${VERARR[3]}${VERARR[2]}" >> $FIRMWARE_VERSION_FILE
}
function enable_event_control {
    local items=(
        "/sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld1_evt_ctrl"
        "/sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld2_evt_ctrl"
        "/sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld3_evt_ctrl"
        "/sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld4_evt_ctrl"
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

function enable_i2c_relay {
    local items=(
        "/sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld2_i2c_ctrl"
        "/sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld3_i2c_ctrl"
        "/sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld4_i2c_ctrl"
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

function disable_write_protect {
    echo "Disable write protect"
    local cpldx_sysfs="/sys/kernel/pddf/devices/sysstatus/sysstatus_data/cpld%d_write_protect"
    local cpld=(1 2 3 4)
    for index in "${cpld[@]}"; do
        cmd="echo 0x1 > $(printf "$cpldx_sysfs" "$index")"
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

function disable_bmc_watchdog {
    echo "Disable BMC watchdog"
    timeout 3 ipmitool mc watchdog off > /dev/null 2>&1
}

function set_bmc_sel_time {
    echo "Set BMC sel time"
    timeout 3 ipmitool sel time set now > /dev/null 2>&1
}

function set_led_default_val {
    pddf_ledutil setstatusled LOC_LED off > /dev/null

    # set status led to green to indicate platform init done
    curr_led=$(pddf_ledutil getstatusled SYS_LED)
    pddf_ledutil setstatusled SYS_LED green
    echo "Set SYS_LED from $curr_led to green"
}

disable_bmc_watchdog
set_bmc_sel_time
disable_write_protect
enable_i2c_relay
enable_event_control
set_led_default_val
platform_firmware_versions
execute_post_device_init

echo "PDDF device post-create completed"
