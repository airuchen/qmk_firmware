{ pkgs, lib, config, ... }:

# Isolated QMK build environment for the splitkb Aurora Lily58 (wen keymap).
# Enter with `devenv shell`, then run `kb-build` / `kb-flash`.

let
  avrlibc = pkgs.pkgsCross.avr.stdenv.cc.libc;

  # This QMK tree (2024) still imports `appdirs`; newer QMK and the nixpkgs
  # qmk CLI moved to `platformdirs`. Drop this override after rebasing.
  qmk = pkgs.qmk.overridePythonAttrs (old: {
    dependencies = (old.dependencies or [ ]) ++ [ pkgs.python3Packages.appdirs ];
  });

  # avr-gcc from nixpkgs does not find avr-libc's per-MCU-family libraries on
  # its own; same flags as QMK's upstream shell.nix.
  avrIncFlags = lib.concatStringsSep " " [
    "-isystem ${avrlibc}/avr/include"
    "-B${avrlibc}/avr/lib/avr5"
    "-L${avrlibc}/avr/lib/avr5"
    "-B${avrlibc}/avr/lib/avr35"
    "-L${avrlibc}/avr/lib/avr35"
    "-B${avrlibc}/avr/lib/avr51"
    "-L${avrlibc}/avr/lib/avr51"
  ];
in
{
  packages = [
    qmk # QMK CLI (python deps included)
    pkgs.pkgsCross.avr.buildPackages.gcc
    pkgs.pkgsCross.avr.buildPackages.binutils
    avrlibc
    pkgs.avrdude # Caterina (Pro Micro) flashing
    pkgs.gnumake
    pkgs.git
    pkgs.diffutils
    pkgs.which
  ];

  env = {
    QMK_HOME = config.devenv.root;
    # avr-gcc 16 flags code in this 2024 QMK tree (tmk_core/protocol/lufa)
    # that QMK fixed later; keep it a warning, not an error.
    AVR_CFLAGS = "${avrIncFlags} -Wno-error=unused-but-set-variable";
    AVR_ASFLAGS = avrIncFlags;
  };

  enterShell = ''
    # Keep host compile flags away from the avr-gcc wrapper
    unset NIX_CFLAGS_COMPILE_FOR_TARGET
    echo "QMK env ready: kb-build | kb-flash   (QMK_HOME=$QMK_HOME)"
  '';

  scripts.kb-build.exec = ''
    qmk compile -kb splitkb/aurora/lily58 -km wen "$@"
  '';
  scripts.kb-flash.exec = ''
    qmk flash -kb splitkb/aurora/lily58 -km wen "$@"
  '';
}
