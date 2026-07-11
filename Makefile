.DEFAULT_GOAL := build

PACKAGE := $(shell awk '$$1 == "Package:" { print $$2; exit }' DEBIAN/control)
VERSION := $(shell awk '$$1 == "Version:" { print $$2; exit }' DEBIAN/control)
ARCH := $(shell awk '$$1 == "Architecture:" { print $$2; exit }' DEBIAN/control)
OUTPUT ?= ../$(PACKAGE)_$(VERSION)_$(ARCH).deb
BUILD_ROOT ?= .build/dfhack
DFHACK_STAGING_DIR ?= opt/dfhack-0.47.05r8
DFHACK_INSTALL_DIR ?= opt/dfhack-0.47.05r8
DFHACK_MUTABLE_TOPLEVEL ?= blueprints dfhack-config exports stocksettings
DFHACK_SOURCE_COMMIT := c531e4955013b146c121fcb28ee2c3ccb33a719a
DFHACK_SCRIPTS_SOURCE_COMMIT := d3cc4b17543d86b2205b3bc675f61e0e4c4387df
STONESENSE_SOURCE_COMMIT := 564651d816cb51d83c7f8e895efc182a8e4102bb

.PHONY: build build-staging check-source clean package package-staged source-info

check-source:
	@set -eu; \
	for required in \
		DEBIAN/control \
		DEBIAN/postrm \
		DEBIAN/preinst \
		DEBIAN/prerm \
		Makefile \
		scripts/build-dfhack-staging.sh \
		scripts/dwarffortress-launcher \
		scripts/dfhack-launcher \
		usr/lib/$(PACKAGE)/clean-user-defaults \
		upstream/dfhack/CMakeLists.txt \
		upstream/dfhack-scripts/CMakeLists.txt \
		upstream/stonesense/CMakeLists.txt; \
	do \
		if [ ! -e "$$required" ]; then \
			echo "missing package file: $$required" >&2; \
			echo "run: git submodule update --init" >&2; \
			exit 1; \
		fi; \
	done; \
	actual=$$(git -C upstream/dfhack rev-parse HEAD); \
	if [ "$$actual" != "$(DFHACK_SOURCE_COMMIT)" ]; then \
		echo "unexpected DFHack source commit: $$actual" >&2; \
		echo "expected $(DFHACK_SOURCE_COMMIT)" >&2; \
		exit 2; \
	fi; \
	actual=$$(git -C upstream/dfhack-scripts rev-parse HEAD); \
	if [ "$$actual" != "$(DFHACK_SCRIPTS_SOURCE_COMMIT)" ]; then \
		echo "unexpected DFHack scripts source commit: $$actual" >&2; \
		echo "expected $(DFHACK_SCRIPTS_SOURCE_COMMIT)" >&2; \
		exit 2; \
	fi; \
	actual=$$(git -C upstream/stonesense rev-parse HEAD); \
	if [ "$$actual" != "$(STONESENSE_SOURCE_COMMIT)" ]; then \
		echo "unexpected Stonesense source commit: $$actual" >&2; \
		echo "expected $(STONESENSE_SOURCE_COMMIT)" >&2; \
		exit 2; \
	fi

source-info: check-source
	@echo "dfhack source:      upstream/dfhack @ $(DFHACK_SOURCE_COMMIT)"
	@echo "scripts source:     upstream/dfhack-scripts @ $(DFHACK_SCRIPTS_SOURCE_COMMIT)"
	@echo "stonesense source:  upstream/stonesense @ $(STONESENSE_SOURCE_COMMIT)"
	@echo "staging path:       $(DFHACK_STAGING_DIR)"
	@echo "package output:     $(OUTPUT)"

build-staging: check-source
	BUILD_ROOT="$(BUILD_ROOT)" DFHACK_STAGING_DIR="$(DFHACK_STAGING_DIR)" ./scripts/build-dfhack-staging.sh

build: package

package: build-staging package-staged

package-staged:
	@set -eu; \
	for required in \
		DEBIAN/control \
		DEBIAN/postrm \
		DEBIAN/preinst \
		DEBIAN/prerm \
		$(DFHACK_STAGING_DIR)/dfhack \
		$(DFHACK_STAGING_DIR)/hack/scripts/exportlegends.lua \
		scripts/dwarffortress-launcher \
		scripts/dfhack-launcher \
		usr/lib/$(PACKAGE)/clean-user-defaults; \
	do \
		if [ ! -e "$$required" ]; then \
			echo "missing package file: $$required" >&2; \
			exit 1; \
		fi; \
	done; \
	tmp=$$(mktemp -d "$${TMPDIR:-/tmp}/$(PACKAGE)-build.XXXXXX"); \
	trap 'rm -rf "$$tmp"' EXIT HUP INT TERM; \
	mkdir -p "$$tmp/pkg"; \
	cp -a DEBIAN "$$tmp/pkg/"; \
	mkdir -p "$$tmp/pkg/$(DFHACK_INSTALL_DIR)"; \
	cp -a "$(DFHACK_STAGING_DIR)/." "$$tmp/pkg/$(DFHACK_INSTALL_DIR)/"; \
	mkdir -p "$$tmp/pkg/$(DFHACK_INSTALL_DIR)/exports"; \
	mkdir -p "$$tmp/pkg/usr/bin" "$$tmp/pkg/usr/lib/$(PACKAGE)" "$$tmp/pkg/usr/share/$(PACKAGE)"; \
	cp -a scripts/dwarffortress-launcher "$$tmp/pkg/usr/bin/dwarffortress"; \
	cp -a scripts/dfhack-launcher "$$tmp/pkg/usr/bin/dfhack"; \
	cp -a "usr/lib/$(PACKAGE)/clean-user-defaults" "$$tmp/pkg/usr/lib/$(PACKAGE)/clean-user-defaults"; \
	manifest_dir="$$tmp/pkg/usr/share/$(PACKAGE)"; \
	: > "$$manifest_dir/default-user-files"; \
	: > "$$manifest_dir/default-user-dirs"; \
	for top in $(DFHACK_MUTABLE_TOPLEVEL); do \
		[ -d "$$tmp/pkg/$(DFHACK_INSTALL_DIR)/$$top" ] || continue; \
		(cd "$$tmp/pkg/$(DFHACK_INSTALL_DIR)" && find "$$top" -type f | sort) >> "$$manifest_dir/default-user-files"; \
		(cd "$$tmp/pkg/$(DFHACK_INSTALL_DIR)" && find "$$top" -type d | sort) >> "$$manifest_dir/default-user-dirs"; \
	done; \
	sort -u -o "$$manifest_dir/default-user-files" "$$manifest_dir/default-user-files"; \
	sort -u -o "$$manifest_dir/default-user-dirs" "$$manifest_dir/default-user-dirs"; \
	chmod 644 "$$manifest_dir/default-user-files" "$$manifest_dir/default-user-dirs"; \
	find "$$tmp/pkg" -type d -exec chmod 755 {} +; \
	chmod 755 "$$tmp/pkg/DEBIAN/postrm"; \
	chmod 755 "$$tmp/pkg/DEBIAN/preinst"; \
	chmod 755 "$$tmp/pkg/DEBIAN/prerm"; \
	chmod 755 "$$tmp/pkg/$(DFHACK_INSTALL_DIR)/dfhack"; \
	chmod 755 "$$tmp/pkg/usr/bin/dwarffortress"; \
	chmod 755 "$$tmp/pkg/usr/bin/dfhack"; \
	chmod 755 "$$tmp/pkg/usr/lib/$(PACKAGE)/clean-user-defaults"; \
	dpkg-deb --root-owner-group --build "$$tmp/pkg" "$(OUTPUT)"

clean:
	rm -rf "$(BUILD_ROOT)" "$(DFHACK_STAGING_DIR)"
