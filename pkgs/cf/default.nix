{
  lib,
  buildNpmPackage,
  fetchurl,
  jq,
  nodejs_24,
}:

let
  version = "1.1.0";
in
buildNpmPackage {
  pname = "cf";
  inherit version;
  nodejs = nodejs_24;

  src = fetchurl {
    url = "https://registry.npmjs.org/cf/-/cf-${version}.tgz";
    hash = "sha512-c271h/ZYq/icFbb2SieCNHlY17VQWrMXHntX8lYyMTvGpL04E6MS29wRGYoq4Jm1VObW/xFMGM18a9Yp+MIgQA==";
  };
  sourceRoot = "package";

  # The npm tarball ships no lockfile (update.sh generates this one) and
  # lists devDependencies with unresolvable peers; the lock omits them.
  postPatch = ''
    ${lib.getExe jq} 'del(.devDependencies, .scripts)' package.json > package.json.new
    mv package.json.new package.json
    cp ${./package-lock.json} package-lock.json
  '';

  npmDepsHash = "sha256-pLWzpHsCBn9rH8DEhdHykf5d8akXqhkIYhpbVTavMzQ=";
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
