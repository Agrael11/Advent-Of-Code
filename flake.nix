{
  description = "Advent of Code .NET 9 development shell";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.11";

  outputs = { nixpkgs, ... }: {
    devShells = nixpkgs.lib.genAttrs [
      "x86_64-linux"
      "aarch64-linux"
      "x86_64-darwin"
      "aarch64-darwin"
    ] (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        sdk = pkgs.dotnetCorePackages.sdk_9_0;
      in {
        default = pkgs.mkShell {
          packages = [ sdk ];
          DOTNET_ROOT = "${sdk}/share/dotnet";
        };
      });
  };
}
