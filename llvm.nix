{ src, clang, cmake, gcc, lib, makeWrapper, ninja, python3, stdenv
, targetPlatform, ... }:
let
  gccForLibs = stdenv.cc.cc;

  # These flags are essential and will be baked into the compiler.
  runtimeCompileFlags = lib.strings.concatStringsSep " " [
    "-B${gccForLibs}/lib/gcc/${targetPlatform.config}/${gccForLibs.version}"
    "-B${stdenv.cc.libc}/lib"
    "-isystem ${gcc.cc}/include/c++/${gcc.version}"
    "-isystem ${gcc.cc}/include/c++/${gcc.version}/${targetPlatform.config}"
    "-isystem ${stdenv.cc.libc.dev}/include"
    # some of these flags won't be used all the time
    "-Wno-unused-command-line-argument"
  ];

  runtimeLinkFlags = lib.strings.concatStringsSep " " [
    "-L${gccForLibs}/lib"
    "-L${gccForLibs}/lib/gcc/${targetPlatform.config}/${gccForLibs.version}"
    "-L${stdenv.cc.libc}/lib"
  ];
  # The wrapCC call has been REMOVED. We now return the derivation directly.
in stdenv.mkDerivation {
  pname = "llvm-jank";
  version = "22.0.0-git";
  inherit src;

  nativeBuildInputs = [ cmake ninja clang python3 makeWrapper ];

  cmakeDir = "../llvm";
  cmakeFlags = [
    (lib.cmakeFeature "CMAKE_BUILD_TYPE" "Release")
    (lib.cmakeFeature "CMAKE_C_COMPILER" "${clang}/bin/clang")
    (lib.cmakeFeature "CMAKE_CXX_COMPILER" "${clang}/bin/clang++")
    (lib.cmakeBool "LLVM_BUILD_LLVM_DYLIB" true)
    (lib.cmakeBool "LLVM_LINK_LLVM_DYLIB" true)
    (lib.cmakeFeature "LLVM_ENABLE_PROJECTS" "clang")
    (lib.cmakeFeature "LLVM_TARGETS_TO_BUILD" "host")
    (lib.cmakeBool "LLVM_ENABLE_EH" true)
    (lib.cmakeBool "LLVM_ENABLE_RTTI" true)
    (lib.cmakeBool "LLVM_INCLUDE_BENCHMARKS" false)
    (lib.cmakeBool "LLVM_ENABLE_BINDINGS" false)
    (lib.cmakeBool "LLVM_INCLUDE_EXAMPLES" false)
    (lib.cmakeBool "LLVM_INCLUDE_TESTS" false)
    (lib.cmakeBool "LLVM_ENABLE_ZSTD" false)
    (lib.cmakeBool "LLVM_BUILD_OCAML_BINDINGS" false)
    (lib.cmakeBool "LLVM_ENABLE_OCAMLDOC" false)
    (lib.cmakeFeature "C_INCLUDE_DIRS" "${gcc.libc.dev}/include")
    (lib.cmakeFeature "LLVM_ENABLE_RUNTIMES" "libunwind;compiler-rt")
    (lib.cmakeBool "LLVM_ENABLE_PER_TARGET_RUNTIME_DIR" false)
    (lib.cmakeBool "LIBUNWIND_ENABLE_SHARED" false)
    (lib.cmakeBool "LIBUNWIND_ENABLE_STATIC" true)
  ];

  preConfigure = ''
    cmakeFlagsArray+=(
      # Apply flags to the whole project to bake them in.
      "-DCMAKE_CXX_FLAGS=${runtimeCompileFlags}"
      "-DCMAKE_SHARED_LINKER_FLAGS_INIT=${runtimeLinkFlags}"
      "-DCMAKE_EXE_LINKER_FLAGS_INIT=${runtimeLinkFlags}"

      # We still need to pass them to libunwind explicitly since it has a
      # separate configuration step within the main build.
      "-DLIBUNWIND_CXX_FLAGS=${runtimeCompileFlags}"
      "-DLIBUNWIND_LINK_FLAGS=${runtimeLinkFlags}"
    )
  '';

  passthru.isClang = true;
}
