{ config, ... }:

{
  networking.wireless = {
    enable = true;
    networks = {
      "SFR_E368".pskRaw = "ext:psk_sfr_e368";
      "SFR_E368_5SGHZ".pskRaw = "ext:psk_sfr_e368_5ghz";
      "Vintage Korean".pskRaw = "ext:psk_vintage_korean";
    };
    secretsFile = config.sops.templates.wifi.path;
  };

  sops = {
    secrets = {
      wifi-sfr-e368 = {
        group = "wpa_supplicant";
        owner = "wpa_supplicant";
        restartUnits = [ "wpa_supplicant.service" ];
        sopsFile = ../../../secrets/shared/wifi.enc.yaml;
      };
      wifi-sfr-e368-5ghz = {
        group = "wpa_supplicant";
        owner = "wpa_supplicant";
        restartUnits = [ "wpa_supplicant.service" ];
        sopsFile = ../../../secrets/shared/wifi.enc.yaml;
      };
      wifi-vintage-korean = {
        group = "wpa_supplicant";
        owner = "wpa_supplicant";
        restartUnits = [ "wpa_supplicant.service" ];
        sopsFile = ../../../secrets/shared/wifi.enc.yaml;
      };
    };
    templates = {
      wifi = {
        content = ''
          psk_sfr_e368=${config.sops.placeholder.wifi-sfr-e368}
          psk_sfr_e368_5ghz=${config.sops.placeholder.wifi-sfr-e368-5ghz}
          psk_vintage_korean=${config.sops.placeholder.wifi-vintage-korean}
        '';
        restartUnits = [ "wpa_supplicant.service" ];
      };
    };
  };
}
