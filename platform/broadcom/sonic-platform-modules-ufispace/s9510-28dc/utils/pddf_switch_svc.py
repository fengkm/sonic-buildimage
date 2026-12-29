#!/usr/bin/env python3
# Script to stop and start the respective platforms default services. 
# This will be used while switching the pddf->non-pddf mode and vice versa
import subprocess

def check_pddf_support():
    return True

def stop_platform_svc():
    
    '''
    status, output = subprocess.getstatusoutput("systemctl stop s9510-28dc-platform-monitor-fan.service")
    if status:
        print("Stop s9510-28dc-platform-fan.service failed %d"%status)
        return False
    
    status, output = subprocess.getstatusoutput("systemctl stop s9510-28dc-platform-monitor-psu.service")
    if status:
        print("Stop s9510-28dc-platform-psu.service failed %d"%status)
        return False
    
    status, output = subprocess.getstatusoutput("systemctl stop s9510-28dc-platform-monitor.service")
    if status:
        print("Stop s9510-28dc-platform-init.service failed %d"%status)
        return False
    status, output = subprocess.getstatusoutput("systemctl disable s9510-28dc-platform-monitor.service")
    if status:
        print("Disable s9510-28dc-platform-monitor.service failed %d"%status)
        return False
    '''
    
    status, output = subprocess.getstatusoutput("/usr/local/bin/platform_utility.py deinit")
    if status:
        print("platform_utility.py deinit command failed %d"%status)
        return False

    # HACK , stop the pddf-platform-init service if it is active
    status, output = subprocess.getstatusoutput("systemctl stop pddf-platform-init.service")
    if status:
        print("Stop pddf-platform-init.service along with other platform serives failed %d"%status)
        return False

    return True
    
def start_platform_svc():
    
    status, output = subprocess.getstatusoutput("/usr/local/bin/platform_utility.py init")
    if status:
        print("platform_utility.py init command failed %d"%status)
        return False

    '''
    status, output = subprocess.getstatusoutput("systemctl enable s9510-28dc-platform-monitor.service")
    if status:
        print("Enable s9510-28dc-platform-monitor.service failed %d"%status)
        return False
    status, output = subprocess.getstatusoutput("systemctl start s9510-28dc-platform-monitor-fan.service")
    if status:
        print("Start s9510-28dc-platform-monitor-fan.service failed %d"%status)
        return False
        
    status, output = subprocess.getstatusoutput("systemctl start s9510-28dc-platform-monitor-psu.service")
    if status:
        print("Start s9510-28dc-platform-monitor-psu.service failed %d"%status)
        return False
    '''
    return True

def start_platform_pddf():   

    status, output = subprocess.getstatusoutput("systemctl start pddf-platform-init.service")
    if status:
        print("Start pddf-platform-init.service failed %d"%status)
        return False
    
    return True

def stop_platform_pddf():   

    status, output = subprocess.getstatusoutput("systemctl stop pddf-platform-init.service")
    if status:
        print("Stop pddf-platform-init.service failed %d"%status)
        return False

    return True

