#!/usr/bin/env python3
"""Offline smoke checks; not a Salesforce compiler, schema or runtime validator."""
import json
from pathlib import Path
import sys
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
NS = {"m": "http://soap.sforce.com/2006/04/metadata"}


class ValidationError(Exception):
    pass


def require(condition, message):
    # Unlike assert, checks cannot disappear when Python is run with -O.
    if not condition:
        raise ValidationError(message)


def validate_permission_shape(permissions):
    """Pin the demo permission set to its reviewed grant structure."""
    prefix = "{" + NS["m"] + "}"
    require(permissions.tag == prefix + "PermissionSet", "Unexpected permission-set root")
    groups = {
        "classAccesses": {"apexClass", "enabled"},
        "fieldPermissions": {"editable", "field", "readable"},
        "objectPermissions": {"allowCreate", "allowDelete", "allowEdit", "allowRead",
                              "modifyAllRecords", "object", "viewAllRecords"},
    }
    metadata = {"description", "hasActivationRequired", "label"}
    allowed = {prefix + name for name in set(groups) | metadata}
    for child in permissions:
        require(child.tag in allowed, f"Unexpected permission-set entry: {child.tag}")
        name = child.tag.removeprefix(prefix)
        if name in groups:
            expected = {prefix + key for key in groups[name]}
            tags = [entry.tag for entry in child]
            require(set(tags) == expected and len(tags) == len(expected),
                    f"Unexpected or duplicate {name} properties")
        else:
            require(len(permissions.findall(child.tag)) == 1 and len(child) == 0,
                    f"Unexpected or duplicate permission metadata: {name}")


def validate(root):
    source = root / "force-app/main/default"
    project = json.loads((root / "sfdx-project.json").read_text(encoding="utf-8"))
    packages = project.get("packageDirectories", [])
    require(bool(packages) and packages[0].get("path") == "force-app",
            "Expected force-app package directory")
    json.loads((root / "config/project-scratch-def.json").read_text(encoding="utf-8"))

    metadata = sorted(source.rglob("*.xml"))
    require(bool(metadata), "Metadata files missing")
    for file in metadata:
        ET.parse(file)

    classes = source / "classes"
    class_files = list(classes.glob("*.cls"))
    require(bool(class_files), "Apex source files missing")
    for cls in class_files:
        require(cls.with_suffix(".cls-meta.xml").is_file(), f"Missing metadata for {cls.name}")
    for meta in classes.glob("*.cls-meta.xml"):
        require(meta.with_name(meta.name.removesuffix("-meta.xml")).is_file(),
                f"Missing Apex source for {meta.name}")

    bundles = [p for p in (source / "lwc").iterdir() if p.is_dir()]
    require(any(bundle.name == "loanApplicationForm" for bundle in bundles),
            "Missing loanApplicationForm LWC")
    for bundle in bundles:
        require(all((bundle / (bundle.name + ext)).is_file()
                    for ext in (".html", ".js", ".js-meta.xml")),
                f"Incomplete LWC {bundle.name}")

    objects = source / "objects" / "Loan_Application__c"
    expected_fields = {"Applicant_Reference__c", "Loan_Amount__c", "Annual_Rate__c",
                       "Term_Months__c", "Stage__c"}
    actual_fields = {ET.parse(p).getroot().findtext("m:fullName", namespaces=NS)
                     for p in (objects / "fields").glob("*.xml")}
    require(expected_fields == actual_fields, "Unexpected data model")
    obj = ET.parse(objects / "Loan_Application__c.object-meta.xml").getroot()
    require(obj.findtext("m:sharingModel", namespaces=NS) == "Private",
            "Loan Application sharing must remain Private")

    permissions = ET.parse(source / "permissionsets/LOS_Portfolio_User.permissionset-meta.xml").getroot()
    validate_permission_shape(permissions)
    fields = permissions.findall("m:fieldPermissions", NS)
    granted_fields = {p.findtext("m:field", namespaces=NS) for p in fields}
    require(granted_fields == {"Loan_Application__c." + field for field in expected_fields}
            and len(fields) == len(expected_fields), "Unexpected permission-set field grants")
    require(all(p.findtext("m:readable", namespaces=NS) == "true"
                and p.findtext("m:editable", namespaces=NS) == "true" for p in fields),
            "Draft input fields must be readable and editable")

    object_permissions = permissions.findall("m:objectPermissions", NS)
    require(len(object_permissions) == 1, "Expected one object permission grant")
    grant = object_permissions[0]
    require(grant.findtext("m:object", namespaces=NS) == "Loan_Application__c",
            "Unexpected object permission grant")
    for permission in ("allowCreate", "allowRead"):
        require(grant.findtext("m:" + permission, namespaces=NS) == "true",
                f"Required permission missing: {permission}")
    for permission in ("allowDelete", "allowEdit", "modifyAllRecords", "viewAllRecords"):
        require(grant.findtext("m:" + permission, namespaces=NS) == "false",
                f"Unexpected elevated permission: {permission}")

    class_grants = permissions.findall("m:classAccesses", NS)
    require(len(class_grants) == 1
            and class_grants[0].findtext("m:apexClass", namespaces=NS) == "LoanApplicationController"
            and class_grants[0].findtext("m:enabled", namespaces=NS) == "true",
            "Unexpected Apex class grants")

    controller = (classes / "LoanApplicationController.cls").read_text(encoding="utf-8")
    require("insert as user" in controller and "with sharing" in controller,
            "Controller security smoke-check pattern missing")
    return len(metadata)


def main():
    try:
        count = validate(ROOT)
    except (ValidationError, OSError, ValueError, ET.ParseError) as exc:
        print(f"FAIL: {exc}", file=sys.stderr)
        return 1
    print(f"PASS: {count} metadata XML files parsed; JSON, class pairs, LWC bundles, data model, and permission-set smoke checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
