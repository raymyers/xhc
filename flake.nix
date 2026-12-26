{
  description = "xhc: whole-program Haskell compiler with dependent and cubical types";

  nixConfig = {
    extra-substituters = "https://cache.openfp.net";
    extra-trusted-public-keys = "cache.openfp.net-1:ThN0P23SdgO8mRfZDCr0FZICFv9f2Llv1wqpfDoaMY4=";
  };

  inputs = {
    horizon-core.url = "git+https://nixlab.openfp.net/package-sets/haskell/horizon-xhc?ref=refs/tags/snapshots/lts/xhc-0.4.x/3";
    horizon-flake-parts.url = "git+https://nixlab.openfp.net/nix/horizon-flake-parts?ref=refs/tags/0.46.1";
    nixica.url = "git+https://nixlab.openfp.net/nix/nixica?ref=refs/tags/0.13.3";
    nixpkgs.url = "github:nixos/nixpkgs?ref=refs/tags/25.11";
  };

  outputs =
    inputs:
    inputs.nixica.lib.mkFlake {
      inherit inputs;
      modules = ./nix;
    };
}
