#!/usr/bin/env python

try:
    from sonic_platform_pddf_base.pddf_eeprom import PddfEeprom
except ImportError as e:
    raise ImportError(str(e) + "- required module not found")


class Eeprom(PddfEeprom):

    def __init__(self, pddf_data=None, pddf_plugin_data=None):
        PddfEeprom.__init__(self, pddf_data, pddf_plugin_data)

    # Provide the functions/variables below for which implementation is to be overwritten

    def platform_name_str(self):
        (is_valid, results) = self.get_tlv_field(self.eeprom_data, self._TLV_CODE_PLATFORM_NAME)
        if not is_valid:
            return "N/A"

        return results[2].decode('ascii')

    def _get_vendor_ext_value(self):
        eeprom = self.eeprom_data
        if not self.is_valid_tlvinfo_header(eeprom):
            return None

        total_length = ((eeprom[9]) << 8) | (eeprom[10])
        tlv_index = self._TLV_INFO_HDR_LEN
        tlv_end = self._TLV_INFO_HDR_LEN + total_length
        vendor_ext = None

        while (tlv_index + 2) < len(eeprom) and tlv_index < tlv_end:
            if not self.is_valid_tlv(eeprom[tlv_index:]):
                break

            if eeprom[tlv_index] == self._TLV_CODE_VENDOR_EXT:
                length = eeprom[tlv_index + 1]
                vendor_ext = eeprom[tlv_index + 2:tlv_index + 2 + length]

            if eeprom[tlv_index] == self._TLV_CODE_CRC_32:
                break

            tlv_index += eeprom[tlv_index + 1] + 2

        return vendor_ext

    def system_eeprom_info(self):
        eeprom_info = super().system_eeprom_info()

        vendor_ext = self._get_vendor_ext_value()
        if vendor_ext is not None:
            for key in list(eeprom_info.keys()):
                if key.lower() == '0xfd':
                    del eeprom_info[key]
            eeprom_info['0xFD'] = ' '.join('0x%02X' % value for value in vendor_ext)

        return eeprom_info