#!/usr/bin/env bash
set -euo pipefail

version="${1:?usage: build-release-assets.sh VERSION}"
mkdir -p dist

# Mirror the Docker build so the Go embed includes the product branding.
cp assets/img/amatoken-logo.png internal/httpapi/static/logo.png
cp assets/img/amatoken-banner.png internal/httpapi/static/banner.png

for target in linux/amd64 linux/arm64 darwin/amd64 darwin/arm64; do
  IFS=/ read -r goos goarch <<< "$target"
  output="dist/amatoken-${goos}-${goarch}"
  printf 'Building %s\n' "$output"
  CGO_ENABLED=0 GOOS="$goos" GOARCH="$goarch" \
    go build -trimpath \
      -ldflags="-s -w -X main.version=${version}" \
      -o "$output" ./cmd/server
  sha256sum "$output" > "${output}.sha256"
done
