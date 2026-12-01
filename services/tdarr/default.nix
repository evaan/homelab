{ config, ... }:

{
  systemd.services.docker-tdarr-node.unitConfig.RequiresMountsFor = [
    ''"/mnt/arceuus/TV Shows"''
    "/mnt/arceuus/Movies"
    "/mnt/arceuus/Cache"
  ];

  virtualisation.oci-containers.containers.tdarr-node = {
    image = "ghcr.io/haveagitgat/tdarr_node:latest";
    labels."dev.vigil.enable" = "true";
    environment = {
      PUID = "1000";
      PGID = "1000";
      TZ = "America/St_Johns";
      nodeName = config.networking.hostName;
      serverURL = "http://192.168.7.3:30029";
      nodeType = "mapped";
      inContainer = "true";
    };
    devices = [
      "/dev/dri:/dev/dri"
    ];
    volumes = [
      "tdarr-node-config:/app/configs"
      "tdarr-node-logs:/app/logs"
      "/mnt/arceuus/TV Shows:/mnt/arceuus/TV Shows"
      "/mnt/arceuus/Movies:/mnt/arceuus/Movies"
      "/mnt/arceuus/Cache:/mnt/arceuus/Cache"
    ];
  };
}
