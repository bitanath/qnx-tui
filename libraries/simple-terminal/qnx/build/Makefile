
PROJECT_DIR := $(dir $(realpath $(lastword $(MAKEFILE_LIST))))
# Repo root directory is two directories back from qnx/build/.
PROJECT_DIR := $(PROJECT_DIR)/../..

.PHONY: all install

all:
	cd $(PROJECT_DIR) && $(MAKE) PLATFORM=x86_64 MY_STAGE=$(STAGE_DIR)/target/qnx install
	cd $(PROJECT_DIR) && $(MAKE) clean
	cd $(PROJECT_DIR) && $(MAKE) PLATFORM=aarch64le MY_STAGE=$(STAGE_DIR)/target/qnx install

install: all

clean:
	cd $(PROJECT_DIR) && $(MAKE) clean
