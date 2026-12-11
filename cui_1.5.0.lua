-- CUI uses CUI_BUILD_SHARED instead of CMake's BUILD_SHARED_LIBS.
-- Keep the upstream defaults for the app layer and optional features; these
-- can be changed with CMake options passed to the recipe.
-- -examples builds and installs the examples under bin/cui-examples.
check_commands("cmake", "ninja", "git")

local opts = {"-DCUI_BUILD_EXAMPLES=OFF", "-DCUI_BUILD_TESTS=OFF"}
local shared, examples = false, false
for _, a in ipairs(options) do
    if a == "-examples" then
        examples = true
    else
        if a == "-shared" then shared = true end
        opts[#opts + 1] = a
    end
end
if shared then
    opts[#opts + 1] = "-DCUI_BUILD_SHARED=ON"
end
if examples then
    opts[#opts + 1] = "-DCUI_BUILD_EXAMPLES=ON"
end

enter_git_repository("https://github.com/yappologistic/CUI.git", "v" .. version)
-- Upstream builds examples but has no install rules for them. Install each
-- target in a dedicated directory to avoid collisions with common program names.
file_replace("examples/CMakeLists.txt", "    cui_app_target(${name})",
    "    install(TARGETS ${name} RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}/cui-examples BUNDLE DESTINATION ${CMAKE_INSTALL_BINDIR}/cui-examples)\n    cui_app_target(${name})")
file_replace("CMakeLists.txt", "if(CUI_BUILD_EXAMPLES AND CUI_WITH_APP)",
    "include(GNUInstallDirs)\nif(CUI_BUILD_EXAMPLES AND NOT CUI_WITH_APP)\n    message(FATAL_ERROR \"CUI examples require CUI_WITH_APP\")\nendif()\n\nif(CUI_BUILD_EXAMPLES AND CUI_WITH_APP)")
build_and_install("cmake", table.unpack(opts))
