#!/bin/bash
# ./build.sh          build the app
# ./build.sh check    also run the self-checks
# ./build.sh install  put the app into /Applications and start it
here="$(cd "$(dirname "$0")" && pwd)"
exec "$here/../scripts/build-app.sh" "$here" "$@"
