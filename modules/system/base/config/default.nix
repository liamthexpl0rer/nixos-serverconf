{
  flake.modules.nixos.base = {pkgs, ... }: {
    # Bootloader
    boot.loader.systemd-boot = {
      enable = true;
      consoleMode = "max";
    };
    boot.loader.efi.canTouchEfiVariables = true;

    # Use latest kernel.
    boot.kernelPackages = pkgs.linuxPackages_latest;

    # Automatic rebuild on git changes (every 5min)
    systemd.timers.git-updater = {
      wantedBy = ["timers.target"];
      partOf = [ "git-updater.service" ];
      timerConfig = {
        OnBootSec = "5min";
        OnUnitInactiveSec = 3600;
      };
    };
    systemd.services.git-updater = {
      serviceConfig.Type = "oneshot";
      script = ''
        cd /home/l14m/nixos-serverconf && git pull && nixos-rebuild switch --flake ./ --impure
      '';
    };

    # Automatic garbage collection
    nix.gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
    # Set your time zone.
    time.timeZone = "Europe/Berlin";

    # Select internationalisation properties.
    i18n.defaultLocale = "en_US.UTF-8";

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

    # Configure keymap in X11
    services.xserver.xkb = {
      layout = "de";
      variant = "nodeadkeys";
    };

    # Configure console keymap
    console.keyMap = "de-latin1-nodeadkeys";

    # Enable sound with pipewire.
    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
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

    environment.sessionVariables = {
      TERM = "xterm";
    };

    # Enable Hardware acceleration
    hardware.graphics = {
      enable = true;
      enable32Bit = true;
    };

    # Enable flakes
    nix.settings.experimental-features = [ "nix-command" "flakes" ];
  };
}
