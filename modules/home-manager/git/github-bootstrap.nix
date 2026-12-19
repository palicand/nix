{ writeShellApplication }:

# gh and scutil come from the user's PATH so the user's gh auth applies.
writeShellApplication {
  name = "github-bootstrap";
  text = builtins.readFile ./github-bootstrap.sh;
}
