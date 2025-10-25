#!/usr/bin/env bash
set -euo pipefail

declare -r PACKAGING_DIR=`cd -- "$(dirname "$0")" >/dev/null 2>&1; pwd -P`
declare -r CFLAGS="-O3 -marm -mtune=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard -march=armv7-a -Wall"
declare -r LDFLAGS="-lSDL2 -s"
declare -r BUILD_DIR="build-miyoo-a30"

main() {
	# ensure we are in devilutionx root
	cd "$PACKAGING_DIR/../.."

	rm -f "$BUILD_DIR/CMakeCache.txt"
	build_sdl2
	cmake_configure -DCMAKE_BUILD_TYPE=Release
	cmake_build
	package_spruce
}

cmake_configure() {
	cmake -S. -B"$BUILD_DIR" \
		-DTARGET_PLATFORM=miyoo_a30 \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_TOOLCHAIN_FILE="${PACKAGING_DIR}/toolchainfile.cmake" \
		-DBUILD_TESTING=OFF \
		-DDISABLE_DEMOMODE=ON \
		"$@"
}

cmake_build() {
	cmake --build "$BUILD_DIR" -j $(getconf _NPROCESSORS_ONLN)
}

build_sdl2() {
	# make clean folder for custom SDL build
	rm -rf $BUILD_DIR/SDL2
	mkdir  $BUILD_DIR/SDL2

	# clone the repo and build the lib
	cd $BUILD_DIR/SDL2
	git clone https://github.com/libsdl-org/SDL.git --branch release-2.30.x .

  mkdir build
  cd build

  ../configure \
    --host=arm-linux-gnueabihf \
    --prefix=/opt/miyooa30-toolchain/usr/arm-linux-gnueabihf/sysroot/usr \
    --disable-video-opengl \
    --disable-video-opengles \
    --disable-video-vulkan \
    --disable-video-x11

  make -j$(nproc)
  make install

	# change back to devilutionx root
	cd "$PACKAGING_DIR/../.."
}

prepare_spruce_skeleton() {
	mkdir -p $BUILD_DIR/SpruceOS

	# Copy basic skeleton
	cp -rf  Packaging/miyoo_a30/skeleton_SpruceOS/* $BUILD_DIR/SpruceOS
}

package_spruce() {
	prepare_spruce_skeleton
	# copy assets mpq
	cp -f $BUILD_DIR/devilutionx.mpq "$BUILD_DIR/SpruceOS/Roms/PORTS/Games/Diablo (DevilutionX)/devilutionx.mpq"
	# copy executable
	cp -f $BUILD_DIR/devilutionx "$BUILD_DIR/SpruceOS/Roms/PORTS/Games/Diablo (DevilutionX)/devilutionx"

	rm -f $BUILD_DIR/spruce.zip

	cd $BUILD_DIR/SpruceOS
	zip -r ../devilutionx-miyoo-a30-spruce-os.zip .
	cd "$PACKAGING_DIR/../.."
}

main
