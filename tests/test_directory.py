import importlib.util
import json
from pathlib import Path
import subprocess
import tempfile
import tracemalloc
import unittest
from unittest.mock import patch

SPEC = importlib.util.spec_from_file_location("directory", Path(__file__).parents[1] / "list-directory.py")
directory = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(directory)


class DirectoryTests(unittest.TestCase):
    def test_sorted_pages_forward_backward_and_filter(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "Z Folder").mkdir()
            (root / "a Folder").mkdir()
            (root / ".hidden").touch()
            for i in range(300):
                (root / f"row-{i:03}.txt").touch()
            page = directory.read_page(root)
            self.assertEqual([x["name"] for x in page["entries"][:2]], ["a Folder", "Z Folder"])
            self.assertEqual(len(page["entries"]), 128)
            self.assertFalse(page["hasPrevious"])
            self.assertTrue(page["hasNext"])
            second = directory.read_page(root, cursor=page["last"])
            back = directory.read_page(root, cursor=second["first"], direction="previous")
            self.assertEqual(back["entries"], page["entries"])
            third = directory.read_page(root, cursor=second["last"])
            self.assertFalse(third["hasNext"])
            names = [x["name"] for p in [page, second, third] for x in p["entries"]]
            self.assertEqual(len(names), 302)
            self.assertEqual(len(set(names)), 302)
            filtered = directory.read_page(root, "FOLDER")
            self.assertEqual(len(filtered["entries"]), 2)

    def test_empty_missing_and_literal_paths(self):
        with tempfile.TemporaryDirectory(prefix="columns # ") as folder:
            root = Path(folder)
            self.assertEqual(directory.read_page(root)["entries"], [])
            (root / "á # <b>literal.txt").touch()
            result = subprocess.run(["python3", str(SPEC.origin), "--directory", str(root)],
                                    check=True, capture_output=True, text=True)
            self.assertEqual(json.loads(result.stdout)["entries"][0]["name"], "á # <b>literal.txt")
            result = subprocess.run(["python3", str(SPEC.origin), "--directory", str(root / "missing")],
                                    check=True, capture_output=True, text=True)
            self.assertEqual(json.loads(result.stdout)["error"], "read-failed")

    def test_heap_stays_bounded_for_large_directory(self):
        class Entry:
            def __init__(self, number): self.name = f"row-{number:06}.txt"
            def is_dir(self): return False
            def is_file(self): return True

        class Scan:
            def __enter__(self): return (Entry(n) for n in range(99999, -1, -1))
            def __exit__(self, *args): pass

        with patch.object(directory.os, "scandir", return_value=Scan()):
            tracemalloc.start()
            page = directory.read_page("/not-read")
            _, peak = tracemalloc.get_traced_memory()
            tracemalloc.stop()
        self.assertEqual(len(page["entries"]), 128)
        self.assertEqual(page["entries"][0]["name"], "row-000000.txt")
        self.assertLess(peak, 1024 * 1024)


if __name__ == "__main__":
    unittest.main()
