{
  config,
  lib,
  inputs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix # Include the results of the hardware scan.
    ../generic/ssh.nix
    ./steamos.nix
  ];

  # -- Networking --
  #direct p2p ethernet link to backupServerOffsite. Only used to reach each other, so no gateway (no internet access through it).
  #It is needed so that backupServerOffsite can send WOL packets to JuliansPC and so that JuliansPC can reach backupServerOffsites tang server (for ssd decryption) and ssh into it, even if backupServerOffsite has no wifi connection yet
  networking = {
    useDHCP = false; # overwrite default. See networkd config below
    interfaces."enp14s0".wakeOnLan.enable = true; # enable wake-on-lan

    #manage the p2p interface through systemd-networkd instead of networkmanager so that it is declarative and also available in initrd
    networkmanager.unmanaged = [ "enp14s0" ];
  };

  systemd.network = {
    enable = true;
    networks."10-enp" = {
      name = "enp14s0";
      DHCP = "no";
      address = [
        "10.100.0.0/31"
      ];
      #deliberately no gateway and no dns, see comment above
    };
  };

  #add networking to initrd so that clevis can reach the tang server on backupServerOffsite during boot
  boot.initrd = {
    availableKernelModules = [ "r8169" ];
    systemd.network = {
      enable = true;
      networks = config.systemd.network.networks;
    };
  };

  # Star Citizen stuff
  /*
    I also needed to add pl_pit.forceSoftwareCursor = 1 to the user.cfg file of the star citizen installation.
    This needs to be done manually and is not handled by this nix derivation.
    See https://wiki.starcitizen-lug.org/Troubleshooting/unexpected-behavior#mousecursor-warp-issues-and-view-snapping-in-interaction-mode for more info
  */
  nix.settings = {
    substituters = [ "https://nix-citizen.cachix.org" ];
    trusted-public-keys = [ "nix-citizen.cachix.org-1:lPMkWc2X8XD4/7YPEEwXKKBg+SVbYTVrAaLA2wQTKCo=" ];
  };
  programs.rsi-launcher = {
    enable = true;
    wine = inputs.nix-citizen.packages."x86_64-linux".wine-astral;
    umu.enable = true; # to make EAC work
    enforceWaylandDrv = true;
    preCommands = ''
      #to fix keyboard layout issues with wine wayland (https://bugs.winehq.org/show_bug.cgi?id=57097):
      export LC_ALL=de
    '';

    #if umu is enabled, we don't need wine-astral
    includeOverlay = !config.programs.rsi-launcher.umu.enable;
    package =
      lib.mkIf config.programs.rsi-launcher.umu.enable
        inputs.nix-citizen.packages."x86_64-linux".rsi-launcher;
  };
  services.udev.extraRules = ''
    KERNEL=="hidraw*", ATTRS{idVendor}=="044f", ATTRS{idProduct}=="b10a", MODE="0666", TAG+="uaccess"
  '';

  #for running jobs remotely
  programs.tmux = {
    enable = true;
    clock24 = true;
  };
}
