{
  lib,
  buildNpmPackage,
  fetchurl,
  jq,
  nodejs_24,
}:

let
  version = "1.2.0";
in
buildNpmPackage {
  pname = "cf";
  inherit version;
  nodejs = nodejs_24;

  src = fetchurl {
    url = "https://registry.npmjs.org/cf/-/cf-${version}.tgz";
    hash = "sha512-9/FlEmSS5seV1udpDOh5kqBEZaHpqfRWFFbIGTB/jVpExG5EkvrMHS8kgzooarF//NBndvDmuZISMM5CFmm3iQ==";
  };
  sourceRoot = "package";

  # The npm tarball ships no lockfile (update.sh generates this one) and
  # lists devDependencies with unresolvable peers; the lock omits them.
  postPatch = ''
    ${lib.getExe jq} 'del(.devDependencies, .scripts)' package.json > package.json.new
    mv package.json.new package.json
    cp ${./package-lock.json} package-lock.json
  '';

  npmDepsHash = "sha256-M88eHJpWG+4Z5pSB5mm+6wLiuCOoVqCwHlx4P+dQZso=";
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
