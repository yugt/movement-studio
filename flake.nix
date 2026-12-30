{
  description = "Movement Studio: interactive mechanical watches in Elm and CAD";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      slugs = builtins.attrNames (
        lib.filterAttrs (_: kind: kind == "directory") (builtins.readDir ./movements)
      );
      movement = slug: ./movements + "/${slug}";
      # A movement may be written in something other than Elm; it then has no elm.json.
      usesElm = slug: builtins.pathExists (movement slug + "/elm.json");
      # Its model may be written and checked in Python, with or without Elm pages.
      usesPython = slug: builtins.pathExists (movement slug + "/checks/all.mjs");
      systems = [
        "aarch64-darwin"
        "x86_64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];
      forEachSystem =
        f:
        lib.genAttrs systems (
          system:
          let
            pkgs = nixpkgs.legacyPackages.${system};
            elmCache = import ./nix/elm-cache.nix { inherit pkgs; };
          in
          f {
            inherit pkgs system elmCache;
            nodejs = pkgs.nodejs_22;
            tools = with pkgs.elmPackages; [
              elm
              elm-test
              elm-format
            ];
            seed = cache: ''
              mkdir -p "$ELM_HOME"
              cp -R ${cache}/. "$ELM_HOME/"
              chmod -R u+w "$ELM_HOME"
            '';
          }
        );
    in
    {
      packages = forEachSystem (
        {
          pkgs,
          nodejs,
          tools,
          seed,
          elmCache,
          ...
        }:
        let
          npmDeps = pkgs.fetchNpmDeps {
            name = "movement-studio-1.0.0-npm-deps";
            src = lib.fileset.toSource {
              root = ./.;
              fileset = ./package-lock.json;
            };
            hash = "sha256-8XHdva+d9MQf9uz7nftk3U5ZHJ9RuBRe97PJ/Hy1yUA=";
          };
          prepare = cache: ''
            export ELM_HOME="$TMPDIR/elm-home"
            ${seed cache}
          '';
          package =
            name: files: attrs:
            pkgs.buildNpmPackage (
              {
                pname = name;
                version = (lib.importJSON ./package.json).version;
                inherit nodejs npmDeps;
                src = lib.fileset.toSource {
                  root = ./.;
                  fileset = lib.fileset.unions (
                    [
                      ./package.json
                      ./package-lock.json
                    ]
                    ++ files
                  );
                };
                nativeBuildInputs = tools;
                preBuild = prepare elmCache;
                doCheck = true;
              }
              // attrs
            );

          watches = lib.genAttrs slugs (
            slug:
            package slug [ (movement slug) ./shared/elm ./shared/cad ./shared/renderer ./shared/styles ] {
              npmWorkspace = slug;
              nativeBuildInputs =
                lib.optionals (usesElm slug) tools
                ++ lib.optional (usesPython slug) (
                  pkgs.python3.withPackages (p: [
                    p.numpy
                    p.scipy
                    p.shapely
                  ])
                );
              preBuild = lib.optionalString (usesElm slug) (
                prepare (
                  import ./nix/elm-cache.nix {
                    inherit pkgs;
                    manifest = movement slug + "/elm.json";
                  }
                )
              );
              checkPhase = ''
                runHook preCheck
                manifest=movements/${slug}/public/cad-nominal.json
                if [ -f "$src/$manifest" ]; then
                  cmp "$src/$manifest" "$manifest" || { echo "Commit the updated CAD bundle for ${slug}"; exit 1; }
                fi
                ${lib.optionalString (usesElm slug) "elm-format --validate movements/${slug}/{src,tests}"}
                npm run format:check -w ${slug}
                npm test -w ${slug}
                npm run check:cad-sync --if-present -w ${slug} -- --dist
                runHook postCheck
              '';
              installPhase = ''
                cp -R movements/${slug}/dist/site "$out"
              '';
            }
          );
          cards = lib.concatMap (slug: [
            (movement slug + "/package.json")
            (lib.fileset.maybeMissing (movement slug + "/public/cover.webp"))
          ]) slugs;
        in
        watches
        // {
          starter = package "movement-starter" [ ./templates ./shared ./tests/isolation.mjs ] {
            npmBuildScript = "test:starter";
            checkPhase = ''
              elm-format --validate templates/movement/{src,tests}
              npm --prefix templates/movement run format:check
            '';
            installPhase = ''cp -R templates/movement/dist/site "$out"'';
          };
          default =
            package "movement-studio"
              (
                cards
                ++ [
                  ./shared
                  ./scripts
                  ./tests
                  ./index.html
                  ./studio.css
                  ./vite.config.js
                ]
              )
              {
                npmBuildScript = "build:gallery";
                preBuild = lib.concatMapStringsSep "\n" (slug: ''
                  mkdir -p movements/${slug}/dist
                  cp -R ${watches.${slug}} movements/${slug}/dist/site
                '') slugs;
                checkPhase = ''
                  elm-format --validate shared/elm
                  npm run format:shared
                  npm run test:shared
                '';
                installPhase = ''cp -R dist "$out"'';
              };
        }
      );
      checks = forEachSystem ({ system, ... }: { inherit (self.packages.${system}) default starter; });
      devShells = forEachSystem (
        {
          pkgs,
          nodejs,
          tools,
          elmCache,
          seed,
          ...
        }:
        {
          default = pkgs.mkShell {
            packages = tools ++ [
              nodejs
              pkgs.nixfmt
              pkgs.prefetch-npm-deps
            ];
            shellHook = ''
              export ELM_HOME="$PWD/elm-stuff/nix-${builtins.baseNameOf elmCache}"
              if [ ! -f "$ELM_HOME/.seeded" ]; then
                ${seed elmCache}
                touch "$ELM_HOME/.seeded"
              fi
            '';
          };
        }
      );
      formatter = forEachSystem ({ pkgs, ... }: pkgs.nixfmt);
    };
}
