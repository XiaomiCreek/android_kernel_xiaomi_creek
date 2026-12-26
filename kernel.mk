# Kernel and modules built from source. Included by device/xiaomi/creek/BoardConfig.mk.
CREEK_KERNEL_DIR   := device/xiaomi/creek-kernel
CREEK_KERNEL_OBJ   := $(OUT_DIR)/target/product/creek/obj/CREEK_KERNEL
CREEK_KERNEL_STAGE := $(CREEK_KERNEL_OBJ)/stage

BOARD_KERNEL_IMAGE_NAME := Image
TARGET_PREBUILT_KERNEL  := $(CREEK_KERNEL_STAGE)/kernel

# vendor_boot
BOARD_VENDOR_RAMDISK_KERNEL_MODULES                := $(addprefix $(CREEK_KERNEL_STAGE)/vendor_ramdisk/,$(strip $(shell cat $(CREEK_KERNEL_DIR)/vendor_ramdisk/modules.list)))
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD           := $(strip $(shell cat $(CREEK_KERNEL_DIR)/vendor_ramdisk/modules.load))
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_BLOCKLIST_FILE := $(CREEK_KERNEL_DIR)/vendor_ramdisk/modules.blocklist
BOARD_VENDOR_RAMDISK_RECOVERY_KERNEL_MODULES_LOAD  := $(strip $(shell cat $(CREEK_KERNEL_DIR)/vendor_ramdisk/modules.load.recovery))

# vendor_dlkm
BOARD_VENDOR_KERNEL_MODULES                        := $(addprefix $(CREEK_KERNEL_STAGE)/vendor_dlkm/,$(strip $(shell cat $(CREEK_KERNEL_DIR)/vendor_dlkm/modules.list)))
BOARD_VENDOR_KERNEL_MODULES_LOAD                   := $(strip $(shell cat $(CREEK_KERNEL_DIR)/vendor_dlkm/modules.load))
BOARD_VENDOR_KERNEL_MODULES_BLOCKLIST_FILE         := $(CREEK_KERNEL_DIR)/vendor_dlkm/modules.blocklist

# system_dlkm
BOARD_SYSTEM_KERNEL_MODULES                        := $(addprefix $(CREEK_KERNEL_STAGE)/system_dlkm/,$(strip $(shell cat $(CREEK_KERNEL_DIR)/system_dlkm/modules.list)))
BOARD_SYSTEM_KERNEL_MODULES_LOAD                   := $(strip $(shell cat $(CREEK_KERNEL_DIR)/system_dlkm/modules.load))
BOARD_SYSTEM_KERNEL_MODULES_BLOCKLIST_FILE         := $(CREEK_KERNEL_DIR)/system_dlkm/modules.blocklist

# already stripped of debug info; a second strip would drop the system_dlkm signatures
BOARD_DO_NOT_STRIP_VENDOR_MODULES         := true
BOARD_DO_NOT_STRIP_VENDOR_RAMDISK_MODULES := true
