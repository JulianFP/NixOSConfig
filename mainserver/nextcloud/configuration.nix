{
  config,
  lib,
  pkgs,
  hostName,
  trustedProxyIP,
  ...
}:

let
  cfg = config.services.nextcloud;
  oidc_client_id = if hostName == "Nextcloud" then "nextcloud_service" else "test-nextcloud_service";
in
{
  #setup sops secrets for nextcloud
  sops.secrets."nextcloud/secrets.json" = {
    mode = "0440";
    owner = "nextcloud";
    sopsFile = ../../secrets/${hostName}/nextcloud.yaml;
  };
  sops.secrets."${oidc_client_id}".sopsFile = ../../secrets/Kanidm/${hostName}_client-secret.yaml;

  #nextcloud setup
  services.nextcloud = {
    #boilerplate stuff
    enable = true;
    home = "/persist/backMeUp/nextcloud";
    datadir = "/mnt/cloudData/nextcloud";
    hostName = if hostName == "Nextcloud" then "partanengroup.de" else "test.partanengroup.de";
    package = pkgs.nextcloud35;
    secretFile = config.sops.secrets."nextcloud/secrets.json".path;

    #setup database
    database.createLocally = true;
    config.dbtype = "mysql";

    #setup caching
    caching.redis = true;
    configureRedis = true;

    #setup php
    maxUploadSize = "32G";
    phpOptions = {
      max_file_uploads = "20";
      "opcache.enable" = "1";
      "opcache.interned_strings_buffer" = "16";
      "opcache.max_accelerated_files" = "10000";
      "opcache.memory_consumption" = "2048";
      "opcache.save_comments" = "1";
      "opcache.validate_timestamps" = "0"; # disables opcache.revalidate_freq completely
      "opcache.jit" = "1255"; # php 8.0 or above required
      "opcache.jit_buffer_size" = "128M"; # php 8.0 or above required
    };
    poolSettings = {
      pm = "dynamic";
      "pm.max_children" = "128";
      "pm.start_servers" = "12";
      "pm.max_requests" = "512";
      "pm.min_spare_servers" = "12";
      "pm.max_spare_servers" = "32";
    };

    settings = {
      #setup reverse proxy config
      trusted_proxies = [
        "10.42.42.1"
        trustedProxyIP
      ];
      overwriteprotocol = "https";
      overwritehost = cfg.hostName;
      overwrite.cli.url = "${cfg.settings.overwriteprotocol}://${cfg.settings.overwritehost}";

      #set timeframe in which heavy operations should be done. This value as in hour of the day (1 -> 01:00) + 4 hour time window
      maintenance_window_start = 1;

      #some generic stuff
      default_phone_region = "DE";
      filelocking.enabled = true;

      #mail delivery
      mail_smtpmode = "smtp";
      mail_sendmailmode = "smtp";
      mail_from_address = "noreply";
      mail_smtpauth = true;
      mail_smtpauthtype = "PLAIN";
      mail_smtpsecure = "ssl";
      mail_send_plaintext_only = false;
      mail_smtphost = "mail.partanengroup.de";
      mail_smtpport = 465;
      mail_smtpname = "noreply@partanengroup.de";
      mail_domain = "partanengroup.de";

      #log as file for better compatibility with Nextcloud logreader and fluent-bit
      log_type = "file";

      #OIDC related
      allow_local_remote_servers = true;
      allow_user_to_change_display_name = false;
      lost_password_link = "disabled";
      user_oidc = {
        login_label = "Login with PartanenGroup Account";
        single_logout = false; # not supported by Kanidm yet, see https://github.com/kanidm/kanidm/issues/1997
      };
    };

    #install nextcloud apps
    extraApps = {
      inherit (cfg.package.packages.apps)
        user_oidc
        bookmarks
        calendar
        contacts
        groupfolders
        notes
        polls
        spreed
        tasks
        ;
    };
    extraAppsEnable = true;
  };

  #OIDC provider automatic provisioning
  sops.templates."nextcloud-oidc-setup-script" = {
    mode = "0500";
    content = ''
      #!/bin/sh
      nextcloud-occ user_oidc:provider "PartanenGroup Account" --clientid="${oidc_client_id}" --clientsecret="${
        config.sops.placeholder."${oidc_client_id}"
      }" --discoveryuri="https://account.partanengroup.de/oauth2/openid/${oidc_client_id}/.well-known/openid-configuration" --mapping-uid="name" --unique-uid=0 --group-provisioning=1 --check-bearer=1 --bearer-provisioning=1
    '';
  };
  systemd.services.nextcloud-custom-setup = {
    after = [ "nextcloud-setup.service" ];
    wantedBy = [ "multi-user.target" ];
    path = [
      config.services.nextcloud.occ
    ];
    serviceConfig = {
      Type = "exec";
      KillMode = "process";
      ExecStart = config.sops.templates."nextcloud-oidc-setup-script".path;
    };
  };

  #MariaDB tuning (created via services.nextcloud.database.createLocally)
  services.mysql.settings.mysqld = {
    # recommended by Nextcloud admin overview (default 100M is too small)
    innodb_log_file_size = "256M";
    # diagnostics recommended by Nextcloud admin overview (notice-level hints)
    slow_query_log = "ON";
    long_query_time = "2";
  };

  services.mysqlBackup = {
    enable = true;
    databases = [ "nextcloud" ];
    singleTransaction = true;
    calendar = "02:00:00";
    compressionAlg = "zstd";
    location = "/persist/backMeUp/mysqlBackup";
  };

  #scrape Nextcloud logs with fluent-bit
  services.fluent-bit.settings.pipeline = {
    inputs = [
      {
        name = "tail";
        tag = "nextcloud";
        path = "${config.services.nextcloud.datadir}/data/nextcloud.log";
        db = "/var/lib/private/fluent-bit/nextcloud.db";
        processors.logs = [
          {
            name = "content_modifier";
            action = "insert";
            key = "job";
            value = "nextcloud";
          }
          {
            name = "content_modifier";
            action = "insert";
            key = "host";
            value = hostName;
          }
        ];
      }
    ];
    outputs = [
      {
        name = "loki";
        match = "nextcloud";
        host = config.myModules.fluent-bit.host;
        labels = "job=$job,host=$host";
      }
    ];
  };
  systemd.services.fluent-bit.serviceConfig.SupplementaryGroups =
    lib.mkIf config.services.fluent-bit.enable
      [
        "nextcloud"
      ];
}
