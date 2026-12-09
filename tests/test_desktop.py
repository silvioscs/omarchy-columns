"""Exercise the real desktop dispatcher without changing user preferences."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
from urllib.parse import unquote, urlparse


@unittest.skipUnless(shutil.which("xdg-open") and shutil.which("xdg-mime"), "xdg-utils required")
class DesktopTests(unittest.TestCase):
    def test_directory_uses_selected_manager_with_both_installed(self):
        with tempfile.TemporaryDirectory(prefix="columns-desktop-") as temporary:
            root = Path(temporary)
            config = root / "config"
            apps = root / "data/applications"
            config.mkdir()
            apps.mkdir(parents=True)
            destination = root / "folder # á ' literal"
            destination.mkdir()
            output = root / "opened.json"
            launcher = root / "record.py"
            launcher.write_text("import json, pathlib, sys\n"
                                "pathlib.Path(sys.argv[1]).write_text(json.dumps(sys.argv[2:]))\n")
            managers = {"folio.desktop": "folio", "org.gnome.Nautilus.desktop": "nautilus"}
            for desktop, name in managers.items():
                (apps / desktop).write_text(
                    "[Desktop Entry]\nType=Application\nName=Test " + name + "\n"
                    f"Exec=/usr/bin/python3 {launcher} {output} {name} %U\n"
                    "Terminal=false\nMimeType=inode/directory;\n")
            env = os.environ.copy()
            env.update(XDG_CONFIG_HOME=str(config), XDG_CONFIG_DIRS=str(root / "empty-config"),
                       XDG_DATA_HOME=str(root / "data"), XDG_DATA_DIRS=str(root / "empty-data"),
                       XDG_CACHE_HOME=str(root / "cache"), XDG_CURRENT_DESKTOP="X-Generic")
            for desktop, name in managers.items():
                with self.subTest(manager=name):
                    (config / "mimeapps.list").write_text("[Default Applications]\n"
                                                         f"inode/directory={desktop}\n")
                    selected = subprocess.check_output(
                        ["xdg-mime", "query", "default", "inode/directory"], env=env, text=True)
                    self.assertEqual(selected.strip(), desktop)
                    subprocess.run(["xdg-open", str(destination)], env=env, check=True,
                                   capture_output=True, text=True, timeout=10)
                    actual = json.loads(output.read_text())
                    self.assertEqual(actual[0], name)
                    self.assertEqual(len(actual), 2)
                    path = unquote(urlparse(actual[1]).path) if actual[1].startswith("file:") else actual[1]
                    self.assertEqual(path, str(destination))
                    output.unlink()


if __name__ == "__main__":
    unittest.main()
