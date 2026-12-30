"""Unit tests of the tool/ scripts: python3 -m unittest discover -s tool/tests"""

import base64
import contextlib
import io
import json
import os
import pathlib
import struct
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
import check_actions  # noqa: E402
import check_outdated  # noqa: E402
import check_store_listing  # noqa: E402
import coverage_summary  # noqa: E402
import play_upload  # noqa: E402
import release_plan  # noqa: E402
import site_plan  # noqa: E402


class ReleasePlanTest(unittest.TestCase):
    def plan(self, event, ref):
        return release_plan.plan(event, ref, "42", "1.2.3")

    def test_levels(self):
        cases = [
            ("pull_request", "refs/pull/1/merge", "none", "", "1.2.3~dev.42"),
            ("push", "refs/heads/develop", "alpha", "v1.2.3-alpha.42", "1.2.3~alpha.42"),
            ("push", "refs/heads/main", "beta", "v1.2.3-beta.42", "1.2.3~beta.42"),
            ("push", "refs/tags/v1.2.3-rc.2", "rc", "v1.2.3-rc.2", "1.2.3~rc.2"),
            ("push", "refs/tags/v1.2.3", "stable", "v1.2.3", "1.2.3"),
        ]
        for event, ref, level, tag, package in cases:
            with self.subTest(ref=ref):
                self.assertEqual(self.plan(event, ref), {
                    "level": level, "build": "42", "tag": tag, "package-version": package})

    def test_tag_of_another_version(self):
        with self.assertRaisesRegex(ValueError, "pubspec.yaml has 1.2.3"):
            self.plan("push", "refs/tags/v1.3.0")

    def test_unknown_refs(self):
        for ref in ("refs/heads/feature/x", "refs/tags/v1.2", "refs/tags/v1.2.3-beta.1"):
            with self.subTest(ref=ref), self.assertRaises(ValueError):
                self.plan("push", ref)

    def test_pubspec(self):
        self.assertEqual(release_plan.pubspec_version("name: x\nversion: 0.1.0+1\n"), "0.1.0")
        with self.assertRaises(ValueError):
            release_plan.pubspec_version("name: x\n")


class StoreListingTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.base = pathlib.Path(folder.name)

    def png(self, name, size, color=2):
        path = self.base / "en-US" / "images" / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(b"\x89PNG\r\n\x1a\n" + struct.pack(
            ">I4sIIBB", 13, b"IHDR", *size, 8, color))

    def listing(self):
        for name in check_store_listing.LIMITS:
            path = self.base / "en-US" / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("text\n")
        self.png("icon.png", (512, 512), color=6)
        self.png("featureGraphic.png", (1024, 500))
        for i in range(2):
            self.png(f"phoneScreenshots/{i}.png", (1080, 1920))

    def test_complete(self):
        self.listing()
        self.assertEqual(check_store_listing.check(self.base), [])

    def test_problems(self):
        self.listing()
        (self.base / "en-US/title.txt").write_text("x" * 31)
        (self.base / "en-US/full_description.txt").unlink()
        self.png("icon.png", (100, 100))
        self.png("featureGraphic.png", (1024, 500), color=6)
        (self.base / "en-US/images/phoneScreenshots/0.png").unlink()
        errors = "\n".join(check_store_listing.check(self.base))
        for expected in ("title.txt: 31 characters", "full_description.txt: missing",
                         "icon.png: 100 x 100", "transparency", "1 screenshots"):
            self.assertIn(expected, errors)

    def test_no_listing(self):
        self.assertEqual(len(check_store_listing.check(self.base)), 1)


class FakePlay:
    """Records the calls; refuses what Google refuses for a draft app."""

    def __init__(self, bundles=(), draft_app=False, version=42):
        self.bundles, self.draft_app, self.version = bundles, draft_app, version
        self.uploads, self.releases, self.committed = 0, [], None

    def call(self, method, path, body=None):
        if path == "/edits":
            return {"id": "e"}
        if path == "/edits/e/bundles":
            return {"bundles": [{"versionCode": code} for code in self.bundles]}
        if path == "/edits/e/listings":
            return {"listings": [{"language": "en-US"}]}
        if method == "PUT":
            self.releases.append((path, body["releases"][0]))
            return {}
        assert path == "/edits/e:commit", path
        status = self.releases[-1][1]["status"]
        if self.draft_app and status != "draft":
            raise play_upload.ApiError(
                400, "Only releases with status draft may be created on draft app.")
        self.committed = status
        return {}

    def upload(self, path, file):
        self.uploads += 1
        return {"versionCode": self.version}


class PlayUploadTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.base = pathlib.Path(folder.name)
        for language in ("en-US", "fr-FR"):
            path = self.base / language / "changelogs/default.txt"
            path.parent.mkdir(parents=True)
            path.write_text("New\n")

    def publish(self, api):
        return play_upload.publish(api, self.base / "app.aab", 42, "internal", self.base)

    def test_release(self):
        api = FakePlay(bundles=[41])
        self.assertEqual(self.publish(api), "completed")
        self.assertEqual((api.uploads, api.committed), (1, "completed"))
        self.assertEqual(api.releases, [("/edits/e/tracks/internal", {
            "versionCodes": ["42"], "status": "completed",
            # No French listing yet.
            "releaseNotes": [{"language": "en-US", "text": "New"}]})])

    def test_draft_app(self):
        api = FakePlay(draft_app=True)
        self.assertEqual(self.publish(api), "draft")
        self.assertEqual(api.committed, "draft")

    def test_run_again(self):
        api = FakePlay(bundles=[42])
        self.publish(api)
        self.assertEqual(api.uploads, 0)

    def test_other_version(self):
        with self.assertRaisesRegex(ValueError, "version 7, not 42"):
            self.publish(FakePlay(version=7))

    def run_main(self, key):
        out = io.StringIO()
        arguments = ["play_upload.py", "app.aab", "--package", "p", "--version-code", "42"]
        with mock.patch.dict(os.environ, {"PLAY_JSON": key}), \
                mock.patch.object(sys, "argv", arguments), contextlib.redirect_stdout(out):
            return play_upload.main(), out.getvalue()

    def test_without_a_usable_key(self):
        code, out = self.run_main("")
        self.assertEqual(code, 0)
        self.assertIn("nothing sent", out)
        code, out = self.run_main('{"type": "service_account"}')
        self.assertEqual(code, 1)
        self.assertIn("::error::", out)

    def test_signature(self):
        pem = subprocess.run(["openssl", "genrsa", "2048"], capture_output=True,
                             text=True, check=True).stdout
        jwt = play_upload.signed_jwt({"client_email": "a@b", "private_key": pem}, 1000)
        unsigned, signature = jwt.rsplit(".", 1)
        (self.base / "key.pem").write_text(pem)
        (self.base / "signature").write_bytes(base64.urlsafe_b64decode(signature + "=="))
        check = subprocess.run(
            ["openssl", "dgst", "-sha256", "-prverify", self.base / "key.pem",
             "-signature", self.base / "signature"],
            input=unsigned.encode(), capture_output=True)
        self.assertEqual(check.returncode, 0)


class SitePlanTest(unittest.TestCase):
    def test_only_nightly_builds(self):
        self.assertEqual(
            site_plan.site(["v0.1.0-alpha.9", "v0.1.0-alpha.10"]),
            dict.fromkeys(site_plan.LEVELS, "v0.1.0-alpha.10"))

    def test_each_level_has_its_newest_build(self):
        tags = ["v1.0.0", "v1.1.0-rc.1", "v1.1.0-beta.30", "v1.1.0-alpha.31", "other"]
        self.assertEqual(site_plan.site(tags), {
            "alpha": "v1.1.0-rc.1", "beta": "v1.1.0-rc.1", "rc": "v1.1.0-rc.1",
            "stable": "v1.0.0"})

    def test_a_new_version_starts_at_alpha(self):
        self.assertEqual(site_plan.site(["v1.0.0", "v1.1.0-alpha.40"]), {
            "alpha": "v1.1.0-alpha.40", "beta": "v1.0.0", "rc": "v1.0.0", "stable": "v1.0.0"})

    def test_no_release(self):
        with self.assertRaises(ValueError):
            site_plan.site(["other"])


class CheckOutdatedTest(unittest.TestCase):
    def run_check(self, packages):
        with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as file:
            json.dump({"packages": packages}, file)
        self.addCleanup(os.unlink, file.name)
        # The script prints ::error:: workflow commands: kept out of the CI
        # log, where GitHub would show them as errors of the run.
        output = io.StringIO()
        with contextlib.redirect_stdout(output), contextlib.redirect_stderr(output):
            return check_outdated.main(file.name)

    def test_direct_dependency_behind_fails(self):
        self.assertEqual(self.run_check([{
            "package": "a", "kind": "direct", "current": {"version": "1.0.0"},
            "resolvable": {"version": "2.0.0"}, "latest": {"version": "2.0.0"}}]), 1)

    def test_transitive_or_sdk_pinned_only_notices(self):
        self.assertEqual(self.run_check([
            {"package": "t", "kind": "transitive", "current": {"version": "1.0.0"},
             "resolvable": {"version": "1.1.0"}, "latest": {"version": "1.1.0"}},
            {"package": "intl", "kind": "direct", "current": {"version": "0.20.2"},
             "resolvable": {"version": "0.20.2"}, "latest": {"version": "0.21.0"}},
        ]), 0)

    def test_discontinued_fails(self):
        self.assertEqual(self.run_check([{
            "package": "d", "kind": "transitive", "isDiscontinued": True,
            "current": {"version": "1.0.0"}, "resolvable": {"version": "1.0.0"},
            "latest": {"version": "1.0.0"}}]), 1)



class PinnedToolTest(unittest.TestCase):
    def test_newest_version_and_pattern(self):
        listing = "a\trefs/tags/v2.46.0\nb\trefs/tags/v2.46.1^{}\nc\trefs/tags/v2.9.9\nd\trefs/tags/nightly\n"
        self.assertEqual(check_actions.newest_version(listing), (2, 46, 1))
        line = "          go install github.com/goreleaser/nfpm/v2/cmd/nfpm@v2.46.0"
        self.assertEqual(check_actions.GO_INSTALL.findall(line), [("goreleaser/nfpm", "2.46.0")])

    def test_missing_tag_and_major(self):
        listing = "a\trefs/tags/v4.2.0\nb\trefs/tags/v4.1.0^{}\nc\trefs/tags/v3\n"
        self.assertTrue(check_actions.has_tag(listing, "v4.2.0"))
        self.assertTrue(check_actions.has_tag(listing, "v4.1.0"))
        self.assertFalse(check_actions.has_tag(listing, "v4"))
        self.assertFalse(check_actions.has_tag(listing, "v4.2"))
        self.assertEqual(check_actions.newest_major(listing), 4)


class CoverageSummaryTest(unittest.TestCase):
    LCOV = """SF:lib/a.dart
DA:1,1
LF:4
LH:3
end_of_record
SF:lib/b.dart
LF:6
LH:1
end_of_record
SF:lib/empty.dart
LF:0
LH:0
end_of_record
"""

    def test_summary(self):
        files = coverage_summary.parse(self.LCOV)
        self.assertEqual(files["lib/a.dart"], (4, 3))
        text = coverage_summary.summary(files)
        self.assertIn("40.0 % (4/10 lines)", text)
        rows = [l for l in text.splitlines() if l.startswith("| `")]
        self.assertTrue(rows[0].startswith("| `lib/b.dart`"))
        self.assertIn("| 0/0 | 100 % |", rows[-1])


if __name__ == "__main__":
    unittest.main()
