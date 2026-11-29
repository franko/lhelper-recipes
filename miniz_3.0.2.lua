-- miniz is built with its upstream CMake build, which installs a static
-- library by default and a shared one when the recipe is given the -shared
-- option.  The upstream Meson file is a minimal WrapDB-oriented file: it
-- only declares a static library and has no install rules, pkg-config file
-- or shared-library versioning, so CMake remains the better build here.
-- The examples, fuzzers and the amalgamation step are not needed for the
-- library itself.
check_commands("cmake", "ninja", "git")

enter_git_repository("https://github.com/richgel999/miniz.git", version)

-- miniz 3.0.2 requires CMake 3.0, which recent CMake releases refuse to
-- accept.  Raising the requirement to 3.5 keeps the build working with both
-- old and new CMake versions.
file_replace("CMakeLists.txt", "cmake_minimum_required(VERSION 3.0)",
    "cmake_minimum_required(VERSION 3.5)")

build_and_install("cmake", "-DBUILD_EXAMPLES=OFF", table.unpack(options))
