#!/usr/bin/env python3
"""Uploads an App Bundle to a testing track of Google Play, with its release
notes (fastlane/metadata/android/<locale>/changelogs/default.txt), through the
Google Play Developer API. The store listing is left as it is.

As long as the app was never reviewed by Google (a "draft app"), the API only
accepts draft releases: the bundle is then uploaded as a draft, to roll out by
hand in the Play Console.

Only needs Python and openssl, which signs the request for a token.

Environment: PLAY_JSON, the key of the service account (JSON). Without it,
nothing is uploaded: a copy of the repository has no Play Console.
Usage: python3 tool/play_upload.py app.aab --package com.example.app
           --version-code 42 [--track internal]
"""

import argparse
import base64
import json
import os
import pathlib
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request

HOST = "https://androidpublisher.googleapis.com"
API = HOST + "/androidpublisher/v3/applications/"
UPLOAD = HOST + "/upload/androidpublisher/v3/applications/"
SCOPE = "https://www.googleapis.com/auth/androidpublisher"
TOKEN = "https://oauth2.googleapis.com/token"
TRACKS = ["internal", "alpha", "beta"]
NOTES_LIMIT = 500
RETRIES = 4


class ApiError(Exception):
    def __init__(self, code, body):
        super().__init__(f"HTTP {code}: {body}")
        self.body = body


def b64url(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def signed_jwt(account, now):
    """The request for a token, signed (RS256) with the key of the account."""
    parts = [
        {"alg": "RS256", "typ": "JWT"},
        {"iss": account["client_email"], "scope": SCOPE, "aud": TOKEN,
         "iat": now, "exp": now + 3600},
    ]
    unsigned = ".".join(b64url(json.dumps(part).encode()) for part in parts)
    # Readable by this user only, and deleted at once.
    with tempfile.NamedTemporaryFile("w", suffix=".pem") as key:
        key.write(account["private_key"])
        key.flush()
        signature = subprocess.run(
            ["openssl", "dgst", "-sha256", "-sign", key.name],
            input=unsigned.encode(), capture_output=True, check=True).stdout
    return f"{unsigned}.{b64url(signature)}"


def send(request, timeout=60):
    """The JSON answer; Google Play answers 5xx now and then: try again."""
    for attempt in range(RETRIES + 1):
        try:
            with urllib.request.urlopen(request, timeout=timeout) as response:
                return json.loads(response.read() or b"{}")
        except urllib.error.HTTPError as error:
            failure = ApiError(error.code, error.read().decode(errors="replace"))
            if error.code != 429 and error.code < 500:
                raise failure from None
        except (urllib.error.URLError, TimeoutError) as error:
            failure = ApiError(0, str(error))
        if attempt == RETRIES:
            raise failure
        time.sleep(5 * 2 ** attempt)


class PlayApi:
    def __init__(self, account, package):
        data = urllib.parse.urlencode({
            "grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer",
            "assertion": signed_jwt(account, int(time.time())),
        }).encode()
        self.token = send(urllib.request.Request(TOKEN, data=data))["access_token"]
        print(f"::add-mask::{self.token}")
        self.package = package

    def call(self, method, path, body=None):
        data = None if body is None else json.dumps(body).encode()
        return send(self._request(API, method, path, data, "application/json"))

    def upload(self, path, file):
        return send(self._request(UPLOAD, "POST", path + "?uploadType=media",
                                  file.read_bytes(), "application/octet-stream"), timeout=600)

    def _request(self, base, method, path, data, kind):
        return urllib.request.Request(base + self.package + path, data=data, method=method, headers={
            "Authorization": f"Bearer {self.token}", "Content-Type": kind})


def release_notes(metadata, languages):
    """The notes in the languages the store listing has: others are refused."""
    notes = []
    for path in sorted(metadata.glob("*/changelogs/default.txt")):
        language = path.parent.parent.name
        text = path.read_text(encoding="utf-8").strip()
        if text and language in languages:
            notes.append({"language": language, "text": text[:NOTES_LIMIT]})
    return notes


def publish(api, bundle, version_code, track, metadata):
    """Uploads the bundle and releases it: "completed", or "draft"."""
    edit = "/edits/" + api.call("POST", "/edits", {})["id"]
    uploaded = api.call("GET", f"{edit}/bundles").get("bundles", [])
    # A re-run: Google refuses the same version twice.
    if version_code not in [b["versionCode"] for b in uploaded]:
        actual = api.upload(f"{edit}/bundles", bundle)["versionCode"]
        if actual != version_code:
            raise ValueError(f"the bundle is version {actual}, not {version_code}")
    listings = api.call("GET", f"{edit}/listings").get("listings", [])
    notes = release_notes(metadata, {listing["language"] for listing in listings})

    def release(status):
        api.call("PUT", f"{edit}/tracks/{track}", {"track": track, "releases": [
            {"versionCodes": [str(version_code)], "status": status, "releaseNotes": notes}]})
        api.call("POST", f"{edit}:commit")
        return status

    try:
        return release("completed")
    except ApiError as error:
        if "draft app" not in error.body:
            raise
        return release("draft")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("bundle", type=pathlib.Path)
    parser.add_argument("--package", required=True)
    parser.add_argument("--version-code", type=int, required=True)
    parser.add_argument("--track", choices=TRACKS, default="internal")
    parser.add_argument("--metadata", type=pathlib.Path,
                        default=pathlib.Path("fastlane/metadata/android"))
    args = parser.parse_args()
    key = os.environ.get("PLAY_JSON", "").strip()
    if not key:
        print("::notice::No PLAY_SERVICE_ACCOUNT_JSON secret: nothing sent to Google Play "
              "(see docs/MAINTAINING.md, Google Play).")
        return 0
    try:
        account = json.loads(key)
        account["client_email"], account["private_key"]
    except (ValueError, KeyError, TypeError):
        print("::error::PLAY_SERVICE_ACCOUNT_JSON is not the JSON key of a service account: "
              "paste the whole content of the file.")
        return 1
    try:
        status = publish(PlayApi(account, args.package), args.bundle,
                         args.version_code, args.track, args.metadata)
    except (ApiError, ValueError) as error:
        print(f"::error::Google Play: {error}")
        return 1
    if status == "draft":
        print("::warning::Uploaded as a draft, as Google has not reviewed the app yet: roll it "
              "out in the Play Console (Testing, Internal testing).")
    print(f"Version {args.version_code} is on the {args.track} track ({status}).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
