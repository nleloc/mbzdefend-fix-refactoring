#!/bin/bash

COMMIT="$(git rev-parse --short HEAD)"

echo "Creating module (*.zip)..."
(cd module && zip -r "../mbzdefend_fix_$COMMIT.zip" ./* >/dev/null 2>&1)
# it's a subshell so the directory its standing doesn't affect main script

if [ -f "mbzdefend_fix_$COMMIT.zip" ]; then
  echo "Module saved to [mbzdefend_fix_$COMMIT.zip], try to flash it :>"
else
  echo "Didn't found [mbzdefend_fix_$COMMIT.zip]"
  echo "Try fetch repo and use command again!"
  echo "If your system doesn't have [zip], pls install it"
fi
