import json
import os
import re
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

PACKAGE = Path(__file__).resolve().parents[1] / "pkgs/funes"
DIGEST = "a" * 64


class FunesUpdateTests(unittest.TestCase):
    def run_update(self, tag, digest, *args, endpoint="latest"):
        release = {
            "tag_name": tag,
            "draft": False,
            "prerelease": False,
            "assets": [{"name": "funes-arm64-apple-darwin", "digest": digest}],
        }
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            for name in ("update.sh", "default.nix"):
                shutil.copyfile(PACKAGE / name, root / name)
            gh = root / "gh"
            gh.write_text('''#!/bin/sh
test "$*" = "api repos/huggingface/funes/releases/$ENDPOINT" || exit 1
printf '%s\\n' "$RELEASE"
''')
            gh.chmod(0o755)
            result = subprocess.run(
                ["bash", str(root / "update.sh"), *args],
                env={
                    **os.environ,
                    "PATH": f"{root}:{os.environ['PATH']}",
                    "RELEASE": json.dumps(release),
                    "ENDPOINT": endpoint,
                },
                capture_output=True,
                text=True,
            )
            return result, (root / "default.nix").read_text()

    def test_pins_published_release_digest(self):
        for args, endpoint in [((), "latest"), (("v999.0.0",), "tags/v999.0.0")]:
            with self.subTest(endpoint=endpoint):
                result, package = self.run_update("v999.0.0", f"sha256:{DIGEST}", *args, endpoint=endpoint)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertIn('version = "999.0.0";', package)
                self.assertIn(f'sha256 = "{DIGEST}";', package)

    def test_automatic_update_rejects_bad_or_republished_digest(self):
        before = (PACKAGE / "default.nix").read_text()
        version = re.search(r'^  version = "([^"]+)";', before, re.MULTILINE)[1]
        for tag, digest in [("v999.0.0", None), (f"v{version}", f"sha256:{DIGEST}")]:
            with self.subTest(tag=tag):
                result, package = self.run_update(tag, digest)
                self.assertNotEqual(result.returncode, 0)
                self.assertEqual(package, before)
