#!/usr/bin/env python3
"""Install the official Murmur release through ADB using Python's standard library."""

from __future__ import annotations

import argparse
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.error
import urllib.parse
import urllib.request


REPOSITORY = "garnajee/murmur"
PACKAGE = "dev.murmur.ai"
RELEASE_PREFIX = f"https://github.com/{REPOSITORY}/releases/download/"
PLATFORM_TOOLS = "https://developer.android.com/tools/releases/platform-tools"


class InstallError(Exception):
    """An actionable installation failure."""


def find_adb(explicit: str | None) -> str:
    if explicit:
        candidate = shutil.which(explicit)
        if candidate:
            return candidate
        path = Path(explicit).expanduser()
        if path.is_file() and os.access(path, os.X_OK):
            return str(path.resolve())
        raise InstallError(f"ADB introuvable ou non exécutable : {explicit}")

    executable = "adb.exe" if os.name == "nt" else "adb"
    found = shutil.which(executable)
    if found:
        return found
    roots = [
        os.environ.get("ANDROID_HOME"),
        os.environ.get("ANDROID_SDK_ROOT"),
        str(Path.home() / "Library/Android/sdk"),
        str(Path.home() / "Android/Sdk"),
    ]
    if os.environ.get("LOCALAPPDATA"):
        roots.append(str(Path(os.environ["LOCALAPPDATA"]) / "Android/Sdk"))
    for root in filter(None, roots):
        candidate = Path(root) / "platform-tools" / executable
        if candidate.is_file() and os.access(candidate, os.X_OK):
            return str(candidate)
    raise InstallError(
        f"ADB introuvable. Installez les Platform-Tools : {PLATFORM_TOOLS}\n"
        "Puis ajoutez platform-tools au PATH ou utilisez --adb CHEMIN."
    )


def select_device(adb: str, serial: str | None) -> str:
    result = subprocess.run(
        [adb, "devices", "-l"], capture_output=True, text=True, timeout=30,
    )
    if result.returncode:
        raise InstallError(f"ADB ne peut pas lister les appareils :\n{result.stderr}")
    devices = {}
    for line in result.stdout.splitlines():
        fields = line.split()
        if len(fields) >= 2 and not line.startswith(("List of devices", "*")):
            devices[fields[0]] = fields[1]
    if not devices:
        raise InstallError(
            "Aucun téléphone détecté. Branchez un câble USB de données, activez "
            "le débogage USB et déverrouillez le téléphone."
        )
    if serial is None:
        if len(devices) != 1:
            listing = "\n".join(f"  {name}: {state}" for name, state in devices.items())
            raise InstallError(
                f"Plusieurs appareils détectés :\n{listing}\n"
                "Choisissez le téléphone avec --serial SERIAL."
            )
        serial = next(iter(devices))
    state = devices.get(serial)
    if state == "unauthorized":
        raise InstallError(
            f"{serial} : déverrouillez le téléphone et acceptez "
            "« Autoriser le débogage USB », puis relancez le script."
        )
    if state != "device":
        raise InstallError(
            f"{serial} : appareil absent ou indisponible ({state or 'absent'}). "
            "Vérifiez le câble et le débogage USB."
        )
    return serial


def request(url: str, method: str = "GET"):
    return urllib.request.urlopen(
        urllib.request.Request(
            url, headers={"User-Agent": "Murmur-ADB-Installer"}, method=method,
        ),
        timeout=60,
    )


def release_assets(version: str | None) -> tuple[str, dict, dict]:
    if version:
        tag = version if version.startswith("v") else f"v{version}"
    else:
        # Pin both downloads to one release without the anonymous API rate limit.
        with request(f"https://github.com/{REPOSITORY}/releases/latest", "HEAD") as response:
            location = response.geturl()
        prefix = f"https://github.com/{REPOSITORY}/releases/tag/"
        if not location.startswith(prefix):
            raise InstallError("GitHub n’a pas redirigé vers une release officielle.")
        tag = urllib.parse.unquote(location[len(prefix):])
    match = re.fullmatch(r"v(\d+)\.(\d+)\.(\d+)(?:[-+][A-Za-z0-9.-]+)?", tag)
    if not match:
        raise InstallError(f"Nom de version invalide : {tag}")
    if tuple(map(int, match.groups())) < (0, 4, 1):
        raise InstallError(
            "Ce script installe dev.murmur.ai à partir de la version 0.4.1. "
            "Les versions antérieures utilisent une autre identité Android."
        )
    base = RELEASE_PREFIX + urllib.parse.quote(tag, safe="") + "/"
    apk = {"browser_download_url": base + "Murmur.apk"}
    checksum = {"browser_download_url": base + "Murmur.apk.sha256"}
    with request(apk["browser_download_url"], "HEAD") as response:
        length = response.headers.get("Content-Length", "")
    apk["size"] = int(length) if length.isdigit() else None
    return tag, apk, checksum


def download_apk(apk_asset: dict, checksum_asset: dict, destination: Path) -> None:
    with request(checksum_asset["browser_download_url"]) as response:
        try:
            checksum = response.read(4096).decode("ascii")
        except UnicodeDecodeError as error:
            raise InstallError("Le fichier SHA-256 officiel n’est pas un texte valide.") from error
    hashes = [
        match.group(1).lower()
        for line in checksum.splitlines()
        if (match := re.fullmatch(r"([a-fA-F0-9]{64})\s+\*?Murmur\.apk", line.strip()))
    ]
    if len(hashes) != 1:
        raise InstallError("Le fichier SHA-256 officiel est invalide ou ambigu.")
    expected_hash = hashes[0]
    expected_size = apk_asset.get("size")
    size_label = f" ({expected_size / 1_000_000:.1f} Mo)" if expected_size else ""
    print(f"Téléchargement de Murmur.apk{size_label}…")
    digest = hashlib.sha256()
    total = 0
    with request(apk_asset["browser_download_url"]) as response, destination.open("wb") as target:
        while chunk := response.read(1024 * 1024):
            total += len(chunk)
            if expected_size is not None and total > expected_size:
                raise InstallError("L’APK dépasse la taille annoncée par GitHub.")
            target.write(chunk)
            digest.update(chunk)
            if sys.stdout.isatty() and expected_size:
                print(f"\rTéléchargement : {total * 100 // expected_size}%", end="", flush=True)
    if sys.stdout.isatty():
        print()
    if (expected_size is not None and total != expected_size) or digest.hexdigest() != expected_hash:
        raise InstallError("Taille ou SHA-256 incorrect : installation annulée.")
    print(f"SHA-256 vérifié : {expected_hash}")


def install(adb: str, serial: str, apk: Path) -> None:
    print(f"Installation sur {serial}… Gardez le téléphone déverrouillé.")
    result = subprocess.run(
        [adb, "-s", serial, "install", "-r", str(apk)],
        capture_output=True, text=True, timeout=300,
    )
    output = "\n".join((result.stdout, result.stderr)).strip()
    if result.returncode or "Success" not in result.stdout.splitlines():
        advice = "Consultez le message du téléphone et le dépannage dans README.md."
        if "INSTALL_FAILED_UPDATE_INCOMPATIBLE" in output:
            advice = (
                "La signature diffère de l’application installée. Gardez vos données ; "
                "aucune désinstallation automatique ne sera effectuée."
            )
        elif "INSTALL_FAILED_VERSION_DOWNGRADE" in output:
            advice = "Une version plus récente est installée. Aucune rétrogradation ne sera forcée."
        raise InstallError(f"Échec de l’installation :\n{output}\n{advice}")
    print("Murmur est installé. Les données d’une mise à jour compatible sont conservées.")


def run(args: argparse.Namespace) -> None:
    adb = find_adb(args.adb)
    serial = select_device(adb, args.serial)
    tag, apk_asset, checksum_asset = release_assets(args.version)
    print(f"Release officielle : {tag} — appareil : {serial}")
    with tempfile.TemporaryDirectory(prefix="murmur-install-") as temporary:
        apk = Path(temporary) / "Murmur.apk"
        download_apk(apk_asset, checksum_asset, apk)
        install(adb, serial, apk)
    print("Fichiers temporaires supprimés.")
    if not args.no_launch:
        command = [adb, "-s", serial, "shell", "am", "start"]
        if args.open_settings:
            command += ["-a", "android.settings.APPLICATION_DETAILS_SETTINGS", "-d", f"package:{PACKAGE}"]
        else:
            command += ["-n", f"{PACKAGE}/.MainActivity"]
        try:
            result = subprocess.run(command, capture_output=True, text=True, timeout=30)
            if result.returncode or "Error" in result.stdout + result.stderr:
                print("Ouvrez Murmur ou sa fiche dans les paramètres manuellement.", file=sys.stderr)
        except (OSError, subprocess.TimeoutExpired):
            print("Ouvrez Murmur ou sa fiche dans les paramètres manuellement.", file=sys.stderr)
    print(
        "Terminez la configuration sur le téléphone : paramètres restreints si demandés, "
        "service Murmur dans Accessibilité, microphone et affichage de la bulle.\n"
        "Le « Raccourci vers Murmur » reste facultatif. Voir le guide dans README.md."
    )


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--adb", help="Chemin de adb / adb.exe si absent du PATH et du SDK habituel")
    parser.add_argument("--serial", "-s", help="Numéro de série du téléphone (adb devices -l)")
    parser.add_argument("--version", help="Version officielle à installer, par exemple v0.4.1 (défaut : dernière release)")
    launch = parser.add_mutually_exclusive_group()
    launch.add_argument("--no-launch", action="store_true", help="Installer sans ouvrir l’application")
    launch.add_argument("--open-settings", action="store_true", help="Ouvrir la fiche Murmur pour autoriser les paramètres restreints")
    args = parser.parse_args(argv)
    try:
        run(args)
    except (InstallError, OSError, urllib.error.URLError, subprocess.TimeoutExpired) as error:
        print(f"Erreur : {error}", file=sys.stderr)
        return 1
    except KeyboardInterrupt:
        print("\nInstallation interrompue ; fichiers temporaires supprimés.", file=sys.stderr)
        return 130
    return 0


if __name__ == "__main__":
    sys.exit(main())
