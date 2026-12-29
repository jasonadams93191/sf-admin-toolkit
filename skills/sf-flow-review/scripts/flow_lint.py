#!/usr/bin/env python3
"""Check Salesforce flow XML (*.flow-meta.xml) for common defects.

Usage: python3 flow_lint.py [--json] <file or folder> [...]
Standard library only. Reads files, never touches an org.
Exit code: 0 no HIGH finding, 1 at least one HIGH finding, 2 a file could not be read.
"""
import argparse
import json
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

NS = "{http://soap.sforce.com/2006/04/metadata}"
QUERY_OR_DML = {
    "recordLookups": "Get Records",
    "recordCreates": "Create Records",
    "recordUpdates": "Update Records",
    "recordDeletes": "Delete Records",
}
CAN_FAIL = {**QUERY_OR_DML, "actionCalls": "Action"}
# Connectors followed on a normal (non-error) run. Fault paths are left out on purpose.
CONNECTORS = ("connector", "defaultConnector", "nextValueConnector", "noMoreValuesConnector")
# 15 or 18 characters, starting with a common key prefix shape and holding a run of zeros.
ID_RE = re.compile(r"(?<![A-Za-z0-9])[a-zA-Z0-9]{3}[a-zA-Z0-9]{2}0[a-zA-Z0-9]{9}(?:[A-Z0-5]{3})?(?![A-Za-z0-9])")
ORDER = {"HIGH": 0, "MEDIUM": 1, "LOW": 2}


def text(node, tag):
    return (node.findtext(NS + tag) or "").strip()


def targets(node):
    """Names of the elements this element leads to on a normal run."""
    found = []
    for tag in CONNECTORS:
        for conn in node.findall(NS + tag):
            found.append(text(conn, "targetReference"))
    for child_tag in ("rules", "waitEvents"):
        for child in node.findall(NS + child_tag):
            found.extend(targets(child))
    return [t for t in found if t]


def reachable(graph, start):
    seen, stack = set(), [start]
    while stack:
        name = stack.pop()
        if name in seen:
            continue
        seen.add(name)
        stack.extend(graph.get(name, []))
    return seen


def loop_bodies(elements, graph):
    """Map each loop to the elements that run once per item: reachable from the
    'for each' connector and able to get back to the loop."""
    bodies = {}
    for name, (kind, node) in elements.items():
        if kind != "loops":
            continue
        first = node.find(NS + "nextValueConnector")
        if first is None:
            continue
        # Do not walk through the loop itself, or everything after it looks "inside".
        cut = {k: v for k, v in graph.items() if k != name}
        body = reachable(cut, text(first, "targetReference")) - {name}
        bodies[name] = {e for e in body if name in reachable(cut, e)}
    return bodies


def looks_like_id(value):
    # Real Ids carry a run of zeros and at least one digit prefix character.
    return "00" in value and any(c.isdigit() for c in value[:3])


def lint(root):
    findings = []

    def add(severity, rule, element, message):
        findings.append({"severity": severity, "rule": rule, "element": element, "message": message})

    elements = {}
    for node in root:
        name = text(node, "name")
        if name and (node.find(NS + "locationX") is not None):
            elements[name] = (node.tag.replace(NS, ""), node)
    graph = {name: targets(node) for name, (_, node) in elements.items()}

    for loop, body in loop_bodies(elements, graph).items():
        for name in sorted(body):
            kind = elements.get(name, (None, None))[0]
            if kind in QUERY_OR_DML:
                add("HIGH", "data-in-loop", name, f"{QUERY_OR_DML[kind]} runs once per item of loop '{loop}'")
            elif kind in ("actionCalls", "subflows"):
                add("MEDIUM", "call-in-loop", name, f"Called once per item of loop '{loop}'; check it does no query or save")

    for name, (kind, node) in elements.items():
        if kind in CAN_FAIL and node.find(NS + "faultConnector") is None:
            add("MEDIUM", "no-fault-path", name, f"{CAN_FAIL[kind]} has no fault path")
        if kind == "recordLookups" and not node.findall(NS + "filters"):
            add("MEDIUM", "unfiltered-get", name, "Get Records has no filter")
        if kind == "recordDeletes" and not node.findall(NS + "filters") and not text(node, "inputReference"):
            add("HIGH", "unfiltered-delete", name, "Delete Records has no filter and no record reference")

    start = root.find(NS + "start")
    trigger = text(start, "triggerType") if start is not None else ""
    if trigger in ("RecordBeforeSave", "RecordAfterSave"):
        event = text(start, "recordTriggerType")
        has_criteria = bool(start.findall(NS + "filters")) or bool(text(start, "filterFormula"))
        if not has_criteria:
            add("MEDIUM", "no-entry-criteria", "Start", "Runs on every save that matches the trigger event")
        elif event in ("Update", "CreateAndUpdate") and text(start, "doesRequireRecordChangedToMeetCriteria") != "true":
            add("MEDIUM", "runs-on-every-update", "Start",
                "Runs on every update while the criteria stay true; confirm that is intended")
        if trigger == "RecordAfterSave":
            for name, (kind, node) in elements.items():
                if kind == "recordUpdates" and text(node, "inputReference") == "$Record":
                    add("MEDIUM", "same-record-update", name,
                        "After-save flow updates its own record; a before-save flow avoids the second save")

    if text(root, "runInMode") == "SystemModeWithoutSharing":
        add("MEDIUM", "ignores-sharing", "Flow", "Runs in system mode without sharing; confirm who can start it")

    for name, (_, node) in elements.items():
        values = [n.text or "" for n in node.iter() if n.tag in (NS + "stringValue", NS + "elementReference")]
        report_ids(add, name, values)
    if start is not None:
        report_ids(add, "Start", [n.text or "" for n in start.iter()])
    for tag in ("formulas", "constants", "textTemplates", "variables"):
        for node in root.findall(NS + tag):
            report_ids(add, text(node, "name"), [n.text or "" for n in node.iter()])

    if not text(root, "description"):
        add("LOW", "no-description", "Flow", "Flow has no description")

    return sorted(findings, key=lambda f: (ORDER[f["severity"]], f["rule"], f["element"]))


def report_ids(add, element, values):
    ids = sorted({m for v in values for m in ID_RE.findall(v) if looks_like_id(m)})
    if ids:
        add("HIGH", "hard-coded-id", element, "Hard-coded record Id: " + ", ".join(ids))


def flow_files(paths):
    for raw in paths:
        path = Path(raw)
        if path.is_dir():
            yield from sorted(path.rglob("*.flow-meta.xml"))
        else:
            yield path


def main(argv=None):
    parser = argparse.ArgumentParser(description="Check flow XML for common defects.")
    parser.add_argument("paths", nargs="+")
    parser.add_argument("--json", action="store_true")
    args = parser.parse_args(argv)

    results, errors = {}, {}
    for path in flow_files(args.paths):
        try:
            root = ET.parse(path).getroot()
            if root.tag != NS + "Flow":
                raise ValueError("not a Flow metadata file")
            results[str(path)] = lint(root)
        except (OSError, ET.ParseError, ValueError) as exc:
            errors[str(path)] = str(exc)
    if not results and not errors:
        errors["(none)"] = "no .flow-meta.xml files found"

    if args.json:
        print(json.dumps({"results": results, "errors": errors}, indent=2))
    else:
        for path, findings in results.items():
            print(f"{path}: {len(findings)} finding(s)")
            for f in findings:
                print(f"  {f['severity']:<6} {f['rule']:<20} {f['element']}: {f['message']}")
        for path, message in errors.items():
            print(f"ERROR {path}: {message}", file=sys.stderr)

    if errors:
        return 2
    return 1 if any(f["severity"] == "HIGH" for fs in results.values() for f in fs) else 0


if __name__ == "__main__":
    sys.exit(main())
