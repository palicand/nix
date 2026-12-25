{
  lib,
  buildNpmPackage,
  fetchurl,
  jq,
  nodejs_24,
}:

let
  version = "1.3.0";
in
buildNpmPackage {
  pname = "cf";
  inherit version;
  nodejs = nodejs_24;

  src = fetchurl {
    url = "https://registry.npmjs.org/cf/-/cf-${version}.tgz";
    hash = "sha512-rY1iTrwsIwTEo2nH1JnOWjlU9+qp1Q/i+7RnfCComYIrRAhuDn4Dbjk8unkejfWyfzfZkVRiy9mWmJyTGhTbfg==";
  };
  sourceRoot = "package";

  # The npm tarball ships no lockfile (update.sh generates this one) and
  # lists devDependencies with unresolvable peers; the lock omits them.
  postPatch = ''
    ${lib.getExe jq} 'del(.devDependencies, .scripts)' package.json > package.json.new
    mv package.json.new package.json
    cp ${./package-lock.json} package-lock.json
  '';

  npmDepsHash = "sha256-p5OlWOlU3fx/s6QYoIW4yfWpKZkFm2y9rO4CL6YtGyw=";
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
