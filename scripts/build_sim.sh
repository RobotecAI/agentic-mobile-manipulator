#!/usr/bin/env bash
# Build the O3DE GameLauncher and project assets.
#
# The O3DE SimulationInterfaces gem needs simulation_interfaces, which build-ros2
# builds into ros2_ws/install. This script sources that overlay at build time, so
# a clean `pixi run -e single-pc-gpu setup` builds in one run.
set -eo pipefail   # no -u: ROS setup scripts reference unbound vars

# Source the ros2_ws overlay built by build-ros2 so the source-built packages
# (simulation_interfaces, robotnik_*, rai_interfaces) are on CMAKE_PREFIX_PATH.
overlay="$DEMO_ROOT/ros2_ws/install/local_setup.bash"
if [ ! -f "$overlay" ]; then
    echo "ERROR: $overlay not found — run 'pixi run build-ros2' first." >&2
    exit 1
fi
# colcon's setup script can return nonzero mid-source; don't let errexit abort.
set +e
# shellcheck source=/dev/null
source "$overlay"
set -e

cd "$DEMO_ROOT/sim"

# O3DE 26.05 is built with the env's clang 18. A cache configured with another
# compiler is reset.
grep -qs "^CMAKE_CXX_COMPILER:.*=$CONDA_PREFIX/bin/clang++$" build/linux/CMakeCache.txt || rm -f build/linux/CMakeCache.txt

# O3DE 26.05 requires C++20; pin it so every configure uses 20, whatever an
# older build dir cached.
#
# The sim links against the pixi env's ROS 2 libraries.
# These flags put the env's libraries (liblttng-ust, ROS 2) on the link and run-time paths.
#
# --allow-shlib-undefined: the O3DE SDK libraries use glibc 2.34 symbols, which
# resolve at run time against the host glibc (Ubuntu 24.04: 2.39).
env_ldflags="-L$CONDA_PREFIX/lib -Wl,-rpath,$CONDA_PREFIX/lib -Wl,-rpath-link,$CONDA_PREFIX/lib -Wl,--disable-new-dtags -Wl,--allow-shlib-undefined"
cmake -B build/linux -G "Ninja Multi-Config" \
    -DCMAKE_EXE_LINKER_FLAGS="$env_ldflags" \
    -DCMAKE_SHARED_LINKER_FLAGS="$env_ldflags" \
    -DCMAKE_MODULE_LINKER_FLAGS="$env_ldflags" \
    -DCMAKE_MODULE_PATH="$O3DE_ENGINE_PATH/cmake" \
    -DCMAKE_C_COMPILER="$CONDA_PREFIX/bin/clang" \
    -DCMAKE_CXX_COMPILER="$CONDA_PREFIX/bin/clang++" \
    -DCMAKE_C_COMPILER_LAUNCHER=ccache \
    -DCMAKE_CXX_COMPILER_LAUNCHER=ccache \
    -DCMAKE_CXX_STANDARD=20 \
    -DLY_DISABLE_TEST_MODULES=ON \
    -DCMAKE_EXPORT_COMPILE_COMMANDS=ON \
    -DLY_STRIP_DEBUG_SYMBOLS=ON

bash "$DEMO_ROOT/scripts/o3de_exec.sh" cmake --build build/linux --config profile \
    --target MobileManipulatorDemo.Assets MobileManipulatorDemo.GameLauncher
