APP_NAME := FileAssociations
BINARY_NAME := MacOSFileAssociations
DIST_DIR := dist
APP_DIR := $(DIST_DIR)/$(APP_NAME).app
CONTENTS_DIR := $(APP_DIR)/Contents
MACOS_DIR := $(CONTENTS_DIR)/MacOS
RESOURCES_DIR := $(CONTENTS_DIR)/Resources
PLIST_PATH := $(CONTENTS_DIR)/Info.plist
BUNDLE_ID := com.schibrikov.fileassociations
VERSION := 1.0.0
BUILD := 1

.PHONY: app clean

app:
	swift build -c release
	mkdir -p "$(MACOS_DIR)" "$(RESOURCES_DIR)"
	cp ".build/release/$(BINARY_NAME)" "$(MACOS_DIR)/$(APP_NAME)"
	chmod +x "$(MACOS_DIR)/$(APP_NAME)"
	plutil -create xml1 "$(PLIST_PATH)"
	plutil -replace CFBundleName -string "$(APP_NAME)" "$(PLIST_PATH)"
	plutil -replace CFBundleDisplayName -string "$(APP_NAME)" "$(PLIST_PATH)"
	plutil -replace CFBundleIdentifier -string "$(BUNDLE_ID)" "$(PLIST_PATH)"
	plutil -replace CFBundleExecutable -string "$(APP_NAME)" "$(PLIST_PATH)"
	plutil -replace CFBundlePackageType -string APPL "$(PLIST_PATH)"
	plutil -replace CFBundleVersion -string "$(BUILD)" "$(PLIST_PATH)"
	plutil -replace CFBundleShortVersionString -string "$(VERSION)" "$(PLIST_PATH)"
	plutil -replace LSMinimumSystemVersion -string 13.0 "$(PLIST_PATH)"
	plutil -replace NSPrincipalClass -string NSApplication "$(PLIST_PATH)"
	codesign --force --deep --sign - "$(APP_DIR)"
	@echo "Created: $(APP_DIR)"

clean:
	rm -rf "$(DIST_DIR)"
