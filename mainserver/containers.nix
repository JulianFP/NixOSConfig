{
  config,
  lib,
  hostName,
  ...
}:

{
  imports = [
    ../generic/containerModule.nix
  ];

  sops.secrets."mullvad/privatekey" = {
    mode = "640";
    owner = "systemd-network";
    group = "systemd-network";
    sopsFile = ../secrets/${hostName}/mullvad.yaml;
  };

  myModules.container = {
    externalNetworkInterface = "enp0s25";
    mullvadPrivateKeyFile = config.sops.secrets."mullvad/privatekey".path;
    associatedHostDomains = builtins.concatLists (
      lib.mapAttrsToList (n: _: [
        n
        "www.${n}"
      ]) (lib.filterAttrs (_: v: !v.destIsHttps) config.myModules.proxy.proxies)
    );
    containers = {
      "Nextcloud" = {
        hostID = 131;
        after = [
          "Kanidm"
          "Email"
        ];
        openTCPPorts = [ 80 ];
        enableSops = true;
        additionalBindMounts = {
          "/persist/backMeUp" = {
            hostPath = "/persist/backMeUp/Nextcloud";
            isReadOnly = false;
          };
          "/var/lib/mysql" = {
            hostPath = "/persist/Nextcloud/mysql";
            isReadOnly = false;
          };
          "/mnt/cloudData/nextcloud" = {
            hostPath = "/newData/backMeUp/Nextcloud";
            isReadOnly = false;
          };
        };
        additionalSpecialArgs.trustedProxyIP = config.myModules.nebula."serverNetwork".ipMap.IonosVPS;
        config = ./nextcloud/configuration.nix;
      };
      "Nextcloud-Testing" = {
        hostID = 150;
        after = [
          "Kanidm"
          "Email"
        ];
        openTCPPorts = [ 80 ];
        enableSops = true;
        additionalBindMounts = {
          "/persist/backMeUp" = {
            hostPath = "/persist/Nextcloud-Testing/backMeUpData";
            isReadOnly = false;
          };
          "/var/lib/mysql" = {
            hostPath = "/persist/Nextcloud-Testing/mysql";
            isReadOnly = false;
          };
          "/mnt/cloudData/nextcloud" = {
            hostPath = "/persist/Nextcloud-Testing/cloudData";
            isReadOnly = false;
          };
        };
        additionalSpecialArgs.trustedProxyIP = config.myModules.nebula."serverNetwork".ipMap.IonosVPS;
        config = ./nextcloud/configuration.nix;
      };
      "Jellyfin" = {
        hostID = 132;
        after = [ "Kanidm" ];
        openTCPPorts = [
          8096 # jellyfin
          5055 # jellyserr
          7878 # radarr
          8989 # sonarr
          9117 # jackett
          9091 # transmission
        ];
        mullvadRouting = true;
        additionalContainerConfig.allowedDevices = [
          {
            modifier = "rw";
            node = "/dev/dri/renderD128";
          }
        ];
        additionalBindMounts = {
          "/dev/dri" = {
            hostPath = "/dev/dri";
            isReadOnly = false;
          };
          "/mnt/mediadata" = {
            hostPath = "/newData/Jellyfin";
            isReadOnly = false;
          };
          "/persist/jellyfin" = {
            hostPath = "/persist/Jellyfin/Jellyfin";
            isReadOnly = false;
          };
          "/var/lib/jellyfin" = {
            hostPath = "/persist/backMeUp/Jellyfin/var/lib/jellyfin";
            isReadOnly = false;
          };
          "/var/lib/private/jellyseerr" = {
            hostPath = "/persist/backMeUp/Jellyfin/var/lib/private/jellyseerr";
            isReadOnly = false;
          };
          "/persist/backMeUp" = {
            hostPath = "/persist/backMeUp/Jellyfin/Servarr";
            isReadOnly = false;
          };
          "/var/lib/transmission" = {
            hostPath = "/newData/Transmission";
            isReadOnly = false;
          };
        };
        config = ./jellyfin/configuration.nix;
      };
      "FoundryVTT" = {
        hostID = 133;
        openTCPPorts = [ 30000 ];
        additionalBindMounts = {
          "/persist/backMeUp" = {
            hostPath = "/persist/backMeUp/FoundryVTT";
            isReadOnly = false;
          };
        };
        config = ./foundryvtt/configuration.nix;
      };
      "HomeAssistant" = {
        hostID = 134;
        openTCPPorts = [ 8123 ];
        after = [ "Kanidm" ];
        enableSops = true;
        additionalContainerConfig.allowedDevices = [
          {
            modifier = "rw";
            node = "/dev/ttyUSB0";
          }
        ];
        additionalBindMounts = {
          "/dev_host" = {
            hostPath = "/dev";
            isReadOnly = false;
          };
          "/var/lib/postgresql" = {
            hostPath = "/persist/HomeAssistant/postgresql";
            isReadOnly = false;
          };
          "/persist/backMeUp" = {
            hostPath = "/persist/backMeUp/HomeAssistant";
            isReadOnly = false;
          };
        };
        additionalSpecialArgs.trustedProxyIP = config.myModules.nebula."serverNetwork".ipMap.IonosVPS;
        config = ./home-assistant/configuration.nix;
      };
      "ValheimMarvin" = {
        hostID = 135;
        openUDPPorts = [
          2456
          2457
        ];
        nebulaGateway = config.myModules.nebula."serverNetwork".ipMap.IonosVPS;
        enableSops = true;
        permittedUnfreePackages = [
          "steamcmd"
          "steam-unwrapped"
        ];
        additionalBindMounts = {
          "/var/lib/steam" = {
            hostPath = "/persist/ValheimMarvin";
            isReadOnly = false;
          };
          "/persist/backMeUp" = {
            hostPath = "/persist/backMeUp/ValheimMarvin";
            isReadOnly = false;
          };
        };
        config = ./valheim-marvin/configuration.nix;
      };
      "ValheimBrueder" = {
        hostID = 136;
        openUDPPorts = [
          2458
          2459
        ];
        nebulaGateway = config.myModules.nebula."serverNetwork".ipMap.IonosVPS;
        enableSops = true;
        permittedUnfreePackages = [
          "steamcmd"
          "steam-unwrapped"
        ];
        additionalBindMounts = {
          "/var/lib/steam" = {
            hostPath = "/persist/ValheimBrueder";
            isReadOnly = false;
          };
          "/persist/backMeUp" = {
            hostPath = "/persist/backMeUp/ValheimBrueder";
            isReadOnly = false;
          };
        };
        config = ./valheim-brueder/configuration.nix;
      };
      "Kanidm" = {
        hostID = 137;
        openTCPPorts = [
          443
          3636
        ];
        enableSops = true;
        associatedDomains = [ "account.partanengroup.de" ];
        additionalBindMounts = {
          "/var/lib/acme" = {
            hostPath = "/persist/Kanidm-acme";
            isReadOnly = false;
          };
          "/var/lib/kanidm" = {
            hostPath = "/persist/backMeUp/Kanidm";
            isReadOnly = false;
          };
          # persistent storage for the kanidm-mail-sender config (API token);
          # the container itself is ephemeral
          "/var/lib/kanidm-mail-sender" = {
            hostPath = "/persist/backMeUp/Kanidm/mail-sender";
            isReadOnly = false;
          };
        };
        additionalSpecialArgs.trustedProxyIP = config.myModules.nebula."serverNetwork".ipMap.IonosVPS;
        config = ./kanidm/configuration.nix;
      };
      "Email" = {
        hostID = 138;
        after = [ "Kanidm" ];
        openTCPPorts = [
          25 # SMTP
          80 # ACME challenge
          #110 #POP3 STARTTLS, enable if enablePop3 is set in snm
          143 # IMAP STARTTLS
          443 # HTTPS for roundcube and rspamd UI
          465 # SMTP TLS
          #587 # SMTP STARTTLS, enable if needed but discouraged
          993 # IMAP TLS
          #995 #POP3 TLS, enable if enablePop3Ssl is set in snm
          #4190 #sieve, enable if enableManageSieve is set in snm
        ];
        nebulaGateway = config.myModules.nebula."serverNetwork".ipMap.IonosVPS2;
        enableSops = true;
        associatedDomains = [ "mail.partanengroup.de" ];
        additionalBindMounts = {
          "/var/lib/acme" = {
            hostPath = "/persist/Email/acme";
            isReadOnly = false;
          };
          "/var/lib/rspamd" = {
            hostPath = "/persist/Email/rspamd";
            isReadOnly = false;
          };
          "/var/lib/postgresql" = {
            hostPath = "/persist/Email/roundcube";
            isReadOnly = false;
          };
          "/persist/backMeUp" = {
            hostPath = "/persist/backMeUp/Email";
            isReadOnly = false;
          };
        };
        config = ./email/configuration.nix;
      };
      "Project-W" = {
        hostID = 139;
        after = [
          "Kanidm"
          "Email"
        ];
        openTCPPorts = [
          5000
        ];
        enableSops = true;
        additionalBindMounts = {
          "/var/lib/postgresql" = {
            hostPath = "/persist/Project-W/postgresql";
            isReadOnly = false;
          };
          "/var/lib/project-W-runner" = {
            hostPath = "/persist/Project-W/runner-models";
            isReadOnly = false;
          };
          "/persist/backMeUp" = {
            hostPath = "/persist/backMeUp/Project-W";
            isReadOnly = false;
          };
        };
        additionalSpecialArgs.trustedProxyIP = config.myModules.nebula."serverNetwork".ipMap.IonosVPS;
        config = ./project-w/configuration.nix;
      };
      "Audiobookshelf" = {
        hostID = 140;
        after = [
          "Kanidm"
        ];
        openTCPPorts = [
          8000
        ];
        additionalBindMounts = {
          "/var/lib/audiobookshelf" = {
            hostPath = "/persist/backMeUp/Audiobookshelf";
            isReadOnly = false;
          };
          "/mnt/Audiobookshelf" = {
            hostPath = "/newData/Audiobookshelf";
            isReadOnly = false;
          };
        };
        config = ./audiobookshelf/configuration.nix;
      };
    };
  };
}
