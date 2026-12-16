#! /bin/bash

# Prerequisites:
# - Initialize your .gitconfig file (git clone access for https://github.com/altera-fpga/meta-altera-fpga)

# Command line parameters:
# - BOOT_SOURCE: must be 'sd' (Docker support is SD/MMC only)

# Supported environment variables:
# - GITCONFIG_CREATE_SCRIPT: Path to a script that creates the .gitconfig file
# - CONTAINER_COMMAND: Command to run the build in a container

set -e

BOOT_SOURCE=$1
GITCONFIG_CREATE_SCRIPT=${GITCONFIG_CREATE_SCRIPT:-""}
CONTAINER_COMMAND=${CONTAINER_COMMAND:-""}

echo "Docker Linux Build Script"
echo "Gitconfig Creation Script: $GITCONFIG_CREATE_SCRIPT"
echo "Container Command: $CONTAINER_COMMAND"

if [ "$BOOT_SOURCE" != "sd" ]; then
    echo "Error: Boot source must be 'sd' for Yocto builds with Docker support"
    echo "Usage: $0 <BOOT_SOURCE>"
    echo "  BOOT_SOURCE: 'sd'"
    exit 1
fi

# Check if the gitconfig creation script is provided
if [ -n "$GITCONFIG_CREATE_SCRIPT" ]; then
    if [ ! -f "$GITCONFIG_CREATE_SCRIPT" ]; then
        echo "Error: Gitconfig creation script not found at $GITCONFIG_CREATE_SCRIPT"
        exit 1
    else
        echo "Running gitconfig creation script: $GITCONFIG_CREATE_SCRIPT"
        bash "$GITCONFIG_CREATE_SCRIPT"

        if [ $? -ne 0 ]; then
            echo "Error: Gitconfig creation script failed."
            exit 1
        fi
    fi
else
    echo "Warning: No gitconfig creation script provided. Skipping gitconfig setup."
fi

# If .gitconfig file exists in the current directory set the GITCONFIG_FILE environment variable
if [ -f "./.gitconfig" ]; then
    export GITCONFIG_FILE="./.gitconfig"
    echo "Using .gitconfig file from current directory."
else
    echo "Warning: No .gitconfig file found in the current directory."
    echo "Please ensure your .gitconfig is set up correctly."
fi

if [ -z "$CONTAINER_COMMAND" ]; then
    bash ./kas_build.sh $BOOT_SOURCE
    if [ $? -ne 0 ]; then
        echo "Error: Build command failed."
        exit 1
    fi
else
    echo "Executing container command: $CONTAINER_COMMAND ./kas_build.sh"
    $CONTAINER_COMMAND ./kas_build.sh $BOOT_SOURCE
    if [ $? -ne 0 ]; then
        echo "Error: Container command failed."
        exit 1
    fi
fi

echo "Build completed successfully."
