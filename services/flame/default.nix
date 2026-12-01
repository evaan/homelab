{ config, pkgs, ... }:

{
  virtualisation.oci-containers.containers.flame = {
    image = "pawelmalak/flame:2.3.1";
    labels."dev.vigil.enable" = "true";
    environment = {
      TZ = config.time.timeZone;
    };
    volumes = [
      "flame-data:/app/data"
      # This release loads /run/secrets/password as the PASSWORD environment value.
      "/var/lib/secrets/flame-password:/run/secrets/password:ro"
    ];
    ports = [ "192.168.7.2:5005:5005" ];
  };

  systemd.tmpfiles.rules = [
    "d /var/lib/secrets 0700 root root -"
  ];

  systemd.services = {
    flame-password = {
      description = "Create the persistent Flame admin password";
      before = [ "docker-flame.service" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        UMask = "0077";
      };
      script = ''
        if [ ! -e /var/lib/secrets/flame-password ]; then
          ${pkgs.openssl}/bin/openssl rand -hex 24 > /var/lib/secrets/flame-password
        fi
      '';
    };

    docker-flame = {
      requires = [ "flame-password.service" ];
      after = [ "flame-password.service" ];
    };
  };
}
