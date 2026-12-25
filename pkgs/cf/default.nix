{
  lib,
  buildNpmPackage,
  fetchurl,
  jq,
  nodejs_24,
}:

let
  version = "1.4.0";
in
buildNpmPackage {
  pname = "cf";
  inherit version;
  nodejs = nodejs_24;

  src = fetchurl {
    url = "https://registry.npmjs.org/cf/-/cf-${version}.tgz";
    hash = "sha512-GTnhtXyZ8DxHu0Gm7Y1sR+Aqu40M8v1ywq1S6VYVAwMq4lx2+Sjqa7r/y89W63IOspZ25RwDqnE0j2/rv0Shxg==";
  };
  sourceRoot = "package";

  # The npm tarball ships no lockfile (update.sh generates this one) and
  # lists devDependencies with unresolvable peers; the lock omits them.
  postPatch = ''
    ${lib.getExe jq} 'del(.devDependencies, .scripts)' package.json > package.json.new
    mv package.json.new package.json
    cp ${./package-lock.json} package-lock.json
  '';

  npmDepsHash = "sha256-4ARAFzMyelAVN5qsyLC/YLJo8NnEVfucesGsTdoM7Zw=";
  dontNpmBuild = true;

  meta = {
    description = "The Cloudflare CLI";
    homepage = "https://github.com/cloudflare/cf";
    license = with lib.licenses; [
      asl20
      mit
    ];
    mainProgram = "cf";
  };
}
