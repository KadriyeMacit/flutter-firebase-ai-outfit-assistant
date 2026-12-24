#!/usr/bin/env bash
# Live demo: "Try to steal my key".
#
# Calls Firebase AI Logic with the app's public Firebase API key but WITHOUT an
# App Check token. With App Check enforcement turned on, the request is
# rejected: the API key alone is not enough to use your Gemini quota.
#
# Usage:
#   export FIREBASE_PROJECT_ID=<your-firebase-project-id>
#   export FIREBASE_API_KEY=<current_key from google-services.json>
#   ./scripts/try_my_key.sh
#
# Rehearse this first: the endpoint and the returned error code can change
# between SDK versions. Don't show the real key on screen; the same key is used
# by other Firebase APIs.
set -uo pipefail

: "${FIREBASE_PROJECT_ID:?Set the FIREBASE_PROJECT_ID environment variable}"
: "${FIREBASE_API_KEY:?Set the FIREBASE_API_KEY environment variable}"

URL="https://firebasevertexai.googleapis.com/v1beta/projects/$FIREBASE_PROJECT_ID"
MODEL="${MODEL:-gemini-4-hydrogen}"

echo "POST $URL/models/$MODEL:generateContent"
echo "(no App Check token)"
echo

curl -sS "$URL/models/$MODEL:generateContent" \
  -H "x-goog-api-key: $FIREBASE_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"contents":[{"parts":[{"text":"Suggest an outfit for me"}]}]}' \
  -w "\n\nHTTP %{http_code}\n"
