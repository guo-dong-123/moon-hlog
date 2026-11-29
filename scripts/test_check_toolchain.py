import unittest
from check_toolchain import supported


class CheckToolchainTests(unittest.TestCase):
    def test_supported(self):
        for output in ("v0.10.14+7d59c7ec9", "moonc 0.10.14", "v0.11.0", "1.0.0"):
            with self.subTest(output=output):
                self.assertTrue(supported(output))

    def test_old(self):
        for output in ("v0.10.11+6ff76a5f9", "v0.10.13", "0.9.99"):
            with self.subTest(output=output):
                self.assertFalse(supported(output))

    def test_unknown_and_preview(self):
        for output in ("", "unknown", "v0.10.14-rc1", "v1.0.0-nightly"):
            with self.subTest(output=output):
                self.assertFalse(supported(output))
