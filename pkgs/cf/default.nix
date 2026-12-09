{
  lib,
  buildNpmPackage,
  fetchurl,
  jq,
  nodejs_24,
}:

let
  version = "1.0.0";
in
buildNpmPackage {
  pname = "cf";
  inherit version;
  nodejs = nodejs_24;

  src = fetchurl {
    url = "https://registry.npmjs.org/cf/-/cf-${version}.tgz";
    hash = "sha512-sTyJsNgozO6yHI7l5U1pNdshUXbiHB/bsY7RgPp2Nxx5d3tAkKkyV25+Ql5bXIRw30y5ucX1UY+Sy5qCihmyFg=";
  };
  sourceRoot = "package";

  # The npm tarball ships no lockfile (update.sh generates this one) and
  # lists devDependencies with unresolvable peers; the lock omits them.
  postPatch = ''
    ${lib.getExe jq} 'del(.devDependencies, .scripts)' package.json > package.json.new
    mv package.json.new package.json
    cp ${./package-lock.json} package-lock.json
  '';

  npmDepsHash = "sha256-JOX1rnQ0VhuiAgFOjFm1SDCHUuYrMeKCiUhl+/5fzkg=";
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
