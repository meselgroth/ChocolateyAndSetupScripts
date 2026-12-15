#!/bin/bash
configure_iterm2() {
  local saved="$BACKUP_DIR/defaults/com.googlecode.iterm2.plist" process_status=0
  if [ "$DRY_RUN" -eq 0 ]; then
    pgrep -x iTerm2 >/dev/null || process_status=$?
    if [ "$process_status" -eq 0 ]; then
      die 'Quit iTerm2 and rerun setup from Apple Terminal to restore its saved preferences.'
    fi
    [ "$process_status" -eq 1 ] || die 'Could not check whether iTerm2 is running; preferences were not changed.'
    mkdir -p "$(dirname "$saved")"
    if [ ! -e "$saved" ] && [ ! -e "$saved.absent" ]; then
      if defaults read com.googlecode.iterm2 >/dev/null 2>&1; then
        defaults export com.googlecode.iterm2 "$saved" || die 'Could not back up iTerm2 preferences.'
      else
        printf 'Domain did not exist before setup.\n' > "$saved.absent"
      fi
    fi
  fi
  run /usr/bin/ruby "$MAC_DIR/lib/iterm2.rb" "$MAC_DIR/config/iterm2/com.googlecode.iterm2.plist"
}
