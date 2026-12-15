#!/bin/bash
# Called only after common.sh and require_mac; never execute all of stage 1 here.
configure_finder_enter_open() {
  local directory="${XDG_CONFIG_HOME:-$HOME/.config}/karabiner"
  local app='/Applications/Karabiner-Elements.app' version
  if [ "$DRY_RUN" -eq 0 ] && [ -d "$app" ]; then
    version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist" 2>/dev/null || true)"
    case "$version" in
      ''|*[!0-9.]*|.*) die 'Karabiner-Elements 16 or newer is required. Install it with brew install --cask karabiner-elements.' ;;
    esac
    [ "${version%%.*}" -ge 16 ] || die 'Update Karabiner-Elements to 16 or newer for focused text-field detection.'
  elif [ "$DRY_RUN" -eq 0 ]; then
    log 'Karabiner-Elements is not installed. Preparing its configuration only; install with brew install --cask karabiner-elements.'
  fi
  backup "$directory/karabiner.json"
  run /usr/bin/ruby "$MAC_DIR/lib/finder-keys.rb" "$directory/karabiner.json" "$MAC_DIR/config/karabiner/finder-enter-open.json"
  install_file "$MAC_DIR/config/karabiner/finder-enter-open.json" "$directory/assets/complex_modifications/mac-setup-finder.json"
  # Finder handles unmodified Return before menu shortcuts; the old binding only
  # changed the menu label. Restore Cmd+O, which the Karabiner rule actually sends.
  set_default com.apple.finder NSUserKeyEquivalents -dict-add Open '@o'
  log 'Finder Return rule configured. Open Karabiner-Elements and complete its Setup tab (Accessibility, background service and virtual keyboard driver).'
  log 'Then relaunch Finder and verify Return opens, F2 renames, and Return confirms rename/search/Go to Folder.'
}
