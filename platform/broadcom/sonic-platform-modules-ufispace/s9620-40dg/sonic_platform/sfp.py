#!/usr/bin/env python

try:
    import time
    from sonic_platform_pddf_base.pddf_sfp import PddfSfp
except ImportError as e:
    raise ImportError (str(e) + "- required module not found")


class Sfp(PddfSfp):
    """
    PDDF Platform-Specific Sfp class
    """

    def __init__(self, index, pddf_data=None, pddf_plugin_data=None):
        PddfSfp.__init__(self, index, pddf_data, pddf_plugin_data)
        self.index = index

    # Provide the functions/variables below for which implementation is to be overwritten

    def get_name(self):
        """
        Retrieves the name of the device

        Returns:
            string: The name of the device
        """
        return 'PORT{}'.format(self.index)

    def get_transceiver_info(self):
        """
        Retrieves transceiver information

        Returns:
            A dict containing the transceiver information
        """
        info = super().get_transceiver_info()
        if not info:
            return info

        if info.get('type_abbrv_name') in ('QSFP-DD', 'OSFP-8X'):
            api = self.get_xcvr_api()
            if api:
                try:
                    info.setdefault('media_interface_code', api.get_module_media_interface())
                    info.setdefault('host_electrical_interface', api.get_host_electrical_interface())
                    info.setdefault('host_lane_assignment_option', api.get_host_lane_assignment_option())
                    info.setdefault('media_lane_assignment_option', api.get_media_lane_assignment_option())
                except Exception:
                    pass

        return info

    def _lane_count(self):
        sfp_type = (self.sfp_type or "").upper()
        if "DD" in sfp_type or "OSFP" in sfp_type:
            return 8
        if "QSFP" in sfp_type:
            return 4
        return 1

    def get_reset_status(self):
        """
        Retrieves the reset status of SFP

        Returns:
            A Boolean, True if reset enabled, False if disabled
        """
        output = self.pddf_obj.get_attr_name_output(self.device, 'xcvr_reset')
        if not output:
            return False
        mode = output.get('mode')
        val = output.get('status', '').rstrip()
        vmap = self.plugin_data.get('XCVR', {}).get('xcvr_reset', {}).get(mode, {}).get('valmap', {})
        if val in vmap:
            return bool(vmap[val])
        return int(val) == 1

    def reset(self):
        """
        Reset SFP and return all user module settings to their default state.

        Returns:
            A boolean, True if successful, False if not
        """
        path = self.pddf_obj.get_path(self.device, 'xcvr_reset')
        if not path:
            return super().reset()

        try:
            with open(path, 'r+') as f:
                f.seek(0)
                f.write('0')
                time.sleep(1)
                f.seek(0)
                f.write('1')
            return True
        except (IOError, OSError):
            return False

    def get_rx_los(self):
        """
        Retrieves the RX LOS (lost-of-signal) status of SFP

        Returns:
            A list of Boolean, one per lane
        """
        output = self.pddf_obj.get_attr_name_output(self.device, 'xcvr_rxlos')
        if not output:
            return super().get_rx_los()
        status = int(output['status'].rstrip()) == 1
        return [status] * self._lane_count()

    def get_tx_fault(self):
        """
        Retrieves the TX fault status of SFP

        Returns:
            A list of Boolean, one per lane
        """
        output = self.pddf_obj.get_attr_name_output(self.device, 'xcvr_txfault')
        if not output:
            return super().get_tx_fault()
        status = int(output['status'].rstrip()) == 1
        return [status] * self._lane_count()

    def get_tx_disable(self):
        """
        Retrieves the TX disable status of SFP

        Returns:
            A list of Boolean, one per lane
        """
        output = self.pddf_obj.get_attr_name_output(self.device, 'xcvr_txdisable')
        if not output:
            return super().get_tx_disable()
        status = int(output['status'].rstrip()) == 1
        return [status] * self._lane_count()

    def get_tx_disable_channel(self):
        """
        Retrieves the TX disabled channel mask of SFP

        Returns:
            An integer, TX disabled channel mask
        """
        if self._lane_count() == 1:
            output = self.pddf_obj.get_attr_name_output(self.device, 'xcvr_txdisable')
            if output:
                return 0x1 if int(output['status'].rstrip()) == 1 else 0x0
        return super().get_tx_disable_channel()

    def tx_disable_channel(self, channel_mask, disable):
        """
        Disable SFP TX for the requested channels

        Args:
            channel_mask: An integer, bitmask of channels to update
            disable: A Boolean, True to disable TX, False to enable TX

        Returns:
            A boolean, True if successful, False if not
        """
        if self._lane_count() == 1:
            path = self.pddf_obj.get_path(self.device, 'xcvr_txdisable')
            if path:
                try:
                    with open(path, 'r+') as f:
                        f.write('1' if ((channel_mask & 0x1) and disable) else '0')
                    return True
                except IOError:
                    return False
        return super().tx_disable_channel(channel_mask, disable)

    def get_error_description(self):
        """
        Retrives the error descriptions of the SFP module
        Returns:
            String that represents the current error descriptions of vendor specific errors
            In case there are multiple errors, they should be joined by '|',
            like: "Bad EEPROM|Unsupported cable"
        """
        if not self.get_presence():
            return self.SFP_STATUS_UNPLUGGED

        return self.SFP_STATUS_OK

    def set_lpmode_hardware(self, lpmode_status):
        """
        Set the hardware LPMode for the SFP module via sysfs.
        Intended ONLY for BSP cold-boot initialization.

        Args:
            lpmode_status: True to enable hardware LPMode, False to disable
        Returns:
            A boolean, True if set successfully or skipped, False on I/O error
        """
        device = 'PORT{}'.format(self.port_index)
        path = self.pddf_obj.get_path(device, 'xcvr_lpmode')

        if not path:
            return False

        try:
            with open(path, 'r+') as f:
                # Write '1' (enable) or '0' (disable) based on lpmode_status
                f.write('1' if lpmode_status else '0')
            return True
        except IOError:
            return False
