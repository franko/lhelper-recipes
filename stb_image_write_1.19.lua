-- stb_image_write is a single-header library with no build system.  Upstream
-- has no release tags, so the recipe pins the commit that bumped the header to
-- version 1.19 (6b5799bae8a1fe3792691ef4b72ae26434c3e799, 2026-11-19).
--
-- The implementation is compiled into a real library, so consumers only have
-- to #include <stb_image_write.h> and link with -lstb_image_write, without
-- defining STB_IMAGE_WRITE_IMPLEMENTATION in one of their own sources.
--
-- A small Meson build file is installed in the source directory so that the
-- lhelper Meson build helper can compile and install the library, its header
-- and its pkg-config file.  A static library is built by default; the -shared
-- option builds the shared library and -pic builds a static library with
-- position independent code.

check_commands("meson", "ninja")

local meson_build = [[
project('stb_image_write', 'c',
  version: '@VERSION@',
  license: 'MIT OR Unlicense',
  default_options: ['b_staticpic=false'],
)

cc = meson.get_compiler('c')
m_dep = cc.find_library('m', required: false)

stb_image_write = library('stb_image_write',
  'stb_image_write.c',
  include_directories: include_directories('.'),
  dependencies: m_dep,
  install: true,
)

install_headers('stb_image_write.h')

pkg = import('pkgconfig')
pkg.generate(stb_image_write,
  filebase: 'stb_image_write',
  name: 'stb_image_write',
  description: 'Image writing library for PNG, BMP, TGA, JPEG and HDR',
  url: 'https://github.com/nothings/stb',
  libraries: ['-lm'],
)
]]

enter_archive("https://github.com/nothings/stb/archive/" ..
    "6b5799bae8a1fe3792691ef4b72ae26434c3e799.tar.gz")

-- The header only declares the API; the implementation needs exactly one
-- translation unit with STB_IMAGE_WRITE_IMPLEMENTATION defined.
local impl = io.open("stb_image_write.c", "w")
impl:write([[
#define STB_IMAGE_WRITE_IMPLEMENTATION
#include "stb_image_write.h"
]])
impl:close()

local f = io.open("meson.build", "w")
f:write((meson_build:gsub("@VERSION@", version)))
f:close()

build_and_install("meson", table.unpack(options))
