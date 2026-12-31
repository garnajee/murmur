"""Installer regressions: device targeting, trusted downloads and failure cleanup."""

import contextlib
import hashlib
import importlib.util
import io
from pathlib import Path
import subprocess
import unittest
from unittest import mock


SPEC = importlib.util.spec_from_file_location(
    "murmur_installer", Path(__file__).parents[1] / "install-adb.py",
)
installer = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(installer)


class InstallerTest(unittest.TestCase):
    def setUp(self):
        self.payload = b"test release payload"
        self.sha256 = hashlib.sha256(self.payload).hexdigest()
        self.base = installer.RELEASE_PREFIX + "v0.4.1/"
        self.size = str(len(self.payload))
        self.latest_url = f"https://github.com/{installer.REPOSITORY}/releases/tag/v0.4.1"
        self.checksum = f"{self.sha256}  Murmur.apk\n".encode()
        self.asset_missing = False
        self.devices = "List of devices attached\nS21 device model:Galaxy_S21\n"
        self.calls = []
        self.urls = []
        self.downloaded_apk = None
        self.install_error = None
        self.output = io.StringIO()
        self.errors = io.StringIO()

    def fetch(self, request, timeout):
        self.urls.append(request.full_url)
        if request.full_url.endswith("/releases/latest"):
            response = io.BytesIO()
            response.geturl = lambda: self.latest_url
            self.assertEqual(request.get_method(), "HEAD")
            return response
        if request.full_url == self.base + "Murmur.apk.sha256":
            return io.BytesIO(self.checksum)
        if request.full_url == self.base + "Murmur.apk":
            if self.asset_missing:
                raise installer.urllib.error.HTTPError(request.full_url, 404, "Not Found", {}, None)
            if request.get_method() == "HEAD":
                response = io.BytesIO()
                response.headers = {"Content-Length": self.size}
                return response
            return io.BytesIO(self.payload)
        self.fail(f"Unexpected network request: {request.full_url}")

    def process(self, command, **kwargs):
        self.calls.append(command)
        if command[1:] == ["devices", "-l"]:
            return subprocess.CompletedProcess(command, 0, self.devices, "")
        if "install" in command:
            self.downloaded_apk = Path(command[-1])
            self.assertTrue(self.downloaded_apk.is_file())
            if self.install_error:
                return subprocess.CompletedProcess(command, 1, self.install_error, "")
            return subprocess.CompletedProcess(command, 0, "Performing Streamed Install\nSuccess\n", "")
        return subprocess.CompletedProcess(command, 0, "Starting: Intent {}\n", "")

    def execute(self, *args):
        with (
            mock.patch.object(installer, "find_adb", return_value="adb"),
            mock.patch.object(installer.subprocess, "run", side_effect=self.process),
            mock.patch.object(installer.urllib.request, "urlopen", side_effect=self.fetch),
            contextlib.redirect_stdout(self.output),
            contextlib.redirect_stderr(self.errors),
        ):
            return installer.main(list(args))

    def installs(self):
        return [command for command in self.calls if "install" in command]

    def test_verified_release_installs_on_selected_phone_and_cleans_temporary_apk(self):
        self.assertEqual(self.execute(), 0)
        self.assertEqual(self.installs()[0][1:5], ["-s", "S21", "install", "-r"])
        self.assertFalse(self.downloaded_apk.parent.exists())
        self.assertIn("dev.murmur.ai/.MainActivity", self.calls[-1])
        self.assertTrue(self.urls[0].endswith("/releases/latest"))
        self.assertFalse(any("api.github.com" in url for url in self.urls))

    def test_no_phone_fails_before_network_or_installation(self):
        self.devices = "List of devices attached\n\n"
        self.assertEqual(self.execute(), 1)
        self.assertIn("Aucun téléphone", self.errors.getvalue())
        self.assertEqual(self.urls, [])
        self.assertEqual(self.installs(), [])

    def test_unauthorized_phone_requests_confirmation_before_downloading(self):
        self.devices = "List of devices attached\nS21 unauthorized\n"
        self.assertEqual(self.execute(), 1)
        self.assertIn("acceptez", self.errors.getvalue())
        self.assertEqual(self.urls, [])

    def test_multiple_phones_require_explicit_selection(self):
        self.devices += "S25 device model:Galaxy_S25\n"
        self.assertEqual(self.execute(), 1)
        self.assertIn("--serial", self.errors.getvalue())
        self.assertEqual(self.urls, [])

    def test_serial_selects_correct_phone_and_settings_open_for_same_phone(self):
        self.devices += "S25 device model:Galaxy_S25\n"
        self.assertEqual(self.execute("--serial", "S25", "--open-settings"), 0)
        self.assertEqual(self.installs()[0][1:3], ["-s", "S25"])
        self.assertEqual(self.calls[-1][1:3], ["-s", "S25"])
        self.assertIn("android.settings.APPLICATION_DETAILS_SETTINGS", self.calls[-1])
        self.assertIn("package:dev.murmur.ai", self.calls[-1])

    def test_modified_download_is_never_installed_and_is_cleaned(self):
        self.payload = b"different bytes same length"
        self.size = str(len(self.payload))
        created = []
        original_temporary = installer.tempfile.TemporaryDirectory

        def temporary(*args, **kwargs):
            directory = original_temporary(*args, **kwargs)
            created.append(Path(directory.name))
            return directory

        with mock.patch.object(installer.tempfile, "TemporaryDirectory", side_effect=temporary):
            self.assertEqual(self.execute(), 1)
        self.assertEqual(len(created), 1)
        self.assertFalse(created[0].exists())
        self.assertIn("SHA-256 incorrect", self.errors.getvalue())
        self.assertEqual(self.installs(), [])

    def test_truncated_download_is_never_installed(self):
        self.size = str(int(self.size) + 1)
        self.assertEqual(self.execute(), 1)
        self.assertIn("Taille ou SHA-256 incorrect", self.errors.getvalue())
        self.assertEqual(self.installs(), [])

    def test_failed_install_keeps_data_and_never_forces_a_downgrade(self):
        self.install_error = "Failure [INSTALL_FAILED_VERSION_DOWNGRADE]"
        self.assertEqual(self.execute(), 1)
        self.assertIn("rétrogradation", self.errors.getvalue())
        self.assertEqual(self.installs()[0][1:5], ["-s", "S21", "install", "-r"])
        self.assertNotIn("-d", self.installs()[0])
        self.assertFalse(self.downloaded_apk.parent.exists())

    def test_ambiguous_checksums_are_never_installed(self):
        self.checksum += f"{'0' * 64}  Murmur.apk\n".encode()
        self.assertEqual(self.execute(), 1)
        self.assertIn("ambigu", self.errors.getvalue())
        self.assertEqual(self.installs(), [])

    def test_foreign_download_source_is_rejected(self):
        self.latest_url = "https://example.com/releases/tag/v0.4.1"
        self.assertEqual(self.execute(), 1)
        self.assertIn("release officielle", self.errors.getvalue())
        self.assertEqual(len(self.urls), 1)
        self.assertEqual(self.installs(), [])

    def test_missing_release_asset_is_rejected(self):
        self.asset_missing = True
        self.assertEqual(self.execute(), 1)
        self.assertEqual(len(self.urls), 2)
        self.assertEqual(self.installs(), [])

    def test_signature_conflict_never_uninstalls_existing_app_and_cleans_apk(self):
        self.install_error = "Failure [INSTALL_FAILED_UPDATE_INCOMPATIBLE]"
        self.assertEqual(self.execute(), 1)
        self.assertIn("signature diffère", self.errors.getvalue())
        self.assertFalse(self.downloaded_apk.parent.exists())
        self.assertFalse(any("uninstall" in command for command in self.calls))

    def test_no_launch_and_explicit_version(self):
        self.assertEqual(self.execute("--version", "0.4.1", "--no-launch"), 0)
        self.assertEqual(self.urls[0], self.base + "Murmur.apk")
        self.assertFalse(any("shell" in command for command in self.calls))

    def test_legacy_package_is_rejected_without_downloading(self):
        self.assertEqual(self.execute("--version", "0.4.0"), 1)
        self.assertIn("autre identité Android", self.errors.getvalue())
        self.assertEqual(self.urls, [])
        self.assertEqual(self.installs(), [])

    def test_checksum_is_still_required_when_server_omits_content_length(self):
        self.size = ""
        self.assertEqual(self.execute("--no-launch"), 0)
        self.assertEqual(len(self.installs()), 1)
        self.assertFalse(self.downloaded_apk.parent.exists())


if __name__ == "__main__":
    unittest.main()
