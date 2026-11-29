-- ayumi is an AY-3-8910 / YM2149 sound chip emulator distributed as a
-- single source/header pair and has no build system.  Upstream has no
-- releases, so the recipe version is the snapshot month: 11-21 for
-- November 2021 (commit 07c08b4874c359169e4a028edf73f046d8b763e2).
--
-- A small Meson build file is installed in the source directory so that the
-- lhelper Meson build helper can compile and install the library, its header
-- and its pkg-config file.  A static library is built by default; the
-- -shared option builds the shared library and -pic builds a static library
-- with position independent code.

check_commands("meson", "ninja")

local meson_build = [[
project('ayumi', 'c',
  version: '@VERSION@',
  license: 'MIT',
  default_options: ['b_staticpic=false'],
)

cc = meson.get_compiler('c')
m_dep = cc.find_library('m', required: false)

ayumi = library('ayumi',
  'ayumi.c',
  include_directories: include_directories('.'),
  dependencies: m_dep,
  install: true,
)

install_headers('ayumi.h')

pkg = import('pkgconfig')
pkg.generate(ayumi,
  filebase: 'ayumi',
  name: 'ayumi',
  description: 'AY-3-8910 / YM2149 sound chip emulator',
  url: 'https://github.com/true-grue/ayumi',
  libraries: ['-lm'],
)
]]

enter_archive("https://github.com/true-grue/ayumi/archive/" ..
    "07c08b4874c359169e4a028edf73f046d8b763e2.tar.gz")

local f = io.open("meson.build", "w")
f:write((meson_build:gsub("@VERSION@", version)))
f:close()

build_and_install("meson", table.unpack(options))
