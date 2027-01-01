# Local builds. `make` lists the targets; the first build generates the
# platform folders. Needs Flutter (stable): https://docs.flutter.dev/install

.DEFAULT_GOAL := help
.PHONY: help setup deps run test check store-images apk linux windows macos ios web serve-web linux-packages linux-launch-test clean

help: ## List the targets
	@grep -E '^[a-z-]+:.*##' $(MAKEFILE_LIST) | sed -E 's/:.*## /\t/' | expand -t 18

setup: ## Generate the platform folders again (after a Flutter upgrade)
	bash tool/bootstrap_platforms.sh

deps: ## Install the build and run dependencies on Debian and Ubuntu
	sudo apt-get install -y clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev pulseaudio-utils

run: ## Run the app on this computer or the connected device (DEVICE=chrome, linux...)
	@[ -d android ] && [ -d linux/runner ] && [ -d web ] || bash tool/bootstrap_platforms.sh
	flutter run $(if $(DEVICE),-d $(DEVICE))

test: ## Run every test
	flutter test
	python3 -m unittest discover -s tool/tests

check: ## Analysis and tests, as in the pipeline
	flutter analyze
	python3 tool/check_store_listing.py
	$(MAKE) test

store-images: ## Images of the store listing (needs Python Pillow)
	flutter test --update-goldens screenshots/
	python3 tool/store_images.py

apk: ## Android APK, signed with the debug key
	@[ -d android ] || bash tool/bootstrap_platforms.sh android
	flutter build apk --release

linux: ## Linux application (on Linux)
	@[ -d linux/runner ] || bash tool/bootstrap_platforms.sh linux
	flutter build linux --release

windows: ## Windows application (on Windows)
	@[ -d windows ] || bash tool/bootstrap_platforms.sh windows
	flutter build windows --release

macos: ## macOS application (on a Mac)
	@[ -d macos ] || bash tool/bootstrap_platforms.sh macos
	flutter build macos --release

ios: ## iOS application, not signed (on a Mac)
	@[ -d ios ] || bash tool/bootstrap_platforms.sh ios
	flutter build ios --release --no-codesign

web: ## Web application
	@[ -d web ] || bash tool/bootstrap_platforms.sh web
	flutter build web --release

serve-web: web ## Web application on http://localhost:8000
	python3 -m http.server --directory build/web 8000

linux-packages: linux ## .deb, .rpm and Arch Linux packages (needs nfpm)
	bash tool/linux_packages.sh

UBUNTU ?= latest
linux-launch-test: ## Open the .deb of dist/ on an Ubuntu version (UBUNTU=24.04, needs Docker)
	mkdir -p build/launch-test
	docker run --rm -v "$(CURDIR)/dist:/dist:ro" -v "$(CURDIR)/tool:/tool:ro" -v "$(CURDIR)/build/launch-test:/out" \
		ubuntu:$(UBUNTU) bash /tool/linux_launch_test.sh /dist/tempitch-linux-amd64.deb /out/launch-ubuntu-$(UBUNTU).png

clean: ## Remove what the builds made
	flutter clean
	rm -rf dist
