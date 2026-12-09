{ mkMachine, ... }:

mkMachine { } (
  {
    lib,
    pkgs,
    config,
    ...
  }:

  let
    interface = "enp6s0";
  in
  {

    system.stateVersion = "22.05";

    imports = [
      ./hardware-configuration.nix
      ./pipewire.nix
    ];

    wat.installer.btrfs = {
      enable = true;
      installDisk = "/dev/disk/by-id/nvme-Samsung_SSD_980_PRO_2TB_S69ENF0R215215M";
      swapSize = "8GiB";
      luks.enable = true;
    };

    wat.thelegy.builder.enable = true;
    wat.thelegy.devUsers.enable = true;
    wat.thelegy.prebuild.enable = true;
    wat.thelegy.syncthing.enable = true;
    wat.thelegy.workstation.enable = true;

    # Match the installed path so the updater relaunches T3 the same way.
    boot.binfmt.registrations.appimage.interpreter =
      let
        appimageRun = "${pkgs.appimage-run}/bin/appimage-run";
        t3AppImage = "${config.users.users.beinke.home}/.local/share/appimages/t3_code_beta.appimage";
      in
      lib.mkForce (
        toString (
          pkgs.writeShellScript "sirrah-appimage-launcher" ''
            set -euo pipefail

            image=$1
            shift

            if [[ "$image" != ${lib.escapeShellArg t3AppImage} ]]; then
              exec ${appimageRun} "$image" "$@"
            fi

            # Use appimage-run only for extraction. AppRun starts from this host shell.
            workdir=$(${pkgs.coreutils}/bin/mktemp -d)
            trap '${pkgs.coreutils}/bin/rm -rf -- "$workdir"' EXIT
            ${appimageRun} -x "$workdir/appdir" "$image"

            export APPIMAGE="$image" APPDIR="$workdir/appdir" ARGV0="$image" OWD="$PWD"
            "$APPDIR/AppRun" "$@"
          ''
        )
      );

    # T3 uses nix-ld when its extracted payload runs on the host.
    programs.nix-ld.libraries = [
      pkgs.alsa-lib
      pkgs.at-spi2-core
      pkgs.cairo
      pkgs.cups
      pkgs.dbus
      pkgs.expat
      pkgs.glib
      pkgs.gtk3
      pkgs.libgbm
      pkgs.libsecret
      pkgs.libx11
      pkgs.libxcb
      pkgs.libxcomposite
      pkgs.libxdamage
      pkgs.libxext
      pkgs.libxfixes
      pkgs.libxkbcommon
      pkgs.libxrandr
      pkgs.nspr
      pkgs.nss
      pkgs.pango
    ];

    wat.thelegy.traefik = {
      enable = true;
      dnsProvider = "desec";
    };

    networking.useDHCP = false;
    networking.interfaces.${interface}.useDHCP = true;

    boot.loader.efi.canTouchEfiVariables = true;

    boot.kernelParams = [ "acpi_enforce_resources=lax" ];
    boot.kernelModules = [ "nct6775" ];

    boot.initrd.availableKernelModules = [ "igc" ];
    wat.thelegy.ssh-unlock = {
      enable = true;
      inherit interface;
    };

    # Enable systemd-networkd in addition to NetworkManager
    systemd.network.enable = true;
    systemd.network.wait-online.enable = false;

    wat.thelegy.libvirtd.enable = true;

    hardware.cpu.amd.updateMicrocode = true;
    powerManagement.cpuFreqGovernor = "schedutil";

    hardware.graphics.extraPackages = [
      #rocm-opencl-icd
      #rocm-opencl-runtime
      pkgs.rocmPackages.clr.icd
    ];

    environment.variables.AMD_VULKAN_ICD = "RADV";

    services.hardware.openrgb.enable = true;

    services.flatpak.enable = true;

    hardware.bluetooth.enable = true;

    services.languagetool = {
      enable = true;
    };

    networking.firewall.allowedUDPPorts = [
      24727 # AusweisApp
    ];

    networking.firewall.allowedTCPPorts = [
      3773 # T3
      4321
      8080
      46898
      46899

      11434 # ollama
    ];

    boot.binfmt.emulatedSystems = [
      "aarch64-linux"
      "armv7l-linux"
    ];

    users.groups.libvirt = { };
    users.users.beinke.extraGroups = [
      "vboxusers"
      "dialout"
      "libvirt"
      "adbusers"
    ];

    users.users.beinke.packages = [
      #BeatSaberModManager
      pkgs.blender
      pkgs.patchelf
    ];

    environment.pathsToLink = [ "/libexec" ];
    services.xserver = {
      enable = true;
      displayManager.startx.enable = true;
      desktopManager.xterm.enable = false;
      desktopManager.xfce.enable = true;
      windowManager.i3.enable = true;
    };
    services.displayManager.defaultSession = "xfce";

    hardware.amdgpu.opencl.enable = true;

    nixpkgs.config.rocmSupport = true;

    services.ollama = {
      enable = true;
      host = "[::]";
      loadModels = [
        "minicpm-v"
        "qwen3:8b"
        "qwen2.5:14b-instruct"
      ];
    };

    hardware.sane = {
      enable = true;
      drivers.scanSnap.enable = true;
    };

  }
)
