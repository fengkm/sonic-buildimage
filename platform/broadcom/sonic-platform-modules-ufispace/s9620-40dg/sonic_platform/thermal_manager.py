#!/usr/bin/env python

#############################################################################
# PDDF
# Module contains an implementation of SONiC Thermal Manager
#
#############################################################################

try:
    from sonic_platform_base.sonic_thermal_control.thermal_manager_base import ThermalManagerBase
except ImportError as e:
    raise ImportError(str(e) + "- required module not found")


class ThermalManager(ThermalManagerBase):
    """PDDF Platform-Specific Thermal Manager class"""
