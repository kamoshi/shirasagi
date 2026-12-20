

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

      shirasagi = pkgs.buildDotnetModule {
        pname = "shirasagi";
        version = "1.0.0";

        src = ./.;
        projectFile = "Server/Server.csproj";

        dotnet-sdk = dotnetSdk;
        dotnet-runtime = pkgs.dotnetCorePackages.aspnetcore_11_0;

        nugetDeps = ./deps.json;

        executables = [ "Server" ];

        meta.mainProgram = "Server";
      };
    in
    {
      packages.${system}.default = shirasagi;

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
          echo "Shirasagi development environment"
          dotnet --version
        '';
      };

      # NixOS module
      nixosModules.default = { config, lib, ... }: {
        options.services.shirasagi = {
          enable = lib.mkEnableOption "Shirasagi server";

          host = lib.mkOption {
            type = lib.types.str;
            default = "127.0.0.1";
            description = "HTTP listening address.";
          };

          port = lib.mkOption {
            type = lib.types.port;
            default = 5000;
            description = "HTTP listening port.";
          };
        };

        config = lib.mkIf config.services.shirasagi.enable {
          systemd.services.shirasagi = {
            description = "Shirasagi .NET Server";
            wantedBy = [ "multi-user.target" ];
            after = [ "network.target" ];

            environment = {
              ASPNETCORE_ENVIRONMENT = "Production";

              ASPNETCORE_URLS =
                "http://${config.services.shirasagi.host}:${toString config.services.shirasagi.port}";

              HOME = "/var/lib/shirasagi";
            };

            serviceConfig = {
              ExecStart = "${shirasagi}/bin/Server";

              Restart = "on-failure";
              RestartSec = "5s";

              DynamicUser = true;
              StateDirectory = "shirasagi";

              WorkingDirectory = "${shirasagi}";

              NoNewPrivileges = true;
              PrivateTmp = true;
              ProtectSystem = "strict";
              ProtectHome = true;
            };
          };
        };
      };
    };
}
