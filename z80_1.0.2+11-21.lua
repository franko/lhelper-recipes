-- z80 is a C99 Z80 emulator distributed as a single source/header pair.
-- Upstream provides no library build system, so a small Meson build file is
-- installed in the source directory and the lhelper Meson build helper
-- compiles and installs the library, its header and its pkg-config file.
--
-- The recipe is based on upstream tag 1.0.2 plus the three commits up to
-- the vendored commit d64fe10a2274e5e40019b1086bf7d8990cbc5f23; the +11-21
-- revision records the November 2021 snapshot.
--
-- A static library is built by default; the -shared option builds the
-- shared library and -pic builds a static library with position independent
-- code.

check_commands("meson", "ninja")

local meson_build = [[
project('z80', 'c',
  version: '@VERSION@',
  license: 'MIT',
  default_options: ['b_staticpic=false'],
)

z80 = library('z80',
  'z80.c',
  include_directories: include_directories('.'),
  install: true,
)

install_headers('z80.h')

pkg = import('pkgconfig')
pkg.generate(z80,
  filebase: 'z80',
  name: 'z80',
  description: 'Z80 CPU emulator',
  url: 'https://github.com/superzazu/z80',
)
]]

enter_archive("https://github.com/superzazu/z80/archive/" ..
    "d64fe10a2274e5e40019b1086bf7d8990cbc5f23.tar.gz")

local f = io.open("meson.build", "w")
f:write((meson_build:gsub("@VERSION@", version)))
f:close()

build_and_install("meson", table.unpack(options))
