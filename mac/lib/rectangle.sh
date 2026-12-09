#!/bin/bash
configure_rectangle() {
  local saved="$BACKUP_DIR/defaults/com.knollsoft.Rectangle.plist" process_status=0
  if [ "$DRY_RUN" -eq 0 ]; then
    pgrep -x Rectangle >/dev/null || process_status=$?
    if [ "$process_status" -eq 0 ]; then
      die 'Quit Rectangle, then rerun setup to restore its saved preferences.'
    fi
    [ "$process_status" -eq 1 ] || die 'Could not check whether Rectangle is running; preferences were not changed.'
    mkdir -p "$(dirname "$saved")"
    if [ ! -e "$saved" ] && [ ! -e "$saved.absent" ]; then
      if defaults read com.knollsoft.Rectangle >/dev/null 2>&1; then
        defaults export com.knollsoft.Rectangle "$saved" || die 'Could not back up Rectangle preferences.'
      else
        printf 'Domain did not exist before setup.\n' > "$saved.absent"
      fi
    fi
  fi
  run /usr/bin/ruby "$MAC_DIR/lib/rectangle.rb" "$MAC_DIR/config/rectangle/com.knollsoft.Rectangle.plist"
}
