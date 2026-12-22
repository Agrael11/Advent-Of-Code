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
        acceptAndroidLicense = false;
        pkgs = import nixpkgs {
          inherit system;
          config.android_sdk.accept_license = acceptAndroidLicense;
          config.allowUnfree = acceptAndroidLicense;
        };
        android = (pkgs.androidenv.composeAndroidPackages {
          platformVersions = [ "35" ];
          buildToolsVersions = [ "35.0.0" ];
          includeCmake = false;
        }).androidsdk;
        sdk = pkgs.dotnetCorePackages.sdk_9_0;
        desktopLibs = pkgs.lib.makeLibraryPath (with pkgs; [
          fontconfig
          libGL
          xorg.libX11
          xorg.libICE
          xorg.libSM
          xorg.libXi
          xorg.libXrandr
          xorg.libXcursor
        ]);
      in {
        default = pkgs.mkShell {
          packages = [ sdk pkgs.mono pkgs.jdk17 ]
            ++ pkgs.lib.optional acceptAndroidLicense android;
          JAVA_HOME = pkgs.jdk17.home;
          shellHook = ''
            ${pkgs.lib.optionalString pkgs.stdenv.isLinux ''
              export LD_LIBRARY_PATH="${desktopLibs}''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
            ''}
            ${pkgs.lib.optionalString acceptAndroidLicense ''
              export ANDROID_HOME="${android}/libexec/android-sdk"
              export ANDROID_SDK_ROOT="$ANDROID_HOME"
              export AndroidSdkDirectory="$ANDROID_HOME"
            ''}
            # Workloads write into the SDK, so keep a writable copy per Nix SDK.
            export DOTNET_ROOT="$PWD/.direnv/sdk-${builtins.baseNameOf sdk.outPath}"
            export DOTNET_HOST_PATH="$DOTNET_ROOT/dotnet"
            export PATH="$DOTNET_ROOT:$PATH"

            setup_workloads() (
              set -e
              mkdir -p .direnv
              ${pkgs.lib.optionalString pkgs.stdenv.isLinux ''
                exec 9>.direnv/workload.lock
                ${pkgs.util-linux}/bin/flock 9
              ''}
              if [ ! -d "$DOTNET_ROOT" ]; then
                tmp=$(mktemp -d .direnv/sdk.XXXXXXXX)
                cp -R "${sdk}/share/dotnet/." "$tmp"
                chmod -R u+w "$tmp"
                mv -T "$tmp" "$DOTNET_ROOT"
              fi

              workloads="android wasm-tools${pkgs.lib.optionalString pkgs.stdenv.isDarwin " ios"}"
              if [ "$(cat "$DOTNET_ROOT/.workloads" 2>/dev/null)" != "$workloads" ]; then
                "$DOTNET_HOST_PATH" workload install $workloads --skip-manifest-update
                echo "$workloads" > "$DOTNET_ROOT/.workloads"
              elif ! compgen -G "$DOTNET_ROOT/packs/Microsoft.Android.Sdk.*/35.*/Sdk/Sdk.targets" >/dev/null; then
                "$DOTNET_HOST_PATH" workload repair
              fi

              # Rider discovers the SDK before its direnv plugin starts.
              ln -sfnT "$DOTNET_ROOT" .direnv/rider-dotnet
            )
            setup_workloads
          '';
        };
      });
  };
}
