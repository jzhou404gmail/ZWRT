#!/usr/bin/env python3
"""Personal-information guard for ZWRT.

Two layers, one script:

  scripts/check-personal-info.py --staged   # staged files (pre-commit)
  scripts/check-personal-info.py --all      # tracked tree (pre-push + CI)

Policy
------
* `.personal-denylist` (exact local secrets: accounts, MACs, IP prefixes, home
  paths) is matched against every tracked/staged text file.
* MAC addresses and public IPv4 addresses are matched in *authored* content
  (target/linux/zte, package/zte, package/fxfall, scripts, .github, docs, root
  files) with code/doc extensions.  Upstream vendored patches, CIDR lists and
  vendor READMEs are out of scope: they are not ours to redact and only produce
  false positives.
* Credential literals, home-directory paths and e-mail addresses are only
  checked in documentation (docs/ and README.md).

`--staged` additionally widens the MAC/IP check to every staged file, so a
secret added outside the usual trees is still caught before it is committed.

Install the hooks with:
  git config core.hooksPath .githooks
"""
import argparse
import pathlib
import re
import subprocess
import sys

MAC_RE = re.compile(
    r"(?<![0-9A-Fa-f:])(?:[0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}(?![0-9A-Fa-f:])")
MAC_ALLOW = re.compile(
    r"(00:11:22:33:44:55|02:00:00:00:00:00|00:00:00:00:00:00|"
    r"aa:bb:cc:dd:ee:ff|ff:ff:ff:ff:ff:ff|01:aa:bb:cc:dd:ee:ff|"
    r"01:80:c2:00:00:02|01:80:c2:00:00:0e|01:00:5e|"
    r"43:54:43:49:50:54)", re.I)
IP_RE = re.compile(r"\b(?:\d{1,3}\.){3}\d{1,3}\b")
# Anchored: always evaluated against a single matched IPv4 literal.
IP_ALLOW = re.compile(
    r"^(?:10\.|192\.168\.|172\.(?:1[6-9]|2\d|3[01])\.|127\.|0\.|"
    r"255\.255\.|223\.5\.5\.5|8\.8\.8\.8|8\.8\.4\.4|1\.1\.1\.1|"
    r"114\.114\.114\.114|119\.29\.29\.29|"
    r"202\.106\.46\.151|202\.106\.195\.68|1\.37\.1\.2|7\.6\.7\.3|"
    r"1\.7\.12\.2|1\.2\.3\.4|11\.2\.9\.2|57\.3\.2\.1|"
    # Gecoos AC/AP vendor-documented fixed addresses (AC 6.7.8.0/24, AP 6.6.6.6)
    r"6\.7\.8\.\d{1,3}|6\.6\.6\.6|"
    # ASN.1 object identifiers quoted in the lucky2lumen.py comments
    # (commonName 2.5.4.3, subjectAltName 2.5.29.17), not IPv4 addresses
    r"2\.5\.4\.3|2\.5\.29\.17|"
    # special-use / documentation ranges, never a subscriber address
    r"169\.254\.|17\.0\.0\.0|198\.1[89]\.|22[4-9]\.|23[0-9]\.|"
    r"100\.(?:6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.|"
    r"203\.0\.113\.|198\.51\.100\.)")
CRED_RE = re.compile(
    r"(?i)(password|passwd|psk|secret|token|api[_-]?key)\s*[=:]\s*"
    r"['\"]?[A-Za-z0-9]")
CRED_ALLOW = re.compile(r"(?i)(your_|changeme|example|placeholder|\*\*\*|<)")
HOME_RE = re.compile(r"/(?:persistent/)?home/[A-Za-z0-9._-]+|/Users/[A-Za-z0-9._-]+")
HOME_ALLOW = re.compile(r"/(?:home|Users)/(?:user|example|openwrt)")
EMAIL_RE = re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}")
EMAIL_ALLOW = re.compile(
    r"(?i)(dev@openwrt\.org|@openwrt\.org|example\.com|"
    r"users\.noreply\.github\.com)")

DOC_EXT = (".md", ".markdown", ".rst")
CODE_EXT = DOC_EXT + (
    ".c", ".h", ".dts", ".dtsi", ".js", ".css", ".sh", ".mk", ".in",
    ".conf", ".json", ".yml", ".yaml", ".py", ".html", ".service", ".init",
    ".pl", ".pm")
TEXT_EXT = CODE_EXT + (".txt", ".patch", ".diff", ".log", ".service")

# Content this fork is responsible for.  Everything else is upstream verbatim.
OWNED_PREFIXES = (
    "target/linux/zte/", "package/zte/", "package/fxfall/", "scripts/",
    ".github/", ".githooks/", "files/", "docs/", "config/", "include/",
    "toolchain/",
)
OWNED_ROOT = (
    "README.md", ".gitignore", ".gitattributes", "Makefile", "BSDmakefile",
    "rules.mk", "Config.in", "feeds.conf.default", "COPYING",
)
MAX_SCAN_BYTES = 512 * 1024


def is_doc(path):
    s = str(path)
    return s.startswith("docs/") or s == "README.md"


def is_text(path):
    return str(path).lower().endswith(TEXT_EXT)


def is_code(path):
    return str(path).lower().endswith(CODE_EXT)


def owned(path):
    s = str(path)
    return s.startswith(OWNED_PREFIXES) or s in OWNED_ROOT


def files_from_git(staged):
    if staged:
        out = subprocess.check_output(
            ["git", "diff", "--cached", "--name-only", "--diff-filter=ACM"],
            text=True)
    else:
        out = subprocess.check_output(["git", "ls-files"], text=True)
    return [f for f in out.splitlines() if f]


def read_text(path):
    try:
        data = pathlib.Path(path).read_bytes()
    except OSError:
        return None
    if b"\0" in data[:4096] or len(data) > MAX_SCAN_BYTES:
        return None
    return data.decode("utf-8", "replace")


def scan_line(path, lineno, line, findings, mac_ip, full):
    if mac_ip:
        for m in MAC_RE.finditer(line):
            if not MAC_ALLOW.search(m.group(0)):
                findings.append((path, lineno, "mac"))
                break
        for m in IP_RE.finditer(line):
            if not IP_ALLOW.match(m.group(0)):
                findings.append((path, lineno, "public-ip"))
                break
    if not full:
        return
    if CRED_RE.search(line) and not CRED_ALLOW.search(line):
        findings.append((path, lineno, "credential"))
    if HOME_RE.search(line) and not HOME_ALLOW.search(line):
        findings.append((path, lineno, "home-path"))
    for m in EMAIL_RE.finditer(line):
        if not EMAIL_ALLOW.search(m.group(0)):
            findings.append((path, lineno, "email"))
            break


def denylist_scan(files, findings):
    dl = pathlib.Path(".personal-denylist")
    if not dl.is_file():
        return
    pats = [ln.strip() for ln in dl.read_text(errors="replace").splitlines()
            if ln.strip() and not ln.startswith("#")]
    for path in files:
        text = read_text(path)
        if text is None:
            continue
        for lineno, line in enumerate(text.splitlines(), 1):
            if any(p in line for p in pats):
                findings.append((path, lineno, "denylist"))
                break


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--staged", action="store_true")
    ap.add_argument("--all", action="store_true")
    args = ap.parse_args()
    files = files_from_git(args.staged)
    findings = []
    for path in files:
        if not is_text(path):
            continue
        text = read_text(path)
        if text is None:
            continue
        mac_ip = is_code(path) and (args.staged or owned(path))
        full = is_doc(path)
        if not mac_ip and not full:
            continue
        for lineno, line in enumerate(text.splitlines(), 1):
            scan_line(path, lineno, line, findings, mac_ip, full)
    denylist_scan(files, findings)

    seen = set()
    unique = [f for f in findings if not (f in seen or seen.add(f))]
    if unique:
        print("personal-info guard: findings (fix before commit/push):")
        for path, lineno, kind in unique[:100]:
            print(f"  {path}:{lineno}: {kind}")
        if len(unique) > 100:
            print(f"  ... and {len(unique) - 100} more")
        return 1
    print("personal-info guard: clean")
    return 0


if __name__ == "__main__":
    sys.exit(main())
