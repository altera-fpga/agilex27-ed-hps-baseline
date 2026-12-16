# FreeRTOS Hello World build (single core, no SMP/HSMP)
# Required inputs: REVISION, INSTALL_ROOT_BINARIES, INSTALL_ROOT_ARTIFACTS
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

ifeq ($(strip $(REVISION)),)
$(error ERROR: REVISION was not set. Pass REVISION=<revision> on the command line)
endif

ifeq ($(strip $(INSTALL_ROOT_BINARIES)),)
$(error ERROR: INSTALL_ROOT_BINARIES was not defined before freertos.mk was parsed)
endif

ifeq ($(strip $(INSTALL_ROOT_ARTIFACTS)),)
$(error ERROR: INSTALL_ROOT_ARTIFACTS was not defined before freertos.mk was parsed)
endif

FREERTOS_TOP_FOLDER := software/freertos
HELLO_WORLD_FOLDER := $(FREERTOS_TOP_FOLDER)/hello-world
BUILD_FOLDER := $(HELLO_WORLD_FOLDER)/build
SIMICS_BIN_DIR := $(BUILD_FOLDER)/simics_binaries

SIMICS_BINS := \
	bl2.bin \
	bl31.bin \
	fip.bin \
	freertos_hello_world.elf \
	freertos_hello_world.bin

HELLO_WORLD_SOURCES := \
	$(HELLO_WORLD_FOLDER)/CMakeLists.txt \
	$(HELLO_WORLD_FOLDER)/build.sh \
	$(HELLO_WORLD_FOLDER)/hello_world.c

ALL_SIMICS_BIN_PATHS := $(addprefix $(SIMICS_BIN_DIR)/,$(SIMICS_BINS))

.PHONY: clean-sw
clean-sw:
	rm -rf $(BUILD_FOLDER)

.PHONY: build-sw
build-sw: $(ALL_SIMICS_BIN_PATHS)

# build.sh produces all five images in one invocation. Route every image
# through a single stamp file so Make treats them as one atomic output:
# the generator reruns at most once (including under parallel -j), and it
# reruns whenever the stamp is missing or older than the sources. If an
# image is deleted on its own while the stamp stays fresh, the recipe below
# fails loudly instead of installing a stale or incomplete set.
BUILD_STAMP := $(BUILD_FOLDER)/.build-sw.stamp

$(BUILD_STAMP): $(HELLO_WORLD_SOURCES)
	$(HELLO_WORLD_FOLDER)/build.sh
	touch $@

$(ALL_SIMICS_BIN_PATHS): $(BUILD_STAMP)
	@test -f $@ || { echo "ERROR: $@ was not produced by build.sh; run clean-sw then build-sw"; exit 1; }

.PHONY: install-sw
install-sw: $(addprefix $(INSTALL_ROOT_BINARIES)/software/freertos/,$(SIMICS_BINS))

$(INSTALL_ROOT_BINARIES)/software/freertos/%: $(SIMICS_BIN_DIR)/%
	mkdir -p $(dir $@)
	cp -f $< $@
