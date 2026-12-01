-- Eigen is header-only. Keep the default package to its core headers and the
-- Eigen3 CMake package; upstream enables several optional top-level targets.
-- Build-only extras (tests, docs, demos and benchmarks) are not part of the
-- package. Upstream installs unsupported headers unconditionally, so the recipe
-- removes them unless requested explicitly.
--
-- Recipe options:
--   -unsupported  also install the upstream unsupported header modules.
--   -blas         build Eigen's optional BLAS implementation (requires Fortran).
--   -lapack       build Eigen's optional LAPACK implementation; requires
--                 -blas and a Fortran compiler.

check_commands("cmake", "ninja")

local requested = {
    unsupported = false,
    blas = false,
    lapack = false,
}

local opts = {}
for _, a in ipairs(options) do
    if a == "-unsupported" then
        requested.unsupported = true
    elseif a == "-blas" then
        requested.blas = true
    elseif a == "-lapack" then
        requested.lapack = true
    else
        -- Preserve lhelper's common options (-shared, -pic, -prefix=...) and
        -- allow package-specific CMake settings.
        opts[#opts + 1] = a
    end
end

if requested.lapack and not requested.blas then
    fail_config("error: -lapack requires -blas")
end
if requested.blas then
    local fortran = getenv("FC")
    if not fortran or fortran == "" then fortran = "gfortran" end
    check_commands(fortran)
end
local function cmake_bool(enabled)
    return enabled and "ON" or "OFF"
end

-- Override upstream's top-level defaults so optional build targets are not
-- pulled in just because Eigen is built as the root CMake project. CMake package
-- files and pkg-config metadata are part of the core installation. The .pc file
-- is installed through lhelper's pkg-config path helper below.
local cmake_features = {
    {"BUILD_TESTING", "OFF"},
    {"EIGEN_BUILD_TESTING", "OFF"},
    {"EIGEN_BUILD_BLAS", cmake_bool(requested.blas)},
    {"EIGEN_BUILD_LAPACK", cmake_bool(requested.lapack)},
    {"EIGEN_BUILD_BTL", "OFF"},
    {"EIGEN_BUILD_SPBENCH", "OFF"},
    {"EIGEN_BUILD_DOC", "OFF"},
    {"EIGEN_BUILD_DEMOS", "OFF"},
    {"EIGEN_BUILD_PKGCONFIG", "OFF"},
    {"EIGEN_BUILD_CMAKE_PACKAGE", "ON"},
    {"CMAKE_EXPORT_PACKAGE_REGISTRY", "OFF"},
}
for _, feature in ipairs(cmake_features) do
    opts[#opts + 1] = "-D" .. feature[1] .. "=" .. feature[2]
end

enter_archive("https://gitlab.com/libeigen/eigen/-/archive/" .. version ..
    "/eigen-" .. version .. ".tar.gz")

-- The optional BLAS/LAPACK targets contain several memory-heavy C++ files.
-- Avoid Ninja's all-cores default when the caller has not chosen a limit.
local parallel_level = getenv("CMAKE_BUILD_PARALLEL_LEVEL")
if requested.blas and (not parallel_level or parallel_level == "") then
    setenv("CMAKE_BUILD_PARALLEL_LEVEL", "2")
    local ok, err = pcall(build_and_install, "cmake", table.unpack(opts))
    setenv("CMAKE_BUILD_PARALLEL_LEVEL", parallel_level)
    if not ok then error(err, 0) end
else
    build_and_install("cmake", table.unpack(opts))
end

local prefix = getenv("LHELPER_SYSTEM_PREFIX")
local pc = io.open("eigen3.pc", "w")
pc:write(
    "prefix=" .. prefix .. "\n" ..
    "exec_prefix=${prefix}\n\n" ..
    "Name: Eigen3\n" ..
    "Description: A C++ template library for linear algebra: vectors, matrices, " ..
        "and related algorithms\n" ..
    "Version: " .. version .. "\n" ..
    "Libs:\n" ..
    "Cflags: -I${prefix}/include/eigen3\n")
pc:close()
install_pkgconfig_file("eigen3.pc")

-- Eigen 3.4.1's install rules always add these headers. Keep them out of the
-- default package, but retain them when -unsupported was explicitly requested.
if not requested.unsupported then
    local destdir = getenv("INSTALL_PREFIX") or ""
    if destdir ~= "" then
        local util = require "util"
        local path = destdir .. "/include/eigen3/unsupported"
        local ok, err = util.rm_rf(path)
        if not ok then
            fail_config("error: cannot remove Eigen unsupported headers: " .. tostring(err))
        end
    end
end
