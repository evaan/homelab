{ config, ... }:

{
  virtualisation.oci-containers.containers.tdarr-node = {
    image = "ghcr.io/haveagitgat/tdarr_node:latest";
    labels."dev.vigil.enable" = "true";
    environment = {
      PUID = "1000";
      PGID = "1000";
      TZ = "America/St_Johns";
      nodeName = config.networking.hostName;
      serverURL = "http://192.168.7.3:8266";
      nodeType = "unmapped";
      unmappedNodeCache = "/temp";
      inContainer = "true";
    };
    devices = [
      "/dev/dri:/dev/dri"
    ];
    volumes = [
      "tdarr-node-config:/app/configs"
      "tdarr-node-logs:/app/logs"
      "tdarr-node-cache:/temp"
    ];
  };
}
