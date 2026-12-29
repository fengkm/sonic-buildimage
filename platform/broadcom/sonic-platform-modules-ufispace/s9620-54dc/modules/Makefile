
MODULE_NAME  = x86-64-ufispace-s9620-54dc-sys-eeprom.o pddf_custom_sysstatus_module.o x86-64-ufispace-i2c-spd-quirk.o
obj-m       := $(MODULE_NAME)

CFLAGS_pddf_custom_sysstatus_module.o := -I$(M)/../../../../pddf/i2c/modules/include
KBUILD_EXTRA_SYMBOLS := $(KERNEL_SRC)/Module.symvers.PDDF
