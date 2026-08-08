#!/usr/bin/env python3
"""Build the Wi-Fi Checker's vendor advisories from public feeds.

    python3 tools/build_wifi_dataset.py            # write assets/wifi/vulns.json
    python3 tools/build_wifi_dataset.py --dry-run  # print a summary, change nothing

Sources (both free, keyless, no rate limit):

  * CISA KEV  https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json
    Vulnerabilities CISA has confirmed are *actively exploited in the wild* —
    a far higher bar than "a CVE exists", which is what makes it usable as a
    signal rather than noise.
  * IEEE OUI  https://standards-oui.ieee.org/oui/oui.csv
    The authoritative MAC-prefix -> organisation registry.

WHAT THIS DELIBERATELY DOES NOT DO
----------------------------------
It does not emit per-CVE rules. KEV entries are pinned to specific models and
firmware ("TP-Link TL-WR841N, httpd on port 80"), and the app can only ever
learn an OUI — the vendor's radio prefix. It cannot read the model, and it
cannot read the firmware version. Joining OUI -> CVE would therefore tell every
TP-Link owner they have a vulnerability affecting one model on one firmware
range: a false-positive generator, and exactly what docs/sub-apps/
WIFI_SECURITY_CHECKER.md section 6 forbids.

What it emits instead is one *aggregate advisory per vendor*: "this vendor's
routers have had N actively-exploited vulnerabilities, most recently <year> —
check your model and update firmware." That claim is true, useful, and makes no
assertion about the specific device in front of the user.

Severity is capped at `medium` to match VendorIssue.maxSeverity in
lib/subapps/wifi/data/vulnerability_dataset.dart, so vendor findings can never
on their own drive an "Unsafe" verdict.

HUMAN REVIEW IS PART OF THE PIPELINE
------------------------------------
Run this, read the diff, then upload. The generated copy is written to be fair,
but "your router's vendor has a bad track record" is a claim about a real
company and deserves a human read before it ships. KEV's own `requiredAction`
text is federal compliance boilerplate ("follow applicable BOD 22-01 guidance")
and is intentionally not reused as user-facing advice.

The `protocols` and `services` sections are hand-maintained and are preserved
untouched — they are protocol facts (WEP is broken, telnet is plaintext), not
feed-derived, and nothing upstream improves on them.
"""

from __future__ import annotations

import argparse
import csv
import io
import json
import sys
import urllib.request
from collections import defaultdict
from datetime import date, datetime
from pathlib import Path

KEV_URL = "https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json"
OUI_URL = "https://standards-oui.ieee.org/oui/oui.csv"

REPO_ROOT = Path(__file__).resolve().parent.parent
DATASET_PATH = REPO_ROOT / "assets" / "wifi" / "vulns.json"

# Vendors whose consumer/SMB gear plausibly sits as someone's Wi-Fi gateway.
# Keyed by the token matched (case-insensitively) against both the KEV
# `vendorProject` field and the IEEE organisation name.
#
# Deliberately excludes enterprise-only and NAS vendors (QNAP, Synology): they
# appear in KEV often, but they are not the access point a phone associates
# with, so an advisory keyed off the AP's OUI would be attributing someone
# else's problem to the router.
ROUTER_VENDORS = {
    "tp-link": "TP-Link",
    "d-link": "D-Link",
    "netgear": "NETGEAR",
    "linksys": "Linksys",
    "belkin": "Belkin",
    "asus": "ASUS",
    "zyxel": "Zyxel",
    "mikrotik": "MikroTik",
    "ubiquiti": "Ubiquiti",
    "tenda": "Tenda",
    "draytek": "DrayTek",
    "arris": "ARRIS",
    "technicolor": "Technicolor",
    "sagemcom": "Sagemcom",
    "huawei": "Huawei",
}

# Cap per vendor. One advisory per vendor is the point; more OUIs than this
# bloats the bundled asset for no added signal, and the most-recently-assigned
# prefixes are the ones on hardware still in the field.
MAX_OUIS_PER_VENDOR = 12

# Minimum actively-exploited CVEs before a vendor earns an advisory. One CVE is
# noise — every vendor has had one. A sustained pattern is the actual signal.
MIN_KEV_HITS = 3


def fetch(url: str, *, timeout: int = 120) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": "the-multitool-wifi-dataset/1.0"})
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return resp.read()


def match_vendor(name: str) -> str | None:
    """Canonical vendor for a free-text organisation/vendor string."""
    lowered = name.lower()
    for token, canonical in ROUTER_VENDORS.items():
        if token in lowered:
            return canonical
    return None


def load_kev() -> tuple[dict[str, list[dict]], str]:
    """Router-vendor KEV entries, grouped by canonical vendor."""
    payload = json.loads(fetch(KEV_URL))
    grouped: dict[str, list[dict]] = defaultdict(list)
    for entry in payload.get("vulnerabilities", []):
        vendor = match_vendor(entry.get("vendorProject", ""))
        if vendor:
            grouped[vendor].append(entry)
    return grouped, payload.get("catalogVersion", "unknown")


def load_ouis() -> dict[str, list[tuple[str, str]]]:
    """Router-vendor OUIs, grouped by canonical vendor as (prefix, org) pairs."""
    text = fetch(OUI_URL).decode("utf-8", errors="replace")
    grouped: dict[str, list[tuple[str, str]]] = defaultdict(list)
    for row in csv.DictReader(io.StringIO(text)):
        org = (row.get("Organization Name") or "").strip()
        assignment = (row.get("Assignment") or "").strip().upper()
        if len(assignment) != 6:
            continue
        vendor = match_vendor(org)
        if vendor:
            colonized = ":".join(assignment[i : i + 2] for i in (0, 2, 4))
            grouped[vendor].append((colonized, org))
    return grouped


def kev_year(entry: dict) -> int:
    try:
        return datetime.strptime(entry["dateAdded"], "%Y-%m-%d").year
    except (KeyError, ValueError):
        return 0


def build_vendor_rules(
    kev: dict[str, list[dict]],
    ouis: dict[str, list[tuple[str, str]]],
) -> list[dict]:
    """One advisory per vendor, replicated across that vendor's OUIs.

    The matcher in vulnerability_dataset.dart keys on a single OUI per rule, so
    a vendor with many prefixes becomes many rules sharing one advisory body.
    """
    rules: list[dict] = []

    for vendor in sorted(kev):
        entries = kev[vendor]
        if len(entries) < MIN_KEV_HITS:
            continue

        prefixes = ouis.get(vendor, [])
        if not prefixes:
            # No OUI to key on: the advisory could never fire, so skip it
            # rather than ship an unreachable rule.
            continue

        latest = max((kev_year(e) for e in entries), default=0)
        ransomware = sum(
            1 for e in entries if e.get("knownRansomwareCampaignUse") == "Known"
        )

        detail = (
            f"{vendor} networking equipment accounts for {len(entries)} "
            f"vulnerabilities in CISA's catalogue of flaws confirmed to be "
            f"actively exploited"
            + (f", the most recent added in {latest}" if latest else "")
            + ". Whether this particular router is affected depends on its "
            "model and firmware version, neither of which can be read from "
            "here — so treat this as a prompt to check, not a diagnosis."
        )
        if ransomware:
            detail += (
                f" {ransomware} of them have been linked to ransomware "
                "campaigns."
            )

        for prefix, _org in sorted(prefixes)[:MAX_OUIS_PER_VENDOR]:
            rules.append(
                {
                    "oui": prefix,
                    "vendor": vendor,
                    "issues": [
                        {
                            # Stable id so a regenerated dataset does not churn
                            # every finding's matched_ids.
                            "id": f"KEV-{vendor.upper().replace(' ', '-')}",
                            "severity": "medium",
                            "title": (
                                f"{vendor} routers have a history of "
                                "actively-exploited flaws"
                            ),
                            "detail": detail,
                            "advice": (
                                "Find your router's model and check the "
                                f"{vendor} support site for a firmware update. "
                                "Also disable WPS and remote administration, "
                                "and change the admin password if it is still "
                                "the factory default."
                            ),
                        }
                    ],
                }
            )

    return rules


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="print what would change without writing the dataset",
    )
    parser.add_argument(
        "--out",
        type=Path,
        default=DATASET_PATH,
        help=f"output path (default: {DATASET_PATH.relative_to(REPO_ROOT)})",
    )
    args = parser.parse_args()

    print("Fetching CISA KEV catalogue…", file=sys.stderr)
    kev, catalog_version = load_kev()
    print(f"  catalog {catalog_version}", file=sys.stderr)

    print("Fetching IEEE OUI registry…", file=sys.stderr)
    ouis = load_ouis()

    existing = json.loads(args.out.read_text(encoding="utf-8"))
    vendors = build_vendor_rules(kev, ouis)

    print(
        f"\n{'VENDOR':<14}{'KEV':>5}{'OUIS':>6}   ADVISORY",
        file=sys.stderr,
    )
    print("-" * 64, file=sys.stderr)
    emitted = {r["vendor"] for r in vendors}
    for vendor in sorted(set(kev) | emitted):
        hits = len(kev.get(vendor, []))
        count = sum(1 for r in vendors if r["vendor"] == vendor)
        status = "yes" if vendor in emitted else (
            "skipped (no OUI)" if hits >= MIN_KEV_HITS else f"skipped (<{MIN_KEV_HITS} KEV)"
        )
        print(f"{vendor:<14}{hits:>5}{count:>6}   {status}", file=sys.stderr)

    updated = dict(existing)
    updated["version"] = date.today().isoformat()
    updated["vendors"] = vendors
    updated["_generated"] = {
        "vendors_from": f"CISA KEV {catalog_version} + IEEE OUI registry",
        "generated_on": date.today().isoformat(),
        "note": (
            "vendors[] is generated by tools/build_wifi_dataset.py; "
            "protocols[] and services[] are hand-maintained protocol facts."
        ),
    }

    total = (
        len(updated["protocols"]) + len(updated["services"]) + len(updated["vendors"])
    )
    print(
        f"\nprotocols {len(updated['protocols'])} · "
        f"services {len(updated['services'])} · "
        f"vendors {len(updated['vendors'])} (was {len(existing.get('vendors', []))}) "
        f"= {total} entries",
        file=sys.stderr,
    )

    if args.dry_run:
        print("\n--dry-run: nothing written.", file=sys.stderr)
        return 0

    args.out.write_text(
        json.dumps(updated, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    print(f"\nWrote {args.out.relative_to(REPO_ROOT)}", file=sys.stderr)
    print("Review the diff before uploading to the wifi-dataset bucket.", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
