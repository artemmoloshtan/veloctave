#!/bin/bash
# Double-click in Finder to run the 1080p performance baseline (about 13 minutes).
# Keep the game window in front and don't touch it until "DONE" appears.
cd "$(dirname "$0")"
bash ./run_sweep.sh
echo
read -n 1 -s -r -p "Finished. Press any key to close."
