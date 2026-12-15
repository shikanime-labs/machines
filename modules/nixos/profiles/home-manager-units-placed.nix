{ config, lib, ... }:

let
  hmUsers = lib.attrNames config.home-manager.users;
in
{
  config = lib.mkIf (hmUsers != [ ]) {
    systemd.services = lib.listToAttrs (
      map (name: {
        name = "home-manager-${name}";
        value.before = [ "user@.service" ];
      }) hmUsers
    );
  };
}
