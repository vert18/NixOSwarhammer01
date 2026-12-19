{ config, lib, pkgs, pkgs-unstable, inputs, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  nixpkgs.config.allowUnfree = true;

  # Bootloader & Kernel
  boot.kernelPackages = pkgs-unstable.linuxPackages_latest;
  boot.initrd.kernelModules = lib.mkForce [ ];

  boot.loader = {
    efi = {
      canTouchEfiVariables = true;
      efiSysMountPoint = "/boot";
    };
    timeout = 5;

    limine = {
      enable = true;
      maxGenerations = 10;
      style = {
        wallpapers = [ ../../assets/limine-wallpaper.png ];
        wallpaperStyle = "stretched";
        backdrop = "0b0f17";
        interface = {
          resolution = "2560x1600";
          branding = "Framework 16 NixOS";
          brandingColor = "00FFFF";
        };
        graphicalTerminal = {
          margin = 240;
          marginGradient = 0;
          background = "ff000000"; # Fully transparent—removes the dark box
          font.scale = "2x2";
        };
      };
    };
  };


  # Automatic Nix Store Garbage Collection & Deduplication
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  nix.settings.auto-optimise-store = true;

  # Set your time zone.
  time.timeZone = "America/Los_Angeles";

  # XFS Swapfile & 24h Suspend-Then-Hibernate
  swapDevices = [
    { device = "/swapfile"; }
  ];
  boot.resumeDevice = "/dev/disk/by-label/nixos";
  boot.kernelParams = [ "resume_offset=3" "quiet" ];
  boot.consoleLogLevel = 3;

  systemd.sleep.settings.Sleep = {
    HibernateDelaySec = "24h";
  };

  services.logind.settings.Login = {
    HandleLidSwitch = "suspend-then-hibernate";
    HandleLidSwitchExternalPower = "suspend";
    HandlePowerKey = "hibernate";
  };

  # Framework 16 Hybrid Graphics (AMD Radeon 890M + NVIDIA RTX 5070)
  hardware.nvidia.prime = {
    amdgpuBusId = "PCI:194:0:0";
    nvidiaBusId = "PCI:193:0:0";
  };
  hardware.nvidia.powerManagement.enable = true;

  # Networking, SSH & Avahi (.local discovery)
  networking.hostName = "framework16";
  networking.networkmanager.enable = true;

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = true;
      PermitRootLogin = "no";
    };
  };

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
    
  # Firmware updates (BIOS, Fingerprint, Keyboard/Numpad) & Power Profiles
  services.fwupd.enable = true;
  services.power-profiles-daemon.enable = true;
  services.upower.enable = true;

  # Audio (PipeWire) & Portal
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  };

  # Umbriel + Greetd Login Manager
  programs.umbriel.enable = true;

  environment.etc."tuigreet-sessions/umbriel.desktop".source =
    "${inputs.umbriel.packages.${pkgs.stdenv.hostPlatform.system}.default}/share/wayland-sessions/umbriel.desktop";

  services.greetd = {
    enable = true;
    settings = {
      default_session = {
        command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --sessions /etc/tuigreet-sessions --cmd umbriel";
        user = "greeter";
      };
    };
  };

  # Cachix & Flakes
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    trusted-users = [ "root" "fearless" ];
    substituters = [
      "https://umbriel.cachix.org"
      "https://noctalia.cachix.org"
  ];
  trusted-public-keys = [
    "umbriel.cachix.org-1:JfNq/2yg2S6D6z4Z2dVSZrZlDPQTKtexB6GAVLD98nw="
    "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
   ];
 };
    
  # User Account
  users.users.fearless = {
    isNormalUser = true;
    extraGroups = [ "wheel" "networkmanager" "video" "input" ];
  };

  # System-level Steam module (sets up 32-bit drivers, udev rules, gamescope)
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    gamescopeSession.enable = true;
  };

  # Core Packages (Umbriel, Noctalia, Luciole, Kitty, CLI tools)
  environment.systemPackages = with pkgs; [
    inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default
    inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default
    kitty
    kitty.terminfo
    git
    vim
    eza
    pciutils
    usbutils
    curl
    wl-clipboard
    brightnessctl
    playerctl
    pavucontrol
    wlr-randr
    fastfetch
    upower
 
    # gaming stuff
     heroic
     winetricks
     protonup-qt
     protontricks
     mangohud
     steam-run
  ];

  system.stateVersion = "26.11";
}

