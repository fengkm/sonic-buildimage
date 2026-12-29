#!/usr/bin/env python

try:
    from sonic_platform_pddf_base.pddf_sfp import PddfSfp
    import time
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

    def get_reset_status(self):
        """
        Retrieves the reset status of SFP
        Returns:
            A Boolean, True if reset enabled, False if disabled
        """
        reset_status = None
        device = 'PORT{}'.format(self.port_index)
        output = self.pddf_obj.get_attr_name_output(device, 'xcvr_reset')

        if output:
            mode = output['mode']
            val = output['status']

            val = val.rstrip()
            vmap = self.plugin_data['XCVR']['xcvr_reset'][mode]['valmap']

            if val in vmap:
                reset_status = vmap[val]
            else:
                reset_status = False
        else:
            reset_status = False

        return reset_status

    def reset(self):
        """
        Reset SFP and return all user module settings to their default srate.

        Returns:
            A boolean, True if successful, False if not
        """
        status = False
        device = 'PORT{}'.format(self.port_index)
        path = self.pddf_obj.get_path(device, 'xcvr_reset')
        if path:
            try:
                with open(path, 'r+') as f:
                    f.seek(0)
                    f.write('0')
                    time.sleep(1)
                    f.seek(0)
                    f.write('1')
                    status = True
            except (IOError, OSError):
                status = False
        else:
            return True
        return status

    def get_name(self):
        """
        Retrieves the name of the device
            Returns:
            string: The name of the device
        """
        return 'PORT{}'.format(self.index)
