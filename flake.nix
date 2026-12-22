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
          packages = [ sdk, mono ];
          DOTNET_ROOT = "${sdk}/share/dotnet";
          # Expose the SDK layout directly to Rider during toolset discovery.
          shellHook = ''
            export PATH="$DOTNET_ROOT:$PATH"
            export DOTNET_HOST_PATH="$DOTNET_ROOT/dotnet"
            # Rider reads its solution settings before its direnv plugin runs.
            if [ -f advent_of_code.sln ] && [ -n "''${DIRENV_IN_ENVRC:-}" ]; then
              mkdir -p .direnv
              ln -sfnT "$DOTNET_ROOT" .direnv/rider-dotnet
            fi
          '';
        };
      });
  };
}
