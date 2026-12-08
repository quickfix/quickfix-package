#!/bin/bash

set -e

echo "Building docker images for target platforms..."
# Each image is pinned to the other architecture so its target is always a cross-compile.
# `rake native:<platform> gem` also builds the extension for the image's own platform with the
# image's Ruby (4.0). When that platform is the target (e.g. the aarch64 image running natively
# on an Apple Silicon Mac), that build is what gets packaged: the gem links libruby.so.4.0 and
# cannot load on Ruby 3.4. The pinned image runs under emulation on hosts of the other
# architecture, which is slow.
docker build --platform linux/amd64 -f platforms/aarch64-linux.Dockerfile -t rake-dock-aarch64-linux .
docker build --platform linux/arm64 -f platforms/x86_64-linux.Dockerfile -t rake-dock-x86_64-linux .

echo "Cleaning up previous builds..."
rake clobber
rake clean

echo "Building aarch64-linux..."
RCD_IMAGE=rake-dock-aarch64-linux rake gem:aarch64-linux --trace

echo "Building x86_64-linux..."
RCD_IMAGE=rake-dock-x86_64-linux rake gem:x86_64-linux --trace

echo "Building for the host target..."
rake native gem

echo "Cleaning up..."
rake clean

echo "Pushing gems..."
pushd pkg
for gem_file in *.gem; do
  gem push "$gem_file"
done
popd

echo "Done!"