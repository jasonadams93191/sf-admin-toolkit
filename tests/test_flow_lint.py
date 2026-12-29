"""Run: python3 -m unittest discover tests"""
import contextlib
import importlib.util
import io
import tempfile
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path

SCRIPT = Path(__file__).parent.parent / "skills/sf-flow-review/scripts/flow_lint.py"
spec = importlib.util.spec_from_file_location("flow_lint", SCRIPT)
flow_lint = importlib.util.module_from_spec(spec)
spec.loader.exec_module(flow_lint)

HEAD = '<Flow xmlns="http://soap.sforce.com/2006/04/metadata">'


def el(tag, name, body=""):
    return f"<{tag}><name>{name}</name><locationX>0</locationX><locationY>0</locationY>{body}</{tag}>"


def to(target, tag="connector"):
    return f"<{tag}><targetReference>{target}</targetReference></{tag}>"


FAULT = to("Handle_Error", "faultConnector")
FILTER = "<filters><field>Name</field><operator>EqualTo</operator><value><stringValue>x</stringValue></value></filters>"


def rules(*parts):
    root = ET.fromstring(HEAD + "<description>d</description>" + "".join(parts) + "</Flow>")
    return {(f["rule"], f["element"]) for f in flow_lint.lint(root)}


class FlowLintTest(unittest.TestCase):
    def test_save_inside_loop_is_flagged_and_save_after_loop_is_not(self):
        found = rules(
            el("loops", "Each", to("Check", "nextValueConnector") + to("Save_All", "noMoreValuesConnector")),
            el("decisions", "Check", to("Each", "defaultConnector")
               + "<rules><name>Yes</name>" + to("Save_One") + "</rules>"),
            el("recordUpdates", "Save_One", to("Each") + FAULT),
            el("recordUpdates", "Save_All", FAULT),
        )
        self.assertIn(("data-in-loop", "Save_One"), found)
        self.assertNotIn(("data-in-loop", "Save_All"), found)

    def test_leaving_a_loop_early_is_not_inside_it(self):
        found = rules(
            el("loops", "Each", to("Check", "nextValueConnector")),
            el("decisions", "Check", to("Each", "defaultConnector")
               + "<rules><name>Found</name>" + to("Save") + "</rules>"),
            el("recordUpdates", "Save", FAULT),
        )
        self.assertNotIn(("data-in-loop", "Save"), found)

    def test_nested_loop(self):
        found = rules(
            el("loops", "Outer", to("Inner", "nextValueConnector")),
            el("loops", "Inner", to("Get", "nextValueConnector") + to("Outer", "noMoreValuesConnector")),
            el("recordLookups", "Get", FILTER + to("Inner") + FAULT),
        )
        self.assertIn(("data-in-loop", "Get"), found)

    def test_fault_path_and_unfiltered(self):
        found = rules(el("recordLookups", "Get"), el("recordDeletes", "Del", FAULT))
        self.assertEqual(found, {("no-fault-path", "Get"), ("unfiltered-get", "Get"), ("unfiltered-delete", "Del")})

    def test_record_trigger_entry(self):
        def start(extra):
            return ("<start><triggerType>RecordAfterSave</triggerType>"
                    "<recordTriggerType>Update</recordTriggerType>" + extra + "</start>")
        self.assertIn(("no-entry-criteria", "Start"), rules(start("")))
        self.assertIn(("runs-on-every-update", "Start"), rules(start(FILTER)))
        ok = "<doesRequireRecordChangedToMeetCriteria>true</doesRequireRecordChangedToMeetCriteria>"
        self.assertEqual(rules(start(FILTER + ok)), set())
        update = el("recordUpdates", "Self", FAULT + "<inputReference>$Record</inputReference>")
        self.assertIn(("same-record-update", "Self"), rules(start(FILTER + ok), update))

    def test_hard_coded_id(self):
        def assign(value):
            return el("assignments", "Set", f"<value><stringValue>{value}</stringValue></value>")
        self.assertIn(("hard-coded-id", "Set"), rules(assign("0125e000000AbCdAAK")))
        self.assertIn(("hard-coded-id", "Set"), rules(assign("0125e000000AbCd")))
        for harmless in ("Client Consultation", "ConsultationBooked", "2026-01-01T00:00:00", "Internationalize"):
            self.assertEqual(rules(assign(harmless)), set(), harmless)

    def test_exit_codes(self):
        with tempfile.TemporaryDirectory() as tmp, \
                contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
            self.assertEqual(flow_lint.main([tmp]), 2)
            path = Path(tmp) / "A.flow-meta.xml"
            path.write_text(HEAD + "<description>d</description></Flow>")
            self.assertEqual(flow_lint.main([tmp]), 0)
            path.write_text(HEAD + el("recordDeletes", "Del") + "</Flow>")
            self.assertEqual(flow_lint.main([tmp]), 1)
            path.write_text("<Flow")
            self.assertEqual(flow_lint.main([tmp]), 2)


if __name__ == "__main__":
    unittest.main()
