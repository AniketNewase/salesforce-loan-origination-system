"""Regression tests for the offline metadata checker.

Run: python -m unittest discover -s scripts -p 'test_*.py' -v
All mutations occur in temporary copies, never in the original source tree.
"""
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
BASE = Path("force-app/main/default")
PERMISSION = BASE / "permissionsets/LOS_Portfolio_User.permissionset-meta.xml"


class ValidationCliTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        for directory in ("force-app", "config"):
            shutil.copytree(ROOT / directory, self.root / directory)
        shutil.copy2(ROOT / "sfdx-project.json", self.root)
        (self.root / "scripts").mkdir()
        shutil.copy2(ROOT / "scripts/validate_metadata.py", self.root / "scripts")

    def run_validator(self, optimized=False):
        options = ["-O"] if optimized else []
        return subprocess.run(
            [sys.executable, *options, str(self.root / "scripts/validate_metadata.py")],
            cwd=self.root, capture_output=True, text=True, check=False, timeout=10
        )

    def replace(self, path, before, after):
        file = self.root / path
        source = file.read_text(encoding="utf-8")
        self.assertIn(before, source)
        file.write_text(source.replace(before, after, 1), encoding="utf-8")

    def assert_failure(self, expected, optimized=False):
        result = self.run_validator(optimized)
        self.assertNotEqual(0, result.returncode)
        self.assertIn("FAIL:", result.stderr)
        self.assertIn(expected, result.stderr)
        self.assertNotIn("PASS:", result.stdout)

    def test_valid_project_normal_and_optimized(self):
        for optimized in (False, True):
            with self.subTest(optimized=optimized):
                result = self.run_validator(optimized)
                self.assertEqual(0, result.returncode, result.stderr)
                self.assertIn("PASS:", result.stdout)

    def test_wrong_package_fails_even_in_optimized_mode(self):
        self.replace("sfdx-project.json", '"path": "force-app"', '"path": "wrong"')
        self.assert_failure("Expected force-app package directory", optimized=True)

    def test_missing_apex_metadata(self):
        (self.root / BASE / "classes/LoanEstimateService.cls-meta.xml").unlink()
        self.assert_failure("Missing metadata for LoanEstimateService.cls")

    def test_orphan_apex_metadata(self):
        (self.root / BASE / "classes/LoanEstimateService.cls").unlink()
        self.assert_failure("Missing Apex source")

    def test_missing_lwc_template(self):
        (self.root / BASE / "lwc/loanApplicationForm/loanApplicationForm.html").unlink()
        self.assert_failure("Incomplete LWC loanApplicationForm")

    def test_missing_field(self):
        (self.root / BASE / "objects/Loan_Application__c/fields/Annual_Rate__c.field-meta.xml").unlink()
        self.assert_failure("Unexpected data model")

    def test_nonprivate_sharing(self):
        self.replace(BASE / "objects/Loan_Application__c/Loan_Application__c.object-meta.xml",
                     "<sharingModel>Private</sharingModel>",
                     "<sharingModel>ReadWrite</sharingModel>")
        self.assert_failure("sharing must remain Private")

    def test_elevated_permissions_rejected_under_optimization(self):
        self.replace(PERMISSION, "<modifyAllRecords>false</modifyAllRecords>",
                     "<modifyAllRecords>true</modifyAllRecords>")
        self.assert_failure("Unexpected elevated permission: modifyAllRecords", optimized=True)

    def test_unreviewed_system_permission(self):
        self.replace(PERMISSION, "</PermissionSet>",
                     "<userPermissions><enabled>true</enabled><name>ModifyAllData</name>"
                     "</userPermissions></PermissionSet>")
        self.assert_failure("Unexpected permission-set entry", optimized=True)

    def test_unreviewed_object_permission(self):
        self.replace(PERMISSION, "</objectPermissions>",
                     "<viewAllFields>true</viewAllFields></objectPermissions>")
        self.assert_failure("Unexpected or duplicate objectPermissions properties")

    def test_duplicate_object_permission(self):
        self.replace(PERMISSION, "</objectPermissions>",
                     "<allowEdit>true</allowEdit></objectPermissions>")
        self.assert_failure("Unexpected or duplicate objectPermissions properties")

    def test_duplicate_field_permission_property(self):
        self.replace(PERMISSION, "</fieldPermissions>",
                     "<readable>false</readable></fieldPermissions>")
        self.assert_failure("Unexpected or duplicate fieldPermissions properties")

    def test_wrong_object_field_grant(self):
        self.replace(PERMISSION, "Loan_Application__c.Applicant_Reference__c",
                     "Other__c.Applicant_Reference__c")
        self.assert_failure("Unexpected permission-set field grants")

    def test_missing_class_access(self):
        self.replace(PERMISSION, "<enabled>true</enabled>", "<enabled>false</enabled>")
        self.assert_failure("Unexpected Apex class grants")

    def test_malformed_metadata(self):
        path = BASE / "classes/LoanEstimateService.cls-meta.xml"
        (self.root / path).write_text("<broken>", encoding="utf-8")
        self.assert_failure("no element found")


if __name__ == "__main__":
    unittest.main()
