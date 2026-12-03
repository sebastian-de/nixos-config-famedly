# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{
  pkgs,
  flake-inputs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    flake-inputs.famedly-nixos.nixosModules.default
  ];

  # Enable flakes
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # Point CLI nixpkgs lookups (nix run nixpkgs#…, nix-shell '<nixpkgs>')
  # at the flake's nixpkgs instead of downloading a separate copy.
  nix.registry.nixpkgs.flake = flake-inputs.nixpkgs;
  nix.nixPath = [ "nixpkgs=${flake-inputs.nixpkgs}" ];
  nix.channel.enable = false;

  # https://github.com/linyinfeng/angrr
  # Runs before nix-gc.service via enableNixGcIntegration (default with nix.gc.automatic)
  services.angrr = {
    enable = true;
    settings = {
      temporary-root-policies = {
        direnv = {
          path-regex = "/\\.direnv/";
          period = "7d";
        };
        result = {
          path-regex = "/result[^/]*$";
          period = "3d";
        };
      };
      profile-policies = {
        system = {
          profile-paths = [ "/nix/var/nix/profiles/system" ];
          keep-since = "7d";
          keep-latest-n = 5;
          keep-booted-system = true;
          keep-current-system = true;
        };
        user = {
          profile-paths = [
            "~/.local/state/nix/profiles/profile"
            "~/.local/state/nix/profiles/home-manager"
            "/nix/var/nix/profiles/per-user/root/profile"
          ];
          keep-since = "7d";
          keep-latest-n = 5;
        };
      };
    };
  };
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };
  nix.settings.auto-optimise-store = true;
  # Run builds at idle CPU/IO priority so they don't starve interactive apps (e.g. call audio)
  nix.daemonCPUSchedPolicy = "idle";
  nix.daemonIOSchedClass = "idle";

  # Enable nix-ld: https://wiki.nixos.org/wiki/Nix-ld
  programs.nix-ld.enable = true;

  # Skip rebuilding the NixOS manual on every config change
  documentation.nixos.enable = false;

  # see https://github.com/famedly/famedly-nixos#cachix
  famedly-cachix.enable = true;
  nix.extraOptions = ''
    netrc-file = /etc/nix/netrc
  '';

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;

  # Use latest kernel.
  boot.kernelPackages = pkgs.linuxPackages_latest;
  # https://github.com/NixOS/nixpkgs/issues/576607
  boot.initrd.kernelModules = [ "aesni_intel" ];

  networking.hostName = "burrito"; # Define your hostname.

  # Enable NetWorkManager
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "Europe/Berlin";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocales = [ "de_DE.UTF-8/UTF-8" ];

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "de_DE.UTF-8";
    LC_IDENTIFICATION = "de_DE.UTF-8";
    LC_MEASUREMENT = "de_DE.UTF-8";
    LC_MONETARY = "de_DE.UTF-8";
    LC_NAME = "de_DE.UTF-8";
    LC_NUMERIC = "de_DE.UTF-8";
    LC_PAPER = "de_DE.UTF-8";
    LC_TELEPHONE = "de_DE.UTF-8";
    LC_TIME = "de_DE.UTF-8";
  };

  # Enable the KDE Plasma Desktop Environment.
  services.greetd = {
    enable = true;
    settings = {
      initial_session = {
        command = "startplasma-wayland";
        user = "sepp";
      };
      default_session = {
        command = "${pkgs.greetd}/bin/agreety --cmd startplasma-wayland";
      };
    };
  };
  services.desktopManager.plasma6.enable = true;
  environment.plasma6.excludePackages = with pkgs.kdePackages; [
    discover
    elisa
    krdp
    oxygen
    plasma-workspace-wallpapers
  ];
  # Disable KDE PIM suite
  programs.kde-pim.enable = false;
  # KDE Partition Manager (registers the kpmcore polkit/D-Bus helper system-wide)
  programs.partition-manager.enable = true;

  # Configure console keymap
  console.keyMap = "de-latin1-nodeadkeys";

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = false;
  };

  # https://nixos.wiki/wiki/Accelerated_Video_Playback
  nixpkgs.config.packageOverrides = pkgs: {
    intel-vaapi-driver = pkgs.intel-vaapi-driver.override { enableHybridCodec = true; };
  };
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver # LIBVA_DRIVER_NAME=iHD (for HD Graphics starting Broadwell (2014) and newer)
      intel-vaapi-driver # LIBVA_DRIVER_NAME=i965 (older but works better for Firefox/Chromium)
      libvdpau-va-gl
    ];
  };
  environment.sessionVariables = {
    LIBVA_DRIVER_NAME = "iHD";
  }; # Force intel-media-driver

  # Enable fingerprint scanner
  services.fprintd.enable = true;

  # Misc system services
  services.kmscon = {
    enable = true;
    config = {
      hwaccel = true;
      font-engine = "pango";
      font-name = "FiraCode Nerd Font";
      xkb-layout = "de";
      xkb-variant = "nodeadkeys";
    };
  };
  services.pcscd.enable = true;
  services.resolved = {
    enable = true;
    settings.Resolve.DNSSEC = "true";
    settings.Resolve.FallbackDNS = [
      # Quad9
      "9.9.9.9"
      "149.112.112.112"
      "2620:fe::fe"
      "2620:fe::9"
    ];
  };
  services.udev.packages = [ pkgs.yubikey-personalization ];

  # BTRFS snapshots of /home via snapper.
  # One-time prerequisite: btrfs subvolume create /home/.snapshots
  services.snapper = {
    persistentTimer = true;
    configs.home = {
      SUBVOLUME = "/home";
      ALLOW_USERS = [ "sepp" ];
      TIMELINE_CREATE = true;
      TIMELINE_CLEANUP = true;
      TIMELINE_LIMIT_HOURLY = 5;
      TIMELINE_LIMIT_DAILY = 7;
      TIMELINE_LIMIT_WEEKLY = 0;
      TIMELINE_LIMIT_MONTHLY = 1;
      TIMELINE_LIMIT_YEARLY = 0;
    };
  };
  # Add persistent calendar trigger to the cleanup timer to ensure it runs
  # at least daily (persistentTimer only applies to the snapshot timer).
  systemd.timers.snapper-cleanup.timerConfig = {
    OnCalendar = "daily";
    Persistent = true;
  };

  # Enable libvirt daemon
  virtualisation.libvirtd = {
    enable = true;
    qemu = {
      vhostUserPackages = with pkgs; [ virtiofsd ];
      swtpm.enable = true; # Enable TPM emulation
    };
  };
  # Enable USB redirection
  virtualisation.spiceUSBRedirection.enable = true;
  # Allowlist default libvirt interface
  networking.firewall.trustedInterfaces = [ "virbr0" ];
  # Enable nested virtualization
  boot.extraModprobeConfig = ''
    options kvm_amd nested=1
    options kvm_intel nested=1
  '';
  programs.virt-manager.enable = true;

  # Needed for terraform-provider-talos acceptance tests
  systemd.tmpfiles.rules = [
    "L+ /usr/share/OVMF/OVMF_CODE_4M.fd - - - - ${pkgs.OVMF.firmware}"
    "L+ /usr/share/OVMF/OVMF_VARS_4M.fd - - - - ${pkgs.OVMF.variables}"
    "L+ /usr/share/OVMF/OVMF_CODE.fd - - - - ${pkgs.OVMF.firmware}"
    "L+ /usr/share/OVMF/OVMF_VARS.fd - - - - ${pkgs.OVMF.variables}"
  ];

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.sepp = {
    isNormalUser = true;
    description = "Sebastian Fleer";
    shell = pkgs.fish;
    extraGroups = [
      "libvirtd"
      "networkmanager"
      # rtprio/nice/memlock limits from the PipeWire module, so PipeWire gets
      # realtime priority without depending on rtkit/polkit session state
      "pipewire"
      "wheel"
    ];
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = with pkgs; [
    git
    hunspell
    hunspellDicts.de_DE
    hunspellDicts.en_US-large
    kdePackages.kio-snapshot
    nano
  ];

  fonts.packages = with pkgs; [
    noto-fonts
    liberation_ttf
    nerd-fonts.fira-code
  ];

  programs.fish.enable = true;

  programs.neovim = {
    enable = true;
    vimAlias = true;
    viAlias = true;
    defaultEditor = true;
  };

  programs.ssh.startAgent = false;

  # Dedicated Chrome instance to log into captive portals without messing with DNS settings
  programs.captive-browser = {
    enable = true;
    interface = "wlp0s20f3";
  };

  # see https://wiki.nixos.org/wiki/Appimage
  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  # see https://github.com/nix-community/nix-index
  programs.nix-index.enable = true;
  # nix-index replaces command-not-found; the two are mutually exclusive
  programs.command-not-found.enable = false;

  # https://wiki.nixos.org/wiki/OBS_Studio
  programs.obs-studio = {
    enable = true;
    enableVirtualCamera = true;
    plugins = with pkgs.obs-studio-plugins; [
      obs-backgroundremoval
      obs-pipewire-audio-capture
      obs-vaapi # optional AMD hardware acceleration
      obs-gstreamer
    ];
  };

  # only used for build-vm
  virtualisation.vmVariant = {
    virtualisation = {
      memorySize = 8192;
      cores = 8;
      qemu.options = [
        "-vga none"
        "-device virtio-gpu"
        "-usbdevice tablet"
      ];
    };
  };

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "26.05"; # Did you read the comment?
}
