# DAST Security Review

Tool: OWASP ZAP passive baseline scanner.

## Initial assessment

- High-risk alerts: 0
- Medium-risk alerts: 0
- Low-risk alerts: 0
- Informational alerts: 2
- Passed rules: 60
- Warning rules: 2

## Reviewed informational alerts

### Rule 10109
Modern Web Application.

### Rule 10031
User Controllable HTML Element Attribute.

A benign marker was submitted through query parameters.
The original and tested HTML responses were identical.
No server-side reflection was observed.

Frontend rendering uses textContent for ticket values.
Five custom Semgrep rules reported zero findings.

## Release policy

Block all non-informational findings.
Block unexpected informational findings.
Retain reviewed alerts in the original reports.
Block scanner failures and invalid reports.

## Limitations

Passive scanning is not a full penetration test.
DOM XSS has not been exhaustively tested.
Authentication and HTTPS are not implemented.
This policy is intended for an isolated portfolio lab.
