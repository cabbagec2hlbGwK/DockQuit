# Makefile for DockQuit

APP_NAME   = DockQuit
VERSION    = 1.0.0
BUILD_DIR  = .build/release
APP_BUNDLE = $(APP_NAME).app
EXECUTABLE = $(APP_NAME)
INSTALL_DIR = /Applications
DMG_NAME   = $(APP_NAME)-$(VERSION).dmg
DMG_STAGING = dmg-staging

.PHONY: all build bundle sign install clean run dmg

all: build bundle sign

build:
	swift build -c release --disable-sandbox

bundle:
	mkdir -p $(APP_BUNDLE)/Contents/MacOS
	mkdir -p $(APP_BUNDLE)/Contents/Resources
	cp .build/release/$(EXECUTABLE) $(APP_BUNDLE)/Contents/MacOS/
	cp Sources/DockQuit/Resources/Info.plist $(APP_BUNDLE)/Contents/
	cp Sources/DockQuit/Resources/*.icns $(APP_BUNDLE)/Contents/Resources/
	cp Sources/DockQuit/Resources/*.png $(APP_BUNDLE)/Contents/Resources/
	# Create a PkgInfo file
	echo "APPL????" > $(APP_BUNDLE)/Contents/PkgInfo

sign:
	codesign --force --deep --sign - $(APP_BUNDLE)

install: all
	@echo "Installing to $(INSTALL_DIR)..."
	rm -rf $(INSTALL_DIR)/$(APP_BUNDLE)
	cp -r $(APP_BUNDLE) $(INSTALL_DIR)/
	@echo "Done! You can now launch $(APP_NAME) from Applications."

clean:
	rm -rf .build
	rm -rf $(APP_BUNDLE)
	rm -rf $(DMG_STAGING)
	rm -f $(DMG_NAME)

dmg: all
	@echo "Creating DMG: $(DMG_NAME)..."
	# Set up staging area
	rm -rf $(DMG_STAGING)
	mkdir -p $(DMG_STAGING)
	cp -r $(APP_BUNDLE) $(DMG_STAGING)/
	# Add symlink to /Applications for drag-to-install
	ln -s /Applications $(DMG_STAGING)/Applications
	# Create a compressed, internet-ready DMG
	hdiutil create \
		-volname "$(APP_NAME)" \
		-srcfolder $(DMG_STAGING) \
		-ov \
		-format UDZO \
		-imagekey zlib-level=9 \
		$(DMG_NAME)
	# Clean up staging
	rm -rf $(DMG_STAGING)
	@echo "Done! DMG created: $(DMG_NAME)"

run: all
	open $(APP_BUNDLE)
