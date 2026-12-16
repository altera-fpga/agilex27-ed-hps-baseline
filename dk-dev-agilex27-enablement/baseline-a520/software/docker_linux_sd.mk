# Docker Linux SD Build (KM software-only)
# Required inputs: REVISION, INSTALL_ROOT_BINARIES, INSTALL_ROOT_ARTIFACTS
# Optional inputs: RESTORE_INSTALL
# Entry targets: clean-sw, build-sw, install-sw

THIS_MK_ABSPATH := $(abspath $(lastword $(MAKEFILE_LIST)))
THIS_MK_DIR := $(dir $(THIS_MK_ABSPATH))

# Enable pipefail for all commands
SHELL := /bin/bash
.SHELLFLAGS := -o pipefail -c

# Enable second expansion
.SECONDEXPANSION:

# Clear all built in suffixes
.SUFFIXES:

ifeq ($(strip $(INSTALL_ROOT_BINARIES)),)
$(error ERROR: INSTALL_ROOT_BINARIES was not defined before docker_linux_sd.mk was parsed)
endif

ifeq ($(strip $(INSTALL_ROOT_ARTIFACTS)),)
$(error ERROR: INSTALL_ROOT_ARTIFACTS was not defined before docker_linux_sd.mk was parsed)
endif

ifeq ($(strip $(REVISION)),)
$(error ERROR: REVISION was not set. Pass REVISION=<revision> on the command line)
endif

MACHINE_YML_PATH := software/docker_linux/kas/machine.yml
YOCTO_PROJECT_DIR := software/docker_linux
include $(THIS_MK_DIR)/sw_build_common.mk

ifdef KAS_CUSTOM_LINUX_DTB
  DOCKER_SD_OPTIONAL_DTB := $(INSTALL_ROOT_BINARIES)/software/docker_linux_sd/$(KAS_CUSTOM_LINUX_DTB)
else
  DOCKER_SD_OPTIONAL_DTB :=
endif

###############################################################################
#                           SW Build Targets
###############################################################################

DOCKER_SD_IMAGE_DIR := $(KAS_YOCTO_IMAGE_DIR)
DOCKER_SD_WIC       := $(DOCKER_SD_IMAGE_DIR)/gsrd-console-image-$(KAS_MACHINE).rootfs.wic

# Copy required files to artifacts directory
DOCKER_SD_ARTIFACT_FILES := \
	u-boot-spl \
	u-boot-spl.dtb \
	u-boot-spl.map \
	u-boot \
	u-boot.dtb \
	$(KAS_LINUX_DTB) \
	console-image-minimal-$(KAS_MACHINE).rootfs.cpio.gz.u-boot \
	gsrd-console-image-$(KAS_MACHINE).rootfs.cpio.gz.u-boot

$(INSTALL_ROOT_ARTIFACTS)/software/docker_linux_sd/%: $(DOCKER_SD_IMAGE_DIR)/% | $(INSTALL_ROOT_ARTIFACTS)
	mkdir -p $(dir $@)
	cp -f $< $@

.PHONY: clean-sw
clean-sw:
	cd software/docker_linux && ./clean_build.sh

.PHONY: build-sw
build-sw:
	cd software/docker_linux && ./build.sh sd

# Post-process: generate sdimage.tar.gz, sdimage.tar.gz.md5sum, copy uboot_bin.sh, and run uboot_bin.sh
.PHONY: postprocess-docker-sd
postprocess-docker-sd: $(DOCKER_SD_IMAGE_DIR)/sdimage.tar.gz $(DOCKER_SD_IMAGE_DIR)/sdimage.tar.gz.md5sum $(DOCKER_SD_IMAGE_DIR)/uboot_bin.sh
	cd $(DOCKER_SD_IMAGE_DIR) && ./uboot_bin.sh

$(DOCKER_SD_IMAGE_DIR)/sdimage.tar.gz: $(DOCKER_SD_WIC)
	tar -chzf $@ -C $(dir $<) $(notdir $<)

$(DOCKER_SD_IMAGE_DIR)/sdimage.tar.gz.md5sum: $(DOCKER_SD_IMAGE_DIR)/sdimage.tar.gz
	cd $(dir $@) && md5sum $(notdir $(basename $@)) > $(notdir $@)

$(DOCKER_SD_IMAGE_DIR)/uboot_bin.sh: software/docker_linux/scripts/uboot_bin.sh
	cp -f $< $@

.PHONY: install-sw
install-sw: postprocess-docker-sd \
	$(addprefix $(INSTALL_ROOT_ARTIFACTS)/software/docker_linux_sd/, $(DOCKER_SD_ARTIFACT_FILES))
	mkdir -p $(INSTALL_ROOT_BINARIES)/software/docker_linux_sd
	cp -f $(DOCKER_SD_IMAGE_DIR)/Image $(INSTALL_ROOT_BINARIES)/software/docker_linux_sd/
	cp -f $(DOCKER_SD_IMAGE_DIR)/socfpga_agilex27_socdk.dtb $(INSTALL_ROOT_BINARIES)/software/docker_linux_sd/
	cp -f $(DOCKER_SD_IMAGE_DIR)/boot.scr.uimg $(INSTALL_ROOT_BINARIES)/software/docker_linux_sd/
	cp -f $(DOCKER_SD_IMAGE_DIR)/console-image-minimal-$(KAS_MACHINE).rootfs.manifest $(INSTALL_ROOT_BINARIES)/software/docker_linux_sd/
	cp -f $(DOCKER_SD_IMAGE_DIR)/console-image-minimal-$(KAS_MACHINE).rootfs.tar.gz $(INSTALL_ROOT_BINARIES)/software/docker_linux_sd/
	cp -f $(DOCKER_SD_IMAGE_DIR)/gsrd-console-image-$(KAS_MACHINE).rootfs.manifest $(INSTALL_ROOT_BINARIES)/software/docker_linux_sd/
	cp -f $(DOCKER_SD_IMAGE_DIR)/gsrd-console-image-$(KAS_MACHINE).rootfs.tar.gz $(INSTALL_ROOT_BINARIES)/software/docker_linux_sd/
	cp -f $(DOCKER_SD_IMAGE_DIR)/kernel.itb $(INSTALL_ROOT_BINARIES)/software/docker_linux_sd/
	cp -f $(DOCKER_SD_IMAGE_DIR)/sdimage.tar.gz $(INSTALL_ROOT_BINARIES)/software/docker_linux_sd/
	cp -f $(DOCKER_SD_IMAGE_DIR)/sdimage.tar.gz.md5sum $(INSTALL_ROOT_BINARIES)/software/docker_linux_sd/
	cp -f $(DOCKER_SD_IMAGE_DIR)/u-boot-spl $(INSTALL_ROOT_BINARIES)/software/docker_linux_sd/
	cp -f $(DOCKER_SD_IMAGE_DIR)/u-boot-spl-dtb.bin $(INSTALL_ROOT_BINARIES)/software/docker_linux_sd/
	cp -f $(DOCKER_SD_IMAGE_DIR)/u-boot-spl-dtb.hex $(INSTALL_ROOT_BINARIES)/software/docker_linux_sd/
	cp -f $(DOCKER_SD_IMAGE_DIR)/u-boot.bin $(INSTALL_ROOT_BINARIES)/software/docker_linux_sd/
	cp -f $(DOCKER_SD_IMAGE_DIR)/u-boot.itb $(INSTALL_ROOT_BINARIES)/software/docker_linux_sd/
	cp -f $(DOCKER_SD_IMAGE_DIR)/uboot.env $(INSTALL_ROOT_BINARIES)/software/docker_linux_sd/
	cp -f $(DOCKER_SD_IMAGE_DIR)/uboot_bin.sh $(INSTALL_ROOT_BINARIES)/software/docker_linux_sd/
