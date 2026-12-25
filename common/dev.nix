{
  config,
  pkgs,
  lib,
  ...
}:
let
  llvm = pkgs.llvmPackages;

  clangWithLibcxx = llvm.libcxxClang.override (old: {
    nixSupport = (old.nixSupport or { }) // {
      cc-ldflags = (old.nixSupport.cc-ldflags or [ ]) ++ [
        "-L${lib.getLib llvm.libcxx}/lib"
      ];
    };
  });
in

{
  # add dev stuff
  users.users.lux.packages = [
    clangWithLibcxx
    (llvm.clang-tools.override { enableLibcxx = true; })
    llvm.lld
    llvm.bintools
    pkgs.cmake
    pkgs.ninja
    pkgs.gnumake
    pkgs.zig
    pkgs.nixd
    pkgs.croc
    pkgs.ripgrep
    pkgs.imhex
    pkgs.raddbg
  ];
}
