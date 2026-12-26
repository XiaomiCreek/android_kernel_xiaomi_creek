# Builds the kernel and all modules (see build-kernel.sh) and installs the kernel image.
ifeq ($(TARGET_DEVICE),creek)

CREEK_KERNEL_FILES := $(CREEK_KERNEL_STAGE)/kernel \
    $(BOARD_VENDOR_RAMDISK_KERNEL_MODULES) $(BOARD_VENDOR_KERNEL_MODULES) $(BOARD_SYSTEM_KERNEL_MODULES)
CREEK_KERNEL_DONE := $(CREEK_KERNEL_OBJ)/done

# Rebuild when the checked-out source commit or a file of this folder changes. For uncommitted kernel edits: rm $(CREEK_KERNEL_DONE)
CREEK_KERNEL_REV := $(CREEK_KERNEL_OBJ)/revision
$(shell /bin/bash $(CREEK_KERNEL_DIR)/revision.sh $(CREEK_KERNEL_OBJ))

$(CREEK_KERNEL_DONE): $(CREEK_KERNEL_REV) $(addprefix $(CREEK_KERNEL_DIR)/, build-kernel.sh stage.py \
    vendor_ramdisk/modules.list vendor_dlkm/modules.list system_dlkm/modules.list)
	@echo "Building the creek kernel and modules from source"
	/usr/bin/env -i HOME="$(HOME)" PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin KERNEL_JOBS="$(KERNEL_JOBS)" \
	    /bin/bash $(CREEK_KERNEL_DIR)/build-kernel.sh . $(CREEK_KERNEL_OBJ)
	touch $@

$(CREEK_KERNEL_FILES): $(CREEK_KERNEL_DONE)
	@test -f $@ && touch $@

$(PRODUCT_OUT)/kernel: $(CREEK_KERNEL_STAGE)/kernel
	$(copy-file-to-target)

endif
