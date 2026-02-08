APP_NAME = ClaudeUsageMonitor
BUNDLE = $(APP_NAME).app
INSTALL_DIR = /Applications
LAUNCH_AGENT = com.claude.usage-monitor.plist
LAUNCH_AGENTS_DIR = $(HOME)/Library/LaunchAgents

DMG_NAME = $(APP_NAME).dmg
DMG_TEMP = dmg-staging

.PHONY: build install uninstall run autostart autostart-remove clean dmg

build:
	@echo "Building $(APP_NAME)..."
	@mkdir -p "$(BUNDLE)/Contents/MacOS"
	@swiftc -O -o "$(BUNDLE)/Contents/MacOS/$(APP_NAME)" UsageMonitor.swift -framework Cocoa -framework Security
	@cp Info.plist "$(BUNDLE)/Contents/"
	@echo "Done → $(BUNDLE)"

install: build
	@echo "Installing to $(INSTALL_DIR)..."
	@rm -rf "$(INSTALL_DIR)/$(BUNDLE)"
	@cp -R "$(BUNDLE)" "$(INSTALL_DIR)/"
	@echo "Installed → $(INSTALL_DIR)/$(BUNDLE)"

uninstall:
	@echo "Uninstalling..."
	@rm -rf "$(INSTALL_DIR)/$(BUNDLE)"
	@rm -f "$(LAUNCH_AGENTS_DIR)/$(LAUNCH_AGENT)"
	@launchctl unload "$(LAUNCH_AGENTS_DIR)/$(LAUNCH_AGENT)" 2>/dev/null || true
	@echo "Done"

run: build
	@pkill -f $(APP_NAME) 2>/dev/null || true
	@sleep 0.5
	@open -n "$(BUNDLE)"

autostart: install
	@echo "Setting up auto-start on login..."
	@mkdir -p "$(LAUNCH_AGENTS_DIR)"
	@sed "s|__INSTALL_DIR__|$(INSTALL_DIR)|g" $(LAUNCH_AGENT) > "$(LAUNCH_AGENTS_DIR)/$(LAUNCH_AGENT)"
	@launchctl unload "$(LAUNCH_AGENTS_DIR)/$(LAUNCH_AGENT)" 2>/dev/null || true
	@launchctl load "$(LAUNCH_AGENTS_DIR)/$(LAUNCH_AGENT)"
	@echo "Will auto-start on login"

autostart-remove:
	@launchctl unload "$(LAUNCH_AGENTS_DIR)/$(LAUNCH_AGENT)" 2>/dev/null || true
	@rm -f "$(LAUNCH_AGENTS_DIR)/$(LAUNCH_AGENT)"
	@echo "Auto-start removed"

dmg: build
	@echo "Creating DMG..."
	@rm -rf "$(DMG_TEMP)" "$(DMG_NAME)"
	@mkdir -p "$(DMG_TEMP)"
	@cp -R "$(BUNDLE)" "$(DMG_TEMP)/"
	@ln -s /Applications "$(DMG_TEMP)/Applications"
	@hdiutil create -volname "$(APP_NAME)" -srcfolder "$(DMG_TEMP)" -ov -format UDZO "$(DMG_NAME)"
	@rm -rf "$(DMG_TEMP)"
	@echo "Done → $(DMG_NAME)"

clean:
	@rm -rf "$(BUNDLE)" "$(DMG_TEMP)" "$(DMG_NAME)"
	@echo "Cleaned"
