{
  config,
  pkgs,
  lib,
  hostName,
  trustedProxyIP,
  ...
}:

let
  # declarative template for the kanidm-mail-sender config, generated with the
  # same TOML serializer the kanidm module uses for server.toml. kanidm-mail-sender
  # only accepts literal values in TOML (no secret file references), so the
  # setup script substitutes the @token@ and @smtp_password@ placeholders.
  mailSenderConfigFormat = pkgs.formats.toml { };
  mailSenderConfigTemplate = mailSenderConfigFormat.generate "kanidm-mail-sender.toml.in" {
    token = "@token@";
    instance_display_name = "Partanen Group Account";
    instance_url = config.services.kanidm.server.settings.origin;
    mail_from_address = "noreply@partanengroup.de";
    mail_reply_to_address = "admin@partanengroup.de";
    mail_relay = "smtps://mail.partanengroup.de";
    mail_username = "noreply@partanengroup.de";
    mail_password = "@smtp_password@";
  };
in
{
  sops.secrets."ionos".sopsFile = ../../secrets/${hostName}/kanidm.yaml;
  security.acme = {
    acceptTerms = true;
    defaults = {
      email = "admin@partanengroup.de";
      dnsProvider = "ionos";
      environmentFile = config.sops.secrets."ionos".path;
      extraLegoFlags = [
        "--dns.resolvers=1.1.1.1:53,8.8.8.8:53"
      ];
    };
    certs."account.partanengroup.de" = {
      group = "kanidm";
    };
  };

  sops.secrets."admin_password" = {
    sopsFile = ../../secrets/${hostName}/kanidm.yaml;
    owner = "kanidm";
  };
  sops.secrets."idm_admin_password" = {
    sopsFile = ../../secrets/${hostName}/kanidm.yaml;
    owner = "kanidm";
  };
  # password for noreply@partanengroup.de at the SMTP relay (mail.partanengroup.de),
  # used by kanidm-mail-sender. Same value as used by Nextcloud/Project-W.
  sops.secrets."smtp_password" = {
    sopsFile = ../../secrets/${hostName}/kanidm.yaml;
  };
  sops.secrets."test-nextcloud_service" = {
    sopsFile = ../../secrets/${hostName}/Nextcloud-Testing_client-secret.yaml;
    owner = "kanidm";
  };
  sops.secrets."nextcloud_service" = {
    sopsFile = ../../secrets/${hostName}/Nextcloud_client-secret.yaml;
    owner = "kanidm";
  };
  sops.secrets."project-w_service" = {
    sopsFile = ../../secrets/${hostName}/Project-W_client-secret.yaml;
    owner = "kanidm";
  };
  sops.secrets."audiobookshelf_service" = {
    sopsFile = ../../secrets/${hostName}/Audiobookshelf_client-secret.yaml;
    owner = "kanidm";
  };
  services.kanidm = {
    package = pkgs.kanidmWithSecretProvisioning_1_12;
    server = {
      enable = true;
      settings = {
        version = "2";
        domain = "account.partanengroup.de";
        origin = "https://account.partanengroup.de";
        tls_key = "/var/lib/acme/account.partanengroup.de/key.pem";
        tls_chain = "/var/lib/acme/account.partanengroup.de/fullchain.pem";
        http_client_address_info.proxy-v2 = [
          "10.42.42.1"
          trustedProxyIP
        ];
        bindaddress = "0.0.0.0:443";
        ldapbindaddress = "10.42.42.137:3636";
      };
    };
    # client config (/etc/kanidm/config) used by the kanidm CLI and kanidm-mail-sender.
    # account.partanengroup.de resolves to 127.0.0.1 inside this container
    # (associatedDomains -> /etc/hosts entry), so TLS hostname verification passes.
    client = {
      enable = true;
      settings = {
        uri = "https://account.partanengroup.de";
      };
    };
    provision = {
      enable = true;
      adminPasswordFile = config.sops.secrets."admin_password".path;
      idmAdminPasswordFile = config.sops.secrets."idm_admin_password".path;

      groups = {
        "mail-server" = { };
        "jellyfin" = { };
        "jellyfin-admin" = { };
        "test-nextcloud" = { };
        "nextcloud" = { };
        "hass-admin" = { };
        "hass" = { };
        "project-w" = { };
        "project-w-admin" = { };
        "family" = { };
        "higher-quota" = { };
        "audiobookshelf" = { };
        "audiobookshelf_admin" = { };
      };

      systems.oauth2 = {
        "test-nextcloud_service" = {
          displayName = "Nextcloud test instance";
          originLanding = "https://test.partanengroup.de/apps/user_oidc/login/1";
          originUrl = "https://test.partanengroup.de/apps/user_oidc/code";
          basicSecretFile = config.sops.secrets."test-nextcloud_service".path;
          scopeMaps."test-nextcloud" = [
            "openid"
            "profile"
            "email"
          ];
          claimMaps = {
            "groups".valuesByGroup."family" = [ "Familie" ];
            "quota" = {
              valuesByGroup."family" = [ "2199023255552" ]; # 2TiB
              joinType = "ssv";
            };
          };
        };
        "nextcloud_service" = {
          displayName = "Nextcloud main instance";
          originLanding = "https://partanengroup.de/apps/user_oidc/login/1";
          originUrl = "https://partanengroup.de/apps/user_oidc/code";
          basicSecretFile = config.sops.secrets."nextcloud_service".path;
          scopeMaps."nextcloud" = [
            "openid"
            "profile"
            "email"
          ];
          claimMaps = {
            "groups".valuesByGroup."family" = [ "Familie" ];
            "quota" = {
              valuesByGroup."family" = [ "2199023255552" ]; # 2TiB
              valuesByGroup."higher-quota" = [ "107374182400" ]; # 100GiB
              joinType = "ssv";
            };
          };
        };
        "project-w_service" = {
          displayName = "Project-W instance";
          originLanding = "https://project-w.partanengroup.de/api/oidc/login/partanengroup%20account";
          originUrl = "https://project-w.partanengroup.de/api/oidc/auth/partanengroup%20account";
          basicSecretFile = config.sops.secrets."project-w_service".path;
          scopeMaps."project-w" = [
            "openid"
            "profile"
            "email"
          ];
          claimMaps = {
            "role".valuesByGroup = {
              "project-w" = [ "user" ];
              "project-w-admin" = [ "admin" ];
            };
          };
        };
        "audiobookshelf_service" = {
          displayName = "Audiobookshelf";
          originLanding = "https://audiobooks.partanengroup.de";
          originUrl = [
            "https://audiobooks.partanengroup.de/auth/openid/callback"
            "https://audiobooks.partanengroup.de/auth/openid/mobile-redirect"
            "https://audiobooks.partanengroup.de/audiobookshelf/auth/openid/callback"
            "https://audiobooks.partanengroup.de/audiobookshelf/auth/openid/mobile-redirect"
          ];
          basicSecretFile = config.sops.secrets."audiobookshelf_service".path;
          scopeMaps."audiobookshelf" = [
            "openid"
            "profile"
            "email"
            "audiobookshelf_group"
          ];
          claimMaps."audiobookshelf_group".valuesByGroup = {
            "audiobookshelf" = [ "user" ];
            "audiobookshelf_admin" = [ "admin" ];
          };
        };
      };

      persons = {
        "noreply" = {
          #service account for sending noreply emails. Cannot put Kanidm service accounts into provisioned groups and email to it
          displayName = "noreply";
          mailAddresses = [ "noreply@partanengroup.de" ];
          groups = [
            "mail-server"
          ];
        };
        "julian" = {
          displayName = "Julian";
          legalName = "Julian Partanen";
          mailAddresses = [ "julian@partanengroup.de" ];
          groups = [
            "family"
            "test-nextcloud"
            "nextcloud"
            "mail-server"
            "jellyfin"
            "jellyfin-admin"
            "hass"
            "hass-admin"
            "project-w"
            "project-w-admin"
            "audiobookshelf"
            "audiobookshelf_admin"
          ];
        };
        "marvin" = {
          displayName = "Marvin Partanen"; # for compatibility with old Nextcloud username until custom attributes are a thing
          legalName = "Marvin Partanen";
          mailAddresses = [ "marvin@partanengroup.de" ];
          groups = [
            "family"
            "nextcloud"
            "mail-server"
            "jellyfin"
            "hass"
            "audiobookshelf"
          ];
        };
        "robin" = {
          displayName = "Robin";
          legalName = "Robin Partanen";
          mailAddresses = [ "robin@partanengroup.de" ];
          groups = [
            "family"
            "nextcloud"
            "mail-server"
            "jellyfin"
            "hass"
            "audiobookshelf"
          ];
        };
        "finn" = {
          displayName = "Finn";
          legalName = "Finn Partanen";
          mailAddresses = [ "fnpartanen@t-online.de" ];
          groups = [
            "family"
            "nextcloud"
            "jellyfin"
            "hass"
            "audiobookshelf"
          ];
        };
        "maria" = {
          displayName = "Maria";
          legalName = "Maria Partanen";
          mailAddresses = [ "partanen@t-online.de" ];
          groups = [
            "family"
            "nextcloud"
            "jellyfin"
            "hass"
            "audiobookshelf"
          ];
        };
        "fabian" = {
          displayName = "fpartanen@t-online.de"; # for compatibility with old Nextcloud username until custom attributes are a thing
          legalName = "Fabian Partanen";
          mailAddresses = [ "fpartanen@t-online.de" ];
          groups = [
            "family"
            "nextcloud"
            "jellyfin"
            "hass"
            "audiobookshelf"
          ];
        };
        "raoul" = {
          displayName = "raoul";
          legalName = "Raoul Honermann";
          mailAddresses = [ "raoul@honermann.info" ];
          groups = [
            "nextcloud"
            "jellyfin"
            "audiobookshelf"
          ];
        };
        "annalena" = {
          displayName = "annalena";
          legalName = "Annalena Frey";
          mailAddresses = [ "annalena-frey1@web.de" ];
          groups = [
            "nextcloud"
            "higher-quota"
            "jellyfin"
            "audiobookshelf"
          ];
        };
        "maximilian" = {
          displayName = "maximilian.inckmann";
          legalName = "Maximilian Inckmann";
          mailAddresses = [ "maximilian@inckmann.de" ];
          groups = [
            "nextcloud"
            "jellyfin"
            "audiobookshelf"
          ];
        };
        "teodor" = {
          displayName = "teodor";
          legalName = "Teodor Ticu";
          mailAddresses = [ "teodor.ticu@gmail.com" ];
          groups = [
            "nextcloud"
            "jellyfin"
            "audiobookshelf"
          ];
        };
      };
    };
  };

  # Self-service account recovery via email.
  # Kanidm queues outgoing messages (e.g. credential reset links) in its database;
  # the kanidm-mail-sender daemon picks them up via a service account and sends
  # them through the SMTP relay. See https://kanidm.github.io/kanidm/stable/email_setup.html
  users.users.kanidm-mail = {
    isSystemUser = true;
    group = "kanidm-mail";
  };
  users.groups.kanidm-mail = { };

  systemd.services.kanidm-mail-sender-setup = {
    description = "Kanidm mail sender provisioning";
    after = [ "kanidm.service" ];
    requires = [ "kanidm.service" ];
    partOf = [ "kanidm.service" ];
    wantedBy = [ "multi-user.target" ];
    # kanidm CLI and curl for the setup script below
    path = [
      config.services.kanidm.package
      pkgs.curl
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      RuntimeDirectory = "kanidm-mail-sender-setup";
      ExecStart = pkgs.writeShellScript "kanidm-mail-sender-setup" ''
        set -euo pipefail
        umask 077

        configFile=/var/lib/kanidm-mail-sender/mail-sender.toml

        export KANIDM_TOKEN_CACHE_PATH=/run/kanidm-mail-sender-setup/tokens
        export KANIDM_PASSWORD="$(< ${config.sops.secrets."idm_admin_password".path})"

        kanidm login -D idm_admin

        # only create the account if it is missing (idempotent)
        # NOTE: `service-account get` exits 0 even when the account does not
        # exist ("No matching entries"), so check the list output instead.
        if ! kanidm service-account list 2>/dev/null | grep -q 'mail-sender'; then
          kanidm service-account create mail-sender "Kanidm Mail Sender" idm_admins
        fi
        # no-op if already a member
        kanidm group add-members idm_message_senders mail-sender 2>/dev/null || true

        # POSIX-enable all provisioned persons so they can be discovered and
        # authenticated through LDAP/POSIX. Idempotent: re-running on an already
        # enabled entry fails harmlessly; uid numbers are auto-assigned from the
        # entry UUID. Add e.g. `--shell /run/current-system/sw/bin/bash` if unix
        # logins are desired.
        for person in ${lib.concatStringsSep " " (builtins.attrNames config.services.kanidm.provision.persons)}; do
          kanidm person posix set "$person" 2>/dev/null || true
        done

        # reuse the existing token if it is still valid; only generate a new one
        # otherwise, since generated tokens are *added* (not replaced) and never
        # expire unless an expiry is given
        token=""
        if [ -f "$configFile" ]; then
          old_token="$(sed -n 's/^token = "\(.*\)"$/\1/p' "$configFile")"
          if [ -n "$old_token" ] && curl -sf -o /dev/null \
            -H "Authorization: Bearer $old_token" \
            https://account.partanengroup.de/v1/self
          then
            token="$old_token"
          fi
        fi
        if [ -z "$token" ]; then
          token="$(kanidm service-account api-token generate mail-sender nixos-managed --readwrite | tail -n1)"
        fi

        # allow users to trigger credential reset links themselves from the login page
        # (idempotent: setting the same value twice changes nothing)
        # NOTE: this needs `admin`, not `idm_admin`: the builtin ACP
        # `idm_acp_domain_admin` grants search/modify on the domain entry only to
        # the `domain_admins` group. idm_admin cannot even search it, which makes
        # the CLI fail with a misleading 404 "Item not found".
        export KANIDM_PASSWORD="$(< ${config.sops.secrets."admin_password".path})"
        kanidm login -D admin
        # -D is required here: after logging in as both idm_admin and admin the
        # token cache holds two sessions, and without -D the CLI would try to
        # prompt for which one to use (which fails in a non-interactive unit).
        kanidm -D admin system domain set-allow-account-recovery true

        # escape-free substitution via bash parameter expansion, since the SMTP
        # password may contain characters that are special to sed etc.
        config="$(< ${mailSenderConfigTemplate})"
        config="''${config//@token@/$token}"
        config="''${config//@smtp_password@/$(< ${config.sops.secrets."smtp_password".path})}"
        printf '%s\n' "$config" > "$configFile"
        chown root:kanidm-mail "$configFile"
        chmod 0640 "$configFile"

        # revoke the CLI sessions again (best-effort: the work above is done,
        # a failed logout should not fail the unit)
        kanidm logout -D admin || true
        kanidm logout -D idm_admin || true
      '';
    };
  };

  systemd.services.kanidm-mail-sender = {
    description = "Kanidm mail sender";
    after = [ "kanidm-mail-sender-setup.service" ];
    requires = [ "kanidm-mail-sender-setup.service" ];
    partOf = [ "kanidm.service" ];
    bindsTo = [ "kanidm.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      # uses the default client config at /etc/kanidm/config
      ExecStart = "${config.services.kanidm.package}/bin/kanidm-mail-sender -m /var/lib/kanidm-mail-sender/mail-sender.toml";
      User = "kanidm-mail";
      Group = "kanidm-mail";
      Restart = "on-failure";
      RestartSec = "10s";
      NoNewPrivileges = true;
      PrivateTmp = true;
      PrivateDevices = true;
      ProtectHome = true;
      ProtectSystem = "strict";
      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectControlGroups = true;
      RestrictAddressFamilies = [
        "AF_INET"
        "AF_INET6"
      ];
      LockPersonality = true;
      MemoryDenyWriteExecute = true;
    };
  };

  environment.systemPackages = [
    config.services.kanidm.package
  ];
}
