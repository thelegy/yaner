{ wat, ... }:
{
  flake.nixosModules.janDev = wat.mkModule [ "janDev" ] (
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      wat.thelegy.zsh.enable = lib.mkDefault true;

      users.users =
        lib.genAttrs
          [
            "jan-dev1"
            "jan-dev2"
            "jan-dev3"
            "jan-dev4"
          ]
          (_: {
            isNormalUser = true;
            linger = true;
            shell = pkgs.zsh;
            openssh.authorizedKeys.keys = config.users.users.beinke.openssh.authorizedKeys.keys;
            packages = [
              pkgs.direnv
              pkgs.fnm
              pkgs.nodejs
            ];
          });
    }
  );
}
