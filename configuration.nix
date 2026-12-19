# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://nixos.org and in the NixOS manual (`nixos-help`).
# *remember to git add what you modified and then
# *sudo nixos-rebuild switch --flake .#warhammer

{
  config,
  lib,
  pkgs,
  inputs,
  pkgs-unstable,
  ...
}:

let
  otrPkg = pkgs.callPackage ./pkgs/otr.nix { };
  zoolanderPkg = pkgs.callPackage ./pkgs/zoolander.nix { otr = otrPkg; };
  otterGreeter = pkgs.callPackage ./pkgs/otter-greeter.nix {
    otr = otrPkg;
    zoolander = zoolanderPkg;
  };
  # Inside `let ... in` at top of configuration.nix:
  otterSessionShell = pkgs.writeShellScript "otter-session-shell" ''
    [ -r /etc/profile ] && . /etc/profile
    [ -r "/etc/profiles/per-user/$USER/etc/profile.d/hm-session-vars.sh" ] && . "/etc/profiles/per-user/$USER/etc/profile.d/hm-session-vars.sh"
    export PATH="/run/wrappers/bin:/etc/profiles/per-user/$USER/bin:$PATH"
    exec /run/current-system/sw/bin/bash "$@"
  '';
in

{
  # MERGED IMPORTS BLOCK: Combined hardware scan and Umbriel compositor module
  imports = [
    ./hardware-configuration.nix
    inputs.umbriel.nixosModules.default
  ];

  # Allow Unfree packages
  nixpkgs.config.allowUnfree = true;

  nix.extraOptions = ''
    !include /etc/nix/access-tokens.conf
  '';

  # Use the systemd-boot EFI boot loader.
  #boot.loader.systemd-boot.enable = true;
  #boot.loader.efi.canTouchEfiVariables = true;
  #boot.loader.systemd-boot.configurationLimit = 15;

  # Use the Limine EFI boot loader with collapsible generation submenus & 4K wallpaper
  boot.loader = {
    efi = {
      canTouchEfiVariables = true;
      efiSysMountPoint = "/boot";
    };
    timeout = 5;

    limine = {
      enable = true;
      maxGenerations = 12;
      style = {
        wallpapers = [ ./assets/limine-wallpaper.png ];
        wallpaperStyle = "stretched"; # Options: "stretched", "centered", "tiled"
        backdrop = "0b0f17";
        interface = {
          resolution = "3840x2160";
          branding = "Warhammer NixOS";
          brandingColor = "14"; # 0=black, 1=red, 2=green, 3=yellow, 4=blue, 5=magenta, 6=cyan, 7=white
        };
        graphicalTerminal = {
          margin = 400;         # Pushes the menu box inward toward the center on 3840x2160
          marginGradient = 0;
          background = "ff000000";
          font.scale = "2x2";  # Optional subtle fade around the box border (0 for sharp edge)
        };
      };
    };
  };

  nix.settings.auto-optimise-store = true;

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  # VIRTUAL IN-MEMORY SWAP: Fast, compressed block device in your RAM pool
  zramSwap = {
    enable = true;
    algorithm = "zstd"; # Fast memory compression
    memoryPercent = 50; # Allocates up to 50% of your RAM space for compression
  };

  # Enable Ollama with native NVIDIA CUDA hardware acceleration
  services.ollama = {
    enable = true;
    package = pkgs.ollama-cuda; # FIXED: Replaced acceleration string with direct CUDA package target
  };

  # Use latest kernel.
  boot.kernelPackages = pkgs-unstable.linuxPackages_latest;

  # CRUCIAL NVIDIA DRM BOOT FLAGS... fixed waitpid / child process crashes
  boot.kernelParams = [
    "nvidia-drm.modeset=1"
    "nvidia-drm.fbdev=1"
    "loglevel=3"
    "sched_cluster=1" # Tweak 1 unleash ryzen 3d v-cache scheduling EEVDF
    "nvme_core.default_ps_max_latency_us=0" # max out nvme disko storage pipelines
    "processor.max_cstate=1" # zero workspace tiling micro-stutter disables the kernels aggressive cpu tpm
    "usbcore.quirks=28e9:31e2:g" # Fix for Ducky OK-HE input interrupt endpoint drive clash
  ];

  # Virtual Memory Controller Tuning for In-Memory ZRAM
  boot.kernel.sysctl = {
    # Aggressively offload idle memory blocks into compressed ZRAM cache early
    "vm.swappiness" = 100;

    # Keeps your file manager directory navigation (Yazi) instantly cached in memory
    "vm.vfs_cache_pressure" = 50;
  };

  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.graphics.enable = true;

  # Correct RTX 5080 module setting
  hardware.nvidia = {
    modesetting.enable = true;
    open = true;
  };

  services.udev.extraRules = ''
    SUBSYSTEM=="usb", ATTRS{idVendor}=="2022", ATTRS{idProduct}=="0522", MODE="0666", TAG+="uaccess"
    SUBSYSTEM=="hidraw", ATTRS{idVendor}=="2022", ATTRS{idProduct}=="0522", MODE="0666", TAG+="uaccess"
    KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="046d", ATTRS{idProduct}=="c0a9", MODE="0666", TAG+="uaccess"
    KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="28e9", ATTRS{idProduct}=="31e2", MODE="0666", TAG+="uaccess"
    KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="3233", MODE="0666", TAG+="uaccess"
  '';
  
  # Automatically enforce user ownership over the LVM storage mount on boot
  system.activationScripts.mylm-permissions = {
    text = ''
      mkdir -p /mnt/mylm
      chown -R fearless:users /mnt/mylm
      chmod -R u+rwX,g+rX,o-rwx /mnt/mylm
    '';
    deps = [ ];
  };
  # Noctalia Shell v5
  # programs.noctalia.systemd.enable = true;

  # Enable Hyprland Natively

  programs.hyprland = {
    enable = true;
    withUWSM = false;
    xwayland.enable = true;
   };

  # Make absolutely sure default unit stays on text mode for now
  #systemd.defaultUnit = lib.mkForce "multi-user.target";

  # Enable the compositor system-wide
  programs.umbriel.enable = true;

  # Set up Cachix to grab pre-built binaries securely
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    extra-substituters = [
      "https://umbriel.cachix.org"
      "https://noctalia.cachix.org"
    ];
    extra-trusted-public-keys = [
      "umbriel.cachix.org-1:JfNq/2yg2S6D6z4Z2dVSZrZlDPQTKtexB6GAVLD98nw="
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };

  # Required daemon dependencies for Noctalia's system modules
  networking.networkmanager.enable = true;
  hardware.bluetooth.enable = true;
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;

  # Nvidia specifics: ensure Wayland app compatibility
  environment.sessionVariables = {
    __GL_SHADER_DISK_CACHE = "1";
    __GL_SHADER_DISK_CACHE_SIZE = "10737418240";  
    NIXOS_OZONE_WL = "1";
    QT_AUTO_SCREEN_SCALE_FACTOR = "1";
    QT_QPA_PLATFORMTHEME = "qt5ct";
    GTK_THEME = "Adwaita:dark";
    __GL_THREADED_OPTIMIZATIONS = "1";
    VK_ICD_FILENAMES = "/run/opengl-driver/share/vulkan/icd.d/nvidia_icd.json";
    #ALSA_CONFIG_UCM2 = "/etc/alsa/ucm2";
  };

  # Network (wired ethernet auto-dhcp)
  networking.hostName = "warhammer";
  networking.useDHCP = pkgs.lib.mkDefault true;

  # Set your time zone.
  time.timeZone = "America/Los_Angeles";

  # Enable CUPS to print documents.
  services.printing = {
    enable = true;
    drivers = [ pkgs.hplip ];
  };

  # AUTOMATIC WIRELESS PRINTER DISCOVERY & .LOCAL HOSTNAME PUBLISHING
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
    settings.publish = {
      "disable-publishing" = false;
      "publish-addresses" = true;
      "publish-workstation" = true;
    };
  };

  services.openssh = {
    enable = true;
    settings = {
    PasswordAuthentication = true;
    PermitRootLogin = "no";
   };
 };

  services.gvfs.enable = true;
  
  # Enable sound.
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    extraConfig.pipewire."99-quantum" = {
      "context.properties" = {
        "default.clock.quantum" = 1024;
        "default.clock.min-quantum" = 1024;
      };
    };
    wireplumber = {
      enable = true;
      extraConfig."99-audio-devices" = {
        "monitor.alsa.rules" = [
          {
            matches = [
              { "node.name" = "alsa_output.usb-Audioengine_Audioengine_HD3_AE20150021600001-00.analog-stereo"; }
            ];
            actions = {
              update-props = {
                "session.suspend-timeout-seconds" = 0;
                "api.alsa.period-size" = 1024;
                "api.alsa.headroom" = 1024;
              };
            };
          }
          {
            matches = [
              { "node.name" = "alsa_output.usb-Generic_USB_Audio-00.pro-output-1"; }
            ];
            actions = {
              update-props = {
                "session.suspend-timeout-seconds" = 0;
              };
            };
          }
        ];
      };
    };
  };

  systemd.user.targets.zoolander-session = {
    unitConfig = {
      Description = "Zoolander compositor session";
      Documentation = [ "man:systemd.special(7)" ];
      BindsTo = [ "graphical-session.target" ];
      Wants = [ "graphical-session-pre.target" ];
      After = [ "graphical-session-pre.target" ];
    };
  };

  xdg.portal = {
    enable = true;
    wlr.enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config = {
      Zoolander.default = [ "gtk" "wlr" ];
      zoolander.default = [ "gtk" "wlr" ];
    };
  };

  services.pipewire.wireplumber.extraConfig."99-asus-front-panel" = {
    "monitor.alsa.rules" = [
      {
        matches = [
          {
            "device.vendor.id" = "0x0b05";
            "device.product.id" = "0x1b7c";
          }
        ];
        actions = {
          update-props = {
            "device.profile" = "pro-audio";
          };
        };
      }
      {
        matches = [
          {
            "node.name" = "alsa_output.usb-Generic_USB_Audio-00.pro-output-1";
          }
        ];
        actions = {
          update-props = {
            "node.description" = "Front Headphones (ESS ES9219 DAC)";
            "audio.format" = "S32LE";
            "audio.allowed-rates" = "44100,48000,88200,96000,176400,192000";
            "session.suspend-timeout-seconds" = 0;
            "priority.driver" = 2000;
            "priority.session" = 2000;
          };
        };
      }
      
      # ADD THIS BLOCK FOR YOUR ANTLION MODMIC:
      {
        matches = [
          {
            "node.name" = "~alsa_input.usb-Antlion.*";
          }
        ];
        actions = {
          update-props = {
            "node.description" = "Antlion Wireless ModMic";
            "priority.driver" = 3000;
            "priority.session" = 3000;
          };
        };
      }
    ];
  };

systemd.user.services.wireplumber.serviceConfig.ExecStartPost = [
  (pkgs.writeShellScript "unmute-asus-front-panel" ''
    sleep 1
    for c in /proc/asound/card[0-9]*; do
      ${pkgs.alsa-utils}/bin/amixer -c "''${c##*card}" set PCM,0 100% unmute 2>/dev/null || true
      ${pkgs.alsa-utils}/bin/amixer -c "''${c##*card}" set PCM,1 100% unmute 2>/dev/null || true
    done
  '')
];

  services.pipewire.extraConfig.pipewire."92-low-latency-hifi" = {
    "context.properties" = {
      "default.clock.rate" = 48000;
      "default.clock.allowed-rates" = [ 44100 48000 88200 96000 176400 192000 ];
      "default.clock.quantum" = 1024;
      "default.clock.min-quantum" = 256;
      "default.clock.max-quantum" = 2048;
    };
    "stream.properties" = {
      "resample.quality" = 10;
    };
  };
            
  # Define your personal user account
  users.users.fearless = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
  };

  # Force Qt applications to use standard portal settings for theming
  qt = {
    enable = true;
    platformTheme = "qt5ct";
    style = "adwaita-dark";
  };

  # Enables the system configuration registry pipeline
  programs.dconf.enable = true;

  # Enable FUSE for AppImages, LMO, and Mod Organizer virtualization layer routing
  boot.supportedFilesystems = [ "fuse" ];
  programs.fuse.userAllowOther = true;

  # CLEANED UP INLINE DEFINITION: Handles python dependencies and unsets Qt variables cleanly
  programs.appimage = {
    enable = true;
    binfmt = true;
    package =
      let
        basePackage = pkgs.appimage-run.override {
          extraPkgs = pkgs: [
            pkgs.python3
            pkgs.icu
            pkgs.libxcrypt-legacy
            pkgs.zstd
          ];
        };
      in
      basePackage.overrideAttrs (oldAttrs: {
        nativeBuildInputs = (oldAttrs.nativeBuildInputs or [ ]) ++ [ pkgs.makeWrapper ];
        buildCommand = (oldAttrs.buildCommand or "") + ''
          wrapProgram $out/bin/appimage-run --unset QT_PLUGIN_PATH
        '';
      });
  };  
  
  # Dedicated system user and state directories for otter-greeter
  users.users.otter-greeter = {
    isSystemUser = true;
    group = "otter-greeter";
    home = "/var/lib/otter-greeter";
    createHome = true;
    shell = pkgs.shadow;
  };
  users.groups.otter-greeter = { };

  systemd.tmpfiles.rules = [
    "C+ /var/lib/otter-greeter/bg.png 0644 otter-greeter otter-greeter - ${./assets/limine-wallpaper.png}"
    "C+ /var/lib/otter-greeter/.config/otter-shell/theme.conf 0644 otter-greeter otter-greeter - ${pkgs.writeText "theme.conf" ''
      colors_path = "generated-colors.conf"
      layout_path = "layouts/current.conf"
      spacing_path = "spacing/standard.conf"
      font_family = "Inter"
      font_size = 14
      icon_theme = ""
      bar_islands = false
      opacity = 25
      blur = true
    ''}"    
    "d /var/lib/otter-greeter 0750 otter-greeter otter-greeter -"
    "d /var/lib/otter-greeter/.config 0750 otter-greeter otter-greeter -"
    "C /var/lib/otter-greeter/.config/otter-shell 0750 otter-greeter otter-greeter - ${otterGreeter}/share/otter-greeter/skel/otter-shell"
    "d /var/lib/otter-greeter/sessions 0755 otter-greeter otter-greeter -"
    "C+ /var/lib/otter-greeter/sessions/hyprland.desktop 0644 root root - ${config.programs.hyprland.package}/share/wayland-sessions/hyprland.desktop"
    "C+ /var/lib/otter-greeter/sessions/umbriel.desktop 0644 root root - ${inputs.umbriel.packages.${pkgs.stdenv.hostPlatform.system}.default}/share/wayland-sessions/umbriel.desktop"   
    "C+ /var/lib/otter-greeter/sessions/zoolander.desktop 0644 root root - ${pkgs.writeText "zoolander.desktop" ''
      [Desktop Entry]
      Name=Zoolander
      Comment=Wayland compositor
      Exec=/etc/otter-shell/start-zoolander
      Type=Application
    ''}"
    "d /run/otter-greeter 0755 root root -"
  ];

  # PAM profiles required by otter-greeterd
  security.pam.services = {
    otter-greeter = {
      startSession = true;
      enableGnomeKeyring = true;
    };
    otter-greeter-greeter = {
      allowNullPassword = true;
      startSession = true;
    };
    otter-greeter-autologin = {
      allowNullPassword = true;
      startSession = true;
    };
    otter-greeter-fingerprint = {
      startSession = true;
    };
  };

  # Greeter compositor & daemon configuration
  environment.etc."otter-shell/bg.png".source = ./assets/limine-wallpaper.png;
  environment.etc."xdg/otter-shell/otter-greeter.conf".source = "/etc/otter-shell/otter-greeter.conf";

  environment.etc."otter-shell/otter-greeter-zoolander.lua".text = ''
    zl.output_rule({
        output = "DP-1",
        width = 3840,
        height = 2160,
        refresh = 144,
        x = 0,
        y = 0,
        scale = 1.5,
        hdr = "off",
    })
    zl.set_pointer({ follow_mouse = 0 })
    zl.set_xwayland({ enabled = false })
    zl.set_ssd(false)
    zl.set_window_style({
        border_size = 0,
        gaps_in = 0,
        gaps_out = 0,
        rounding = 0,
        shadow = { enabled = false },
    })
    zl.set_blur({ enabled = false })
    zl.set_animations_enabled(false)

    zl.on("startup", function()
        zl.exec_command("${otterGreeter}/bin/otter-greeter-ui &")
    end)
  '';

  environment.etc."otter-shell/otter-greeter.conf".text = ''
    greeter_user = "otter-greeter"
    vt = 7
    greeter_command = "${zoolanderPkg}/bin/zoolander --config=/etc/otter-shell/otter-greeter-zoolander.lua"
    greeter_pam_service = "otter-greeter-greeter"
    pam_service = "otter-greeter"
    autologin_pam_service = "otter-greeter-autologin"
    wayland_sessions = "/var/lib/otter-greeter/sessions"
    default_session = "umbriel"
    session_shell = "${otterSessionShell}"    
    session_log = ".local/state/otter-greeter/session.log"
    enable_accountsservice = false
    enable_power_controls = true
    background_path = "/var/lib/otter-greeter/bg.png"
    background_blur = false
    autologin_enabled = false
    enable_fingerprint = false
  '';
   
  # Display manager systemd unit
  systemd.services.otter-greeter = {
    description = "Otter Wayland Display Manager";
    after = [ "systemd-logind.service" "systemd-user-sessions.service" "getty@tty7.service" "systemd-udev-settle.service" "nvidia-persistenced.service" ];
    wants = [ "systemd-udev-settle.service" ];
    conflicts = [ "getty@tty7.service" ];
    wantedBy = [ "graphical.target" ];
    aliases = [ "display-manager.service" ];
    path = [ "/run/current-system/sw" pkgs.coreutils pkgs.gnugrep ];
    preStart = ''
      for i in $(seq 1 100); do
        if grep -q "^connected$" /sys/class/drm/card*-*/status 2>/dev/null; then
          sleep 0.2
          break
        fi
        sleep 0.1
      done
    '';
    environment = {
      VK_DRIVER_FILES = "/run/opengl-driver/share/vulkan/icd.d/nvidia_icd.json";
      VK_ICD_FILENAMES = "/run/opengl-driver/share/vulkan/icd.d/nvidia_icd.json";
      XCURSOR_PATH = "/run/current-system/sw/share/icons";
      XCURSOR_THEME = "breeze_cursors";
      XCURSOR_SIZE = "24";
    };
  
    serviceConfig = {
      Type = "simple";
      ExecStart = "${otterGreeter}/bin/otter-greeterd";
      StandardInput = "tty";
      StandardOutput = "journal";
      StandardError = "journal";
      TTYPath = "/dev/tty7";
      TTYReset = true;
      TTYVHangup = true;
      IgnoreSIGPIPE = false;
      SendSIGHUP = true;
      TimeoutStopSec = "30s";
      KeyringMode = "shared";
      Restart = "always";
      RestartSec = 1;
    };
  };
 
  environment.etc."tuigreet-sessions/hyprland.desktop".source =
    "${config.programs.hyprland.package}/share/wayland-sessions/hyprland.desktop";
  environment.etc."tuigreet-sessions/umbriel.desktop".source =
    "${inputs.umbriel.packages.${pkgs.stdenv.hostPlatform.system}.default}/share/wayland-sessions/umbriel.desktop";
  environment.etc."tuigreet-sessions/zoolander.desktop".source =
    "${zoolanderPkg}/share/wayland-sessions/zoolander.desktop";

  environment.etc."otter-shell/start-zoolander" = {
    mode = "0755";
    text = ''
      #!/bin/sh
      unset LD_LIBRARY_PATH GBM_BACKEND GBM_BACKENDS_PATH VK_DRIVER_FILES VK_ICD_FILENAMES
      export PATH="/run/wrappers/bin:/etc/profiles/per-user/$USER/bin:/run/current-system/sw/bin:${zoolanderPkg}/libexec:$PATH"
      ${pkgs.coreutils}/bin/mkdir -p "$HOME/.local/state"
      export XCURSOR_PATH="/run/current-system/sw/share/icons"
      export XCURSOR_THEME="breeze_cursors"
      export XCURSOR_SIZE="24"
      export __EGL_VENDOR_LIBRARY_FILENAMES="/run/opengl-driver/share/glvnd/egl_vendor.d/10_nvidia.json"
      ${pkgs.dbus}/bin/dbus-update-activation-environment --systemd --all 2>/dev/null || true
      exec "${zoolanderPkg}/bin/zoolander" > "$HOME/.local/state/zoolander.log" 2>&1
    '';
  };
            
  services.displayManager.sessionPackages = [
    zoolanderPkg
  ];

  # if otter-greeter fails.. uncommet to '';
  #services.greetd = {
  #  enable = true;
  #  settings = {
  #    default_session = {
  #      command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --sessions /etc/tuigreet-sessions --cmd umbriel";
  #      user = "greeter";
  #     };
  #   };
  # };
  #
  # services.displayManager.sessionPackages = [
  #   (pkgs.callPackage ./pkgs/zoolander.nix {
  #      otr = pkgs.callPackage ./pkgs/otr.nix { };
  #   })
  # ];

  # Replicates your exact TTY workflow automatically after you log in
  #environment.etc."greetd/environments".text = ''
  #  dbus-run-session umbriel
  #  hyprland
  #'';

  # Make sure greetd runs
  # services.greetd.enable = true;

  # Ensure 32-bit graphics support is explicitly active for older Wine/Steam titles
  hardware.graphics.enable32Bit = true;

  # System Components and Shell Environment Assets
  environment.systemPackages = with pkgs; [
    tree
    git
    vim
    nano
    wireplumber
    brightnessctl
    nixd
    nixfmt
    foot
    usbutils
    alsa-utils
    pavucontrol
    ripgrep

    # PRINTER UTILITIES & FIRMWARE LAYERS
    hplipWithPlugin # FIXED: Exposes hp-setup and handles network firmware hooks

    # ADD THE NOCTALIA PACKAGE FROM FLAKE INPUTS NATIVELY HERE
    inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default

    # THEME ENGINES: Restores missing assets for Dolphin dark mode
    kdePackages.breeze-icons # Missing icon assets used by dark modes
    kdePackages.breeze # Core dark rendering assets for Qt6 apps

    # FONTS (FIXED: Safely integrated back inside systemPackages list)
    nerd-fonts.fira-code # High-readability font with clear multi-character spacing
    nerd-fonts.mononoki # Broad visual width font family, fantastic for eyesight strain
  ];

  # Top-level module option (outside environment.systemPackages)
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc
      zlib
      fuse3
      icu
      nss
      openssl
      curl
      expat
      pkgsi686Linux.glibc
    ];
  };


  system.stateVersion = "26.05"; # Did you read the comment?
}
