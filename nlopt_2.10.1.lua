-- NLopt's upstream CMake defaults enable optional algorithm groups and may
-- build language bindings automatically when their tools are installed. Keep
-- the core small and predictable: use the base C solver set, with every
-- additional algorithm group or binding enabled by an explicit recipe option.
-- LHelper builds a static library by default; -shared is handled by its CMake
-- build helper.
--
-- Recipe options:
--   -cxx       add the StoGO and AGS algorithms implemented in C++.
--   -luksan    add the LGPL Luksan solver algorithms.
--   -fortran   install the Fortran interface (requires a Fortran compiler).
--   -python    build the Python binding (requires Python 3.6+, development
--              files, NumPy and SWIG 3+).
--   -octave    build the GNU Octave interface (requires Octave development files).
--   -matlab    build the MATLAB MEX interface (requires MATLAB and MEX support).
--   -guile     build the GNU Guile binding (requires Guile development files
--              and SWIG 3+).
--   -java      build the Java binding (requires a JDK and SWIG 3+).
--
-- Upstream only builds its SWIG bindings with NLOPT_CXX enabled, so requesting
-- Python, Guile or Java also enables the C++ algorithms.

check_commands("cmake", "ninja")

local requested = {
    cxx = false,
    luksan = false,
    fortran = false,
    python = false,
    octave = false,
    matlab = false,
    guile = false,
    java = false,
}

local option_features = {
    ["-cxx"] = "cxx",
    ["-luksan"] = "luksan",
    ["-fortran"] = "fortran",
    ["-python"] = "python",
    ["-octave"] = "octave",
    ["-matlab"] = "matlab",
    ["-guile"] = "guile",
    ["-java"] = "java",
}

local opts = {}
for _, a in ipairs(options) do
    local feature = option_features[a]
    if feature then
        requested[feature] = true
    else
        -- Preserve LHelper's common options (-shared, -pic, -prefix=...) and
        -- allow package-specific CMake settings such as -DMatlab_ROOT_DIR=...
        opts[#opts + 1] = a
    end
end

local use_swig = requested.python or requested.guile or requested.java
local use_cxx = requested.cxx or use_swig
local python_executable = "python3"
for _, a in ipairs(opts) do
    local executable = a:match("^%-DPython_EXECUTABLE[^=]*=(.*)$")
    if executable and executable ~= "" then
        python_executable = executable
    end
end

if requested.fortran then
    check_commands(getenv("FC") or "gfortran")
end
if use_swig then
    check_commands("swig")
end
if requested.python then
    check_commands(python_executable)
    local _, code = capture({python_executable, "-c", "import numpy"})
    if code ~= 0 then
        fail_config("error: -python requires Python with NumPy installed")
    end
end
if requested.octave then
    check_commands("octave", "octave-config")
end
if requested.guile then
    check_commands("guile")
end
if requested.java then
    check_commands("java", "javac")
end

local function cmake_bool(enabled)
    return enabled and "ON" or "OFF"
end

-- Override upstream's auto-detecting defaults so optional features are only
-- compiled when requested above. Tests are intentionally not a recipe option.
local cmake_features = {
    {"NLOPT_CXX", use_cxx},
    {"NLOPT_LUKSAN", requested.luksan},
    {"NLOPT_FORTRAN", requested.fortran},
    {"NLOPT_PYTHON", requested.python},
    {"NLOPT_OCTAVE", requested.octave},
    {"NLOPT_MATLAB", requested.matlab},
    {"NLOPT_GUILE", requested.guile},
    {"NLOPT_JAVA", requested.java},
    {"NLOPT_SWIG", use_swig},
    {"NLOPT_TESTS", false},
}
for _, feature in ipairs(cmake_features) do
    opts[#opts + 1] = "-D" .. feature[1] .. "=" .. cmake_bool(feature[2])
end

enter_archive("https://github.com/stevengj/nlopt/archive/refs/tags/v" ..
    version .. ".tar.gz")
build_and_install("cmake", table.unpack(opts))
