{
  self,
  mergeLibs,
  myLib,
  ...
}@flake:
let
  # Helper function for creating the system config for NixOS
  mkHost =
    hostsList: hostname:
    {
      username ? throw "username must be set for ${hostname}",
      system ? throw "system must be set for ${hostname}",
      stateVersion ? myLib.conds.defaultStateVersion,
      roles ? [ ],
      nixpkgsInput ? "nixpkgs",
    }:
    let
      nixpkgs = flake.inputs.${nixpkgsInput};
      hostInputs = flake.inputs // {
        inherit nixpkgs;
      };
      lib = mergeLibs hostInputs;
      hostLib = import ./default.nix {
        inherit self;
        inputs = hostInputs;
      };
    in
    nixpkgs.lib.nixosSystem {
      # Make sure we pass everything from the flake inputs and from the mkHost parameters
      specialArgs = builtins.removeAttrs flake [ "mergeLibs" ] // {
        inputs = hostInputs;
        inherit
          lib
          hostname
          username
          system
          stateVersion
          ;
        # All hostnames in the flake, for use in modules that need to know about
        # other hosts
        hostNames = builtins.attrNames hostsList;
        # Inject the host/user-bound myLib directly for module use!
        myLib = hostLib.boundWith { inherit hostname username; };
      };
      modules =
        hostLib.slimports {
          paths = lib.flatten [
            ../config/core

            # Import a group of features/options from a role group
            (map (r: ../config/roles/${r}) roles)

            # Host machine
            ../hosts/${hostname}/config
            ../hosts/${hostname}/hardware-configuration.nix
            ../hosts/${hostname}/main.nix

            # Primary User
            ../home/${username}/main.nix
          ];
        }
        ++ self.nixosModules.default;
    };
in
mkHost
