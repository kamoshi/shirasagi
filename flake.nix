{
  description = "Shirasagi .NET application";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };

      dotnetSdk = pkgs.dotnetCorePackages.sdk_11_0;
    in
    {
      # Production package
      packages.${system}.default =
        pkgs.buildDotnetModule {
          pname = "Server";
          version = "1.0.0";

          src = ./.;

          projectFile = "Server/Server.csproj";

          dotnet-sdk = dotnetSdk;
          dotnet-runtime = pkgs.dotnetCorePackages.aspnetcore_11_0;

          nugetDeps = ./deps.json;

          executables = [ "Server" ];
        };

      # Local development environment
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          dotnetSdk
          git
          curl
          jq
        ];

        DOTNET_ROOT = "${dotnetSdk}";
        DOTNET_CLI_TELEMETRY_OPTOUT = "1";

        shellHook = ''
          echo ".NET development environment"
          dotnet --version
        '';
      };
    };
}
