{
  description = "NixOS config of my laptop as well as most of my server infrastructure";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.11";
    lanzaboote.url = "github:nix-community/lanzaboote";
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    nixvim.url = "github:nix-community/nixvim";
    nixvim-stable.url = "github:nix-community/nixvim/nixos-26.11";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager-stable = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs-stable";
    };
    stylix.url = "github:nix-community/stylix/release-26.11";
    nur.url = "github:nix-community/NUR";
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs-stable";
    };
    sops-nix.url = "github:Mic92/sops-nix";
    project-W.url = "github:ssciwr/project-W";
    nix-gaming = {
      url = "github:fufexan/nix-gaming";
      inputs.nixpkgs.follows = "nixpkgs-stable";
    };
    nix-citizen = {
      url = "github:LovingMelody/nix-citizen";
      inputs.nix-gaming.follows = "nix-gaming";
    };
    impermanence.url = "github:nix-community/impermanence";
    foundryvtt.url = "github:reckenrode/nix-foundryvtt";
    pre-commit-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    simple-nixos-mailserver.url = "gitlab:simple-nixos-mailserver/nixos-mailserver/nixos-26.11";
  };

  outputs =
    inputs:
    let
      eachSystem = inputs.nixpkgs.lib.genAttrs inputs.nixpkgs.lib.systems.flakeExposed;
      pkgsFor = eachSystem (
        system:
        import inputs.nixpkgs {
          inherit system;
        }
      );
      mkSystems = import ./generic/utils/mkSystems.nix inputs;
      genSystems =
        systems:
        (builtins.mapAttrs (
          name: value: inputs.self.nixosConfigurations.${name}.config.system.build.images.${value}
        ) systems);
    in
    with inputs;
    {
      /*
        --- documentation mkSystems and genSystems functions ---
        accepts attribute set with name/value pairs where name is hostName and value is another attribute set with the following options:
        - system (string): platform/architecture. Default: "x86_64-linux"
        - stable (bool): whether to use nixpkgs-stable or not (in which case it uses nixpkgs-unstable). Default: true
        - server (bool): whether this is a server and the ./generic/server.nix module should be applied (which then in turn applies the ./generic/common.nix module). Default: false (in which case only the ./generic/common.nix module gets applied. This module is always used)
        - desktop (bool): Whether this is a desktop system that should share all the common desktop setup
        - proxmoxVmID (uint between 2 and 254 or null): If null: this is not a proxmox VM. If not null: ./generic/proxmoxVM.nix is being included and vmID is set to this value (which is mainly used to set the host ID of the local IP-address (/24) of this VM). Default: null
        - nebula (bool): Whether ./generic/nebula.nix should be included. Default: true
        - boot (0,1 or 2): Whether grub (0), systemd-boot (1) or lanzaboote for secureboot (2) should be used. Default: 0
        - hasOwnModule (bool): Whether a module ./<hostName>/configuration.nix exists and should be included. Default: true
        - homeManager (bool): Whether homeManager should be activated (by including ./generic/commonHM.nix). This also includes the HM-module ./genericHM/shell.nix for the root user. Default: true
        - storageOptimised (bool): Whether the system closure should be shrunk for storage constrained hosts (see generic/storageOptimised.nix). Default: false
        - systemModules (list of paths): List of system modules that should be included in addition to what gets included automatically. Default: []
        - homeManagerModules (attribute set of lists of paths): home manager modules that should be included in addition to what gets included automatically. Each list in this attribute set is for one user (where the names/keys are the user names). Default: {}
        - permittedUnfreePackages (list of strings): List of package names of packages with an unfree license that should be allowed on that system. Default: []
        - permittedInsecurePackages (list of strings): List of package names of packages that are marked as insecure (e.g. because they are EOL) that should be allowed on that system. Default: []
        - overlays (list of overlay definitions): List of overlays that should be activated for that system. Default: []
        - args (attribute set of anything): Variables that should be included as specialArgs for both system modules as well as HM-modules in addition to what gets added automatically (i.e. in addition to self, hostName, stable, vmID, inputs/contents of the inputs)
        - (genSystems only) format (string): output format, see nixos-generators github for all options. No default, always needs to be set
      */

      packages.x86_64-linux = genSystems {
        "installISO" = "iso-installer";
      };

      devShells = eachSystem (system: {
        default = import ./shell.nix {
          inherit inputs system;
          pkgs = pkgsFor.${system};
        };
      });

      nixosConfigurations = mkSystems {
        "JuliansFramework" = rec {
          desktop = true;
          stable = true;
          boot = 2;
          systemModules = [
            ./generic/desktop/crazy-bcachefs-hardware-config.nix
            nixos-hardware.nixosModules.framework-12th-gen-intel
            #nixos-hardware.nixosModules.common-gpu-amd
          ];
          permittedUnfreePackages = [
            "steam"
            "steam-unwrapped"
            "corefonts"
            "vista-fonts"
            "xone-dongle-firmware"
            "discord"
            "discord-unwrapped"
            "firefox-esr-140-bin-unwrapped" # needed by zotero
            "spotify"
            "intellij-idea"
            "zoom"
            "slack"
          ];
          permittedInsecurePackages = [
            "electron-39.8.10" # needed by logseq
            "firefox-esr-140-bin-unwrapped-140.17.0esr" # needed by zotero
          ];
          overlays = [
            nur.overlays.default
            (import ./generic/overlays/clevis_with_fido2.nix)
            (import ./generic/overlays/desktop-unstables.nix {
              inherit inputs permittedUnfreePackages permittedInsecurePackages;
            })
            #(import ./generic/overlays/lyx.nix)
          ];
          stateVersion = "24.11";
        };
        "JuliansPC" = rec {
          desktop = true;
          stable = true;
          boot = 2;
          systemModules = [
            ./generic/desktop/crazy-bcachefs-hardware-config.nix
            nixos-hardware.nixosModules.common-gpu-amd
            nixos-hardware.nixosModules.common-cpu-amd
            nix-citizen.nixosModules.default
          ];
          permittedUnfreePackages = [
            "steam"
            "steam-unwrapped"
            "corefonts"
            "vista-fonts"
            "xone-dongle-firmware"
            "discord"
            "discord-unwrapped"
            "firefox-esr-140-bin-unwrapped" # needed by zotero
            "spotify"
            "intellij-idea"
            "rsi-launcher"
            "rsi-installer"
          ];
          permittedInsecurePackages = [
            "electron-39.8.10" # needed by logseq
            "firefox-esr-140-bin-unwrapped-140.17.0esr" # needed by zotero
          ];
          overlays = [
            nur.overlays.default
            (import ./generic/overlays/clevis_with_fido2.nix)
            (import ./generic/overlays/desktop-unstables.nix {
              inherit inputs permittedUnfreePackages permittedInsecurePackages;
            })
            (import ./generic/overlays/gamescope_niceness.nix)
          ];
          stateVersion = "25.05";
        };
        "installISO" = {
          stable = true;
          nebula = false;
          boot = 1;
          systemModules = [
            ./generic/ssh.nix # for nixos-anywhere installations
          ];
          stateVersion = "25.11";
        };
        "mainserver" = {
          server = true;
          boot = 1;
          systemModules = [
            ./generic/ssh-sops-key.nix
            nixos-hardware.nixosModules.common-gpu-amd
          ];
          homeManagerModules.root = [
            ./genericHM/ssh-sops-key.nix
          ];
          overlays = [
            (import ./generic/overlays/stevenblack-unstable.nix { inherit inputs; })
          ];
          stateVersion = "24.11";
        };
        "IonosVPS" = {
          server = true;
          #only 10GB of storage
          storageOptimised = true;
          systemModules = [
            ./generic/ssh-sops-key.nix
            ./generic/wireguard.nix
          ];
          homeManagerModules.root = [
            ./genericHM/ssh-sops-key.nix
          ];
          stateVersion = "23.11";
        };
        "IonosVPS2" = {
          server = true;
          #only 10GB of storage
          storageOptimised = true;
          stateVersion = "25.05";
        };
        "backupServer" = {
          server = true;
          boot = 1;
          stateVersion = "25.05";
        };
        "backupServerOffsite" = {
          server = true;
          stateVersion = "25.05";
        };
      };
    };
}
