APP := build/Trackpad Flip.app
INSTALLED := /Applications/Trackpad Flip.app

# Passed through to scripts/build-app.sh when set, e.g. `make dmg VERSION=1.2.0`.
export ARCHS VERSION BUILD_NUMBER SIGN_IDENTITY

.PHONY: help build test app dmg run install icon clean

help:
	@echo "make test      Run the unit tests"
	@echo "make app       Build \"$(APP)\""
	@echo "make dmg       Build build/TrackpadFlip.dmg"
	@echo "make run       Build and launch the app"
	@echo "make install   Build and install to /Applications"
	@echo "make icon      Regenerate Resources/AppIcon.icns"
	@echo "make clean     Remove build output"

build:
	swift build

test:
	swift test

app:
	scripts/build-app.sh

dmg: app
	scripts/make-dmg.sh

run: app
	@pkill -x TrackpadFlip && sleep 1 || true
	open "$(APP)"

install: app
	@pkill -x TrackpadFlip && sleep 1 || true
	rm -rf "$(INSTALLED)"
	ditto "$(APP)" "$(INSTALLED)"
	open "$(INSTALLED)"

icon:
	swift scripts/make-icon.swift

clean:
	rm -rf .build build
