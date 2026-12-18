import json
import sys
from urllib.parse import urlsplit

report_path, expected_host, scanner_exit = sys.argv[1:]
scanner_exit = int(scanner_exit)

if scanner_exit not in (0, 2):
    print("BLOCK: Scanner failure or failed rule")
    sys.exit(1)

with open("security/dast-policy.json") as f:
    policy = json.load(f)

with open(report_path) as f:
    report = json.load(f)

sites = report.get("site")

if not isinstance(sites, list) or not sites:
    sys.exit("ERROR: Missing scanned sites")

reviewed = policy["reviewed_informational"]
blocked = []
count = 0

for site in sites:
    hostname = urlsplit(site["@name"]).hostname

    if hostname != expected_host:
        sys.exit("ERROR: Unexpected scan target")

    alerts = site["alerts"]

    if not isinstance(alerts, list):
        sys.exit("ERROR: Invalid alerts structure")

    for alert in alerts:
        count += 1
        risk = int(alert["riskcode"])
        rule = str(alert["pluginid"])
        name = alert["alert"]

        if risk != 0 or rule not in reviewed:
            blocked.append(name)
            print("BLOCK:", rule, name)
        else:
            print("REVIEWED INFO:", rule, name)
            print("Reason:", reviewed[rule])

print("Total alert entries:", count)
print("Blocking alerts:", len(blocked))

if blocked:
    sys.exit(42)

if scanner_exit == 2 and count == 0:
    sys.exit("ERROR: Unexplained scanner warning")

print("DAST POLICY GATE: PASS")
