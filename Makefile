IMAGE      ?= jailr
PREFIX     ?= /usr/local
BINDIR     := $(PREFIX)/bin
ENGINE     ?= $(shell if command -v podman >/dev/null 2>&1; then echo podman; elif command -v docker >/dev/null 2>&1; then echo docker; fi)
EXTRA_APT_PACKAGES ?=

# Auto-elevate install/uninstall with sudo when $(BINDIR) (or its nearest
# existing ancestor) isn't writable by the current user — e.g. the default
# PREFIX=/usr/local. Set SUDO= explicitly to disable (e.g. PREFIX=$$HOME/.local).
SUDO ?= $(shell d="$(BINDIR)"; while [ ! -e "$$d" ] && [ "$$d" != "/" ]; do d="$$(dirname "$$d")"; done; \
	if [ -w "$$d" ]; then echo; elif command -v sudo >/dev/null 2>&1; then echo sudo; fi)

.PHONY: build install uninstall clean test help validate-engine

validate-engine:
	@if [ -z "$(ENGINE)" ]; then \
		echo "error: neither podman nor docker was found on PATH" >&2; \
		exit 1; \
	fi
	@if ! command -v "$(ENGINE)" >/dev/null 2>&1; then \
		echo "error: container engine not found on PATH: $(ENGINE)" >&2; \
		exit 1; \
	fi

help:
	@echo "Targets:"
	@echo "  build     Build the container image ($(IMAGE)) with $(ENGINE)"
	@echo "  install   Copy bin/jailr into $(BINDIR)"
	@echo "  uninstall Remove it from $(BINDIR)"
	@echo "  clean     Remove the built image"
	@echo ""
	@echo "Override with e.g. 'make install PREFIX=$$HOME/.local' or 'make build ENGINE=docker'"
	@echo "install/uninstall auto-use sudo when $(BINDIR) isn't writable; set SUDO= to disable"
	@echo "build EXTRA_APT_PACKAGES=\"pkg1 pkg2\" installs extra apt packages into the image"

build: validate-engine
	$(ENGINE) build $(if $(EXTRA_APT_PACKAGES),--build-arg EXTRA_APT_PACKAGES="$(EXTRA_APT_PACKAGES)") -t $(IMAGE) .

install:
	$(SUDO) install -d "$(BINDIR)"
	$(SUDO) install -m 0755 bin/jailr "$(BINDIR)/jailr"
	@echo "Installed: $(BINDIR)/jailr"

uninstall:
	$(SUDO) rm -f "$(BINDIR)/jailr"

clean: validate-engine
	$(ENGINE) image rm $(IMAGE)

test:
	bash tests/test-shell.sh
