#!/usr/bin/env python3
"""Offline smoke checks; this is not a Salesforce compiler or schema validator."""
import json
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "force-app/main/default"
NS = {"m": "http://soap.sforce.com/2006/04/metadata"}

project = json.loads((ROOT / "sfdx-project.json").read_text())
assert project["packageDirectories"][0]["path"] == "force-app"
json.loads((ROOT / "config/project-scratch-def.json").read_text())

metadata = sorted(SOURCE.rglob("*.xml"))
assert metadata, "Metadata files missing"
for file in metadata:
    ET.parse(file)

for cls in (SOURCE / "classes").glob("*.cls"):
    assert cls.with_suffix(".cls-meta.xml").is_file(), f"Missing metadata for {cls.name}"

for bundle in (SOURCE / "lwc").iterdir():
    assert all((bundle / (bundle.name + ext)).is_file()
               for ext in (".html", ".js", ".js-meta.xml")), f"Incomplete LWC {bundle.name}"

objects = SOURCE / "objects" / "Loan_Application__c"
expected_fields = {"Applicant_Reference__c", "Loan_Amount__c", "Annual_Rate__c",
                   "Term_Months__c", "Stage__c"}
actual_fields = {ET.parse(p).getroot().findtext("m:fullName", namespaces=NS)
                 for p in (objects / "fields").glob("*.xml")}
assert expected_fields == actual_fields, "Unexpected data model"
obj = ET.parse(objects / "Loan_Application__c.object-meta.xml").getroot()
assert obj.findtext("m:sharingModel", namespaces=NS) == "Private"
permissions = ET.parse(SOURCE / "permissionsets/LOS_Portfolio_User.permissionset-meta.xml").getroot()
granted_fields = {p.findtext("m:field", namespaces=NS).split(".")[-1]
                  for p in permissions.findall("m:fieldPermissions", NS)}
assert granted_fields == expected_fields
controller = (SOURCE / "classes/LoanApplicationController.cls").read_text()
assert "insert as user" in controller and "with sharing" in controller
print(f"PASS: {len(metadata)} metadata XML files parsed; JSON, class pairs, LWC bundles, data model, and security smoke checks passed.")
