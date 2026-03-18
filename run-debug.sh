#!/bin/bash
# Usage: ./run.sh [input-dir]
# Runs the konstrukt pipeline. Input directory defaults to "input".

set -e

export INPUT_DIR="${1:-input}"

echo "Loading from: $INPUT_DIR"

mkdir -p output

envsubst < pipeline.yaml | konstrukt -d --config /dev/stdin --in-memory "$@"
