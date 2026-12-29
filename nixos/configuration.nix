# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:

{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
  ];

  # Bootloader.
  boot.kernelPackages = pkgs.linuxPackages_latest;
  # boot.kernelPackages = pkgs.linuxKernel.packages.linux_6_11; # Nvidia driver broken on 6.12, sticking to this for a while
  # Nvidia-related setting. Disabling iGPU because system won't boot and this might be the issue
  # boot.kernelParams = [ "module_blacklist=i915" ];
  # boot.kernelPackages = pkgs.linuxKernel.packages.linux_6_17; # Nvidia driver broken on 6.18, sticking to this for a while
  # boot.kernelPackages = pkgs.linuxKernel.packages.linux_6_18; # Hello past me. Now 6.19 isn't building, so we go back to 6.18

  # Another day, another problem: Nvidia driver not recognised. Run lshw and lo and behold,
  # "NoveCore" is listed as GPU driver. Seems to be Nvidia's open source driver, but not working. Blacklisting it for now.
  boot.blacklistedKernelModules = [ "nova_core" ];
  boot.loader = {
    efi = {
      canTouchEfiVariables = true;
      efiSysMountPoint = "/boot/efi";
    };
    grub = {
      efiSupport = true;
      device = "nodev";
      useOSProber = true;
      configurationLimit = 50;
    };
    timeout = 5;
  };

  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "Europe/Rome";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_GB.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "it_IT.UTF-8";
    LC_IDENTIFICATION = "it_IT.UTF-8";
    LC_MEASUREMENT = "it_IT.UTF-8";
    LC_MONETARY = "it_IT.UTF-8";
    LC_NAME = "it_IT.UTF-8";
    LC_NUMERIC = "it_IT.UTF-8";
    LC_PAPER = "it_IT.UTF-8";
    LC_TELEPHONE = "it_IT.UTF-8";
    LC_TIME = "it_IT.UTF-8";
  };
  # Add more input methods (i.e. Japanese)
  i18n.inputMethod = {
    type = "fcitx5";
    enable = true;
    fcitx5 = {
      waylandFrontend = true;
      addons = with pkgs; [
        fcitx5-mozc
        # fcitx5-gtk
      ];
    };
  };

  # Enable X11 windowing system
  services = {
    # Use GNOME
    displayManager.gdm.enable = true;
    desktopManager.gnome.enable = true;

    xserver = {
      enable = true;

      # Configure keyboard
      xkb = {
        layout = "it";
        variant = "";
      };

      # Enable Nvidia drivers
      videoDrivers = [ "nvidia" ];
      # Let's disable it to see if we get the opensource Nouveau drivers instead
      #
    };
  };

  services.power-profiles-daemon.enable = false;
  services.thermald.enable = true; # Prevents Intel CPU overheating
  services.tlp = {
    enable = true;
    settings = {
      CPU_SCALING_GOVERNOR_ON_AC = "performance";
      CPU_SCALING_GOVERNOR_ON_BAT = "powersave";

      CPU_ENERGY_PERF_POLICY_ON_BAT = "power";
      CPU_ENERGY_PERF_POLICY_ON_AC = "performance";

      CPU_MIN_PERF_ON_AC = 0;
      CPU_MAX_PERF_ON_AC = 100;
      CPU_MIN_PERF_ON_BAT = 0;
      CPU_MAX_PERF_ON_BAT = 20;

      # Optional helps save long term battery health
      START_CHARGE_THRESH_BAT1 = 40; # 40 and below it starts to charge
      STOP_CHARGE_THRESH_BAT1 = 60; # 80 and above it stops charging
    };
  };
  # Since the above stopped working after uninstalling Windows, let's try this instead:
  #-----------------
  systemd.services.battery-charge-threshold = {
    description = "Set battery charge threshold to 60%";

    # These targets ensure the service runs on boot and after waking from sleep
    wantedBy = [
      "multi-user.target"
      "suspend.target"
      "hibernate.target"
      "hybrid-sleep.target"
      "suspend-then-hibernate.target"
    ];
    after = [
      "multi-user.target"
      "suspend.target"
      "hibernate.target"
      "hybrid-sleep.target"
      "suspend-then-hibernate.target"
    ];

    serviceConfig = {
      Type = "oneshot";
      # ExecStart = "/bin/sh -c 'echo 60 > /sys/class/power_supply/BAT1/charge_control_end_threshold'";
    };

    script = ''
      echo 60 > "/sys/class/power_supply/BAT1/charge_control_end_threshold"
    '';
  };
  #-----------------

  # Use Flatpak to install Vivaldi
  services.flatpak.enable = false;
  # systemd.services.flatpak-repo = {
  #   wantedBy = [ "multi-user.target" ];
  #   path = [ pkgs.flatpak ];
  #   script = ''
  #     flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
  #   '';
  # };

  # services.davfs2.enable = true;

  # GPU pkgs version is > 560 so we need
  hardware = {

    graphics = {
      enable = true;
      # extraPackages = with pkgs; [
      #   vpl-gpu-rt
      # ];
    };
    # graphics.enable32Bit = true;

    nvidia = {
      modesetting.enable = true;

      # Nvidia power management. Experimental, and can cause sleep/suspend to fail.
      # Enable this if you have graphical corruption issues or application crashes after waking
      # up from sleep. This fixes it by saving the entire VRAM memory to /tmp/ instead
      # of just the bare essentials.
      powerManagement.enable = false;

      powerManagement.finegrained = false;

      open = true;
      nvidiaSettings = true;

      # Using Nvidia PRIME; alternatively, can offload by disabling sync and
      # removing "modesetting" from videoDrivers, up above.
      prime = {
        sync.enable = true;

        # offload = {
        #   enable = true;
        #   enableOffloadCmd = true;
        # };

        intelBusId = "PCI:0:2:0";
        nvidiaBusId = "PCI:1:0:0";
      };

      # API change led to current version (kernel 6.18) failing to build.
      # Using the beta drivers to get fix early
      # package = config.boot.kernelPackages.nvidiaPackages.beta;
    };
  };

  # Add specialisation: create a generation that offloads from Nvidia GPU to iGPU
  # This essentially disables the dGPU and could lead to longer battery life
  specialisation = {
    on-the-go.configuration = {
      system.nixos.tags = [ "on-the-go" ];
      hardware.nvidia = {
        prime = {
          offload.enable = lib.mkForce true;
          offload.enableOffloadCmd = lib.mkForce true;
          sync.enable = lib.mkForce false;
        };
      };
    };
  };

  # Configure console keymap
  console = {
    keyMap = "it2";
  };

  security.rtkit.enable = true;

  services = {
    # Enable CUPS to print documents.
    printing.enable = false;

    # Enable sound with pipewire.
    pulseaudio.enable = false;

    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      # If you want to use JACK applications, uncomment this
      #jack.enable = true;

      # use the example session manager (no others are packaged yet so this is enabled by default,
      # no need to redefine it in your config for now)
      #media-session.enable = true;
    };

    # Self-hosted music streaming service
    navidrome = {
      enable = true;
      # user = "charm";
      # group = "users";

      # Full options at https://www.navidrome.org/docs/usage/configuration/options/#available-options
      settings = {
        MusicFolder = "/home/charm/Music/";
        EnableSharing = true;
        Address = "0.0.0.0";
        Port = 4533;
        Plugins.Enabled = false; # Build fails without this, somewhen in 26.11
      };
    };
  };
  # Allow navidrome to read home directory
  systemd.services.navidrome.serviceConfig.ProtectHome = lib.mkForce false;

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  programs = {
    # Install firefox.
    firefox.enable = true;

    zsh = {
      enable = true;
      enableCompletion = true;
      autosuggestions.enable = true;
      syntaxHighlighting.enable = true;

      shellAliases = {
        ll = "ls -l";
        edit = "~/.dotfiles/ && nvim";
        update = "sudo nixos-rebuild switch";
        sysupdate = "~/.dotfiles/ && sudo nix flake update && sudo nixos-rebuild switch";
        sysclean = "nix-collect-garbage --delete-older-than 7d && sudo nix-collect-garbage --delete-older-than 7d";
        getHotspot = "nmcli device wifi list && nmcli device wifi connect \"Nightingale I\"";
        snowfall = "~ && systemd-inhibit --what=idle ./snow.sh";
        starsky = "~ && systemd-inhibit --what=idle astroterm -mcCu --fps 64 --city Amsterdam";
        symonitor = "~ && systemd-inhibit --what=idle btop";
      };

      # I'm also making use of Powerlevel10k
      # But it doesn't have a dedicated package
      # So I went with manual installation as on its Github repits Github repo

      # history.size = 10000;
      # history.ignoreAllDups = true;
      # history.path = "$HOME/.zsh_history";
      # history.ignorePatterns = ["rm *" "pkill *" "cp *"];
    };

    hyprland = {
      enable = true;
      package = inputs.hyprland.packages."${pkgs.stdenv.hostPlatform.system}".hyprland;
      portalPackage =
        inputs.hyprland.packages."${pkgs.stdenv.hostPlatform.system}".xdg-desktop-portal-hyprland;
    };

    steam = {
      enable = true;
      remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
      dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
      localNetworkGameTransfers.openFirewall = true; # Open ports in the firewall for Steam Local Network Game Transfers
      gamescopeSession.enable = true;
    };

    # Non-FHS compliance is getting frustrating, can't run some executables
    # So enable this
    nix-ld.enable = true;

    # neovim.enable = true;
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.charm = {
    isNormalUser = true;
    description = "Charm";
    extraGroups = [
      "networkmanager"
      "wheel"
      "docker"
    ];
    packages = with pkgs; [
      #  thunderbird
      # zshell
      zsh
      zsh-fast-syntax-highlighting
    ];
    shell = pkgs.zsh;
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages =
    with pkgs;
    let
      # custom-RStudio = rstudioWrapper.override {
      #   packages = with rPackages; [
      #     ggplot2
      #     hashmapR
      #     igraph
      #     data_table
      #     sna
      #     statnet
      #     rmarkdown
      #     readmoRe
      #   ];
      # };
    in
    [
      # Miscellaneous tools
      git
      # htop
      wget
      # neovim
      ripgrep
      fd
      # Allow copy/paste from/to Neovim
      # xclip
      fzf
      # fzf-zsh
      # mkcert
      nixos-firewall-tool # Allow temporarily changing firewall rules
      blueman

      # Kanata for keyboard control
      kanata
      # tmux
      # cbonsai because yes
      # cbonsai
      peaclock
      zip
      unzip
      astroterm # Cool thing
      ddgr # DuckDuckGo from terminal??

      # Alacritty
      # alacritty
      # alacritty-theme

      # Gnome things
      # gnome.gnome-tweaks
      # gnome-extension-manager
      # gnomeExtensions.toggle-alacritty

      # Other software
      focuswriter
      discord
      # thunderbird
      # libreoffice
      obsidian
      # anki
      # osu-lazer
      # docker
      # docker-compose
      # ltris # Tetris
      # unityhub
      # aseprite
      # godot
      vivaldi
      # Instal yt-dlp, a feature-rich YT video downloader
      python313Packages.yt-dlp
      # Needed to extract audio only from yt-dlp
      ffmpeg
      # cmus
      mpv # General purpose media player, needed for feishin
      feishin
      foliate # To read books
      atac # For API dev, like Postman but FOSS
      postman # FOSS or not is irrelevant. I'll use all I need to get what I want.

      # English word list
      # hunspell
      hunspellDicts.en_GB-large

      # Programming-related
      gcc
      python3
      go
      gnumake
      binutils
      zulu25 # Open-source JDK
      # rars # RISC V Assembler and Runtime Simulator
      # localtunnel
      # spring-boot-cli
      maven_4
      # jetbrains.idea
      # mpich
      # h2
      cmake
      # bear
      # custom-RStudio
      zerotierone # Allow virtual LAN
      devenv # Develop in custom envs more easily than with (flakes +) nix-shell
      # eas-cli from nixpkgs is outdated, so installing it through npm
      # eas-cli # For building native mobile apps in Expo Cloud, getting prod-like dev experience

      # positron-bin # Alternative to rStudio which fails to build every other Thursday
      # R

      # All needed for tree-sitter-cli, so hopefully Neovim works fine
      cargo
      clang-tools # For C++ to work
      clang
      # glibc
      # libgcc
      # gdb
      # Guess I'll need these too, for JSON
      # nodejs_25
      # TexLive stuff
      texliveFull
      zathura

      hyprland
      # Hyprland dependencies
      waybar
      cava
    ] # And non-pkgs stuff
    ++ [
      inputs.awww.packages.${pkgs.stdenv.hostPlatform.system}.awww
      # inputs.kopuz.packages.${pkgs.stdenv.hostPlatform.system}.default
      # inputs.psysonic.packages.${pkgs.stdenv.hostPlatform.system}.psysonic
    ];

  # For some reason since 25.11 orca installed itself and cannot be disabled
  # So let's try this
  services.orca.enable = false;

  services.zerotierone = {
    enable = false;
    joinNetworks = [ "a581878f7d6011fc" ];
  };

  virtualisation.docker = {
    enable = true;
    daemon.settings = {
      data-root = "/home/charm/Programming/Docker";
    };
    # being in the docker user group is like being root, hence
    # the use of rootless. However, I run into permission issues
    rootless = {
      enable = true;
      setSocketVariable = true;
    };
  };

  fonts.packages = with pkgs; [
    # Nerd fonts now need to be installed one by one
    nerd-fonts.hack
    nerd-fonts.ubuntu
    nerd-fonts.hurmit
    nerd-fonts.monofur
    nerd-fonts.space-mono
    nerd-fonts.ubuntu-mono
    nerd-fonts.symbols-only
    nerd-fonts.comic-shanns-mono
    nerd-fonts.anonymice
    nerd-fonts.caskaydia-mono
    nerd-fonts.fantasque-sans-mono
    nerd-fonts.recursive-mono
    noto-fonts
    noto-fonts-cjk-sans
  ];

  # Amane Kanata!
  # Kanataso... See you
  services.kanata = {
    enable = true;
    # Map caps to esc/lsft
    # Hold tab to make it into a lctrl (more convenient in some cases)
    # Hold alt to temporarily switch back to normal kbd layout
    # Hold menu for 300ms+ to switch into writer mode: keys "è + ù à" respectively are transformed into ctrl-arrow combo
    keyboards = {
      "logi".config = ''
        (defsrc
          caps tab h j k l menu BracketLeft BracketRight Backslash Quote
        )

        (defalias
          cec (tap-hold 300 300 esc (layer-switch normal))
          ncec (tap-hold 300 300 esc (layer-switch default))
          stab (tap-hold 200 200 tab lctl)
          wing (tap-hold 300 300 (layer-switch writer) (layer-switch normal))
          nwing (layer-switch default)
        )

        (deflayer default
          @cec @stab h j k l @wing BracketLeft BracketRight Backslash Quote
        )

        (deflayer normal ;; toggles VIM-like normal mode
          @ncec @stab ArrowLeft ArrowDown ArrowUp ArrowRight @nwing BracketLeft BracketRight Backslash Quote

        )

        (deflayer writer
          @ncec @stab h j k l @nwing ArrowLeft ArrowUp ArrowRight ArrowDown
        )
      '';
    };
  };

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  networking.firewall = {
    enable = true;

    logRefusedConnections = true;
    logRefusedPackets = true;
    # Can be read through dmesg or journalctl -k
  };
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "24.05"; # Did you read the comment?

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      auto-optimise-store = true;

      # Enable Cachix for Hyprland and Kopuz cache
      substituters = [
        "https://hyprland.cachix.org"
        "https://cache.nixos.org"
      ]; # "https://psysonic.cachix.org"]; # "https://kopuz.cachix.org"];
      trusted-substituters = [ "https://hyprland.cachix.org" ];
      trusted-public-keys = [
        "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
        # Kopuz music player
        # "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        # "kopuz.cachix.org-1:J2X3AnAYhKTJW5S3aCLoA1ckonQXVNZMQvhZA0YAufw="
        # Psysonic music player
        # "psysonic.cachix.org-1:M9cQyQ7tgvUWOQ5Pyt8ozlMoPLtOZir6MfRuTH9/VYA="
        # "cache.nixos.org-1:6NCHdSuAYQQOxGEKTGXLN9WWRXoSBT8GRiSnR6IdfGW="
      ];

    };
    # garbage collector
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
    };
    optimise.automatic = true;
  };

  # ### Hyprland stuff ###
  # Enable polkit for Hyprland
  security.polkit.enable = true; # Omarun!

  environment.variables = rec {
    EDITOR = "nvim";
  };
}
