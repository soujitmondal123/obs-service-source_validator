#!/bin/bash
# Regression test for changelog timestamps with single-digit hours.

set -euo pipefail
export TZ=UTC

CONVERTER=./helpers/convert_changes_to_rpm_changelog
tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT

cat > "$tmpdir/input.changes" <<'CHANGES'
-------------------------------------------------------------------
Tue May 04 9:51:00 UTC 2021 - contributor@example.test

- Latest change.

-------------------------------------------------------------------
Sat Feb 20 10:49:00 UTC 2021 - contributor@example.test

- Older change.
CHANGES

cat > "$tmpdir/expected" <<'CHANGELOG'
* Tue May 04 2021 contributor@example.test
- Latest change.
* Sat Feb 20 2021 contributor@example.test
- Older change.
CHANGELOG

# Both spellings of the same timestamp must be accepted and converted equally.
"$CONVERTER" --check < "$tmpdir/input.changes" > "$tmpdir/actual"
diff -u "$tmpdir/expected" "$tmpdir/actual"
sed 's/04 9:/04 09:/' "$tmpdir/input.changes" |
    "$CONVERTER" --check > "$tmpdir/padded"
diff -u "$tmpdir/expected" "$tmpdir/padded"

# Date-only changelogs must still work.
sed -E 's/ [0-9]{1,2}:[0-9]{2}:[0-9]{2} UTC / /' "$tmpdir/input.changes" |
    "$CONVERTER" --check > "$tmpdir/date-only"
diff -u "$tmpdir/expected" "$tmpdir/date-only"

# A genuine ordering error with a non-padded timestamp must still fail.
cat > "$tmpdir/reversed.changes" <<'CHANGES'
-------------------------------------------------------------------
Sat Feb 20 10:49:00 UTC 2021 - contributor@example.test

- Older change.

-------------------------------------------------------------------
Tue May 04 9:51:00 UTC 2021 - contributor@example.test

- Latest change.
CHANGES
if "$CONVERTER" --check < "$tmpdir/reversed.changes" > /dev/null 2> "$tmpdir/error"; then
    echo "ERROR: out-of-order changelog was accepted" >&2
    exit 1
fi
grep -q 'changelog not in sequence' "$tmpdir/error"

echo "Changelog timestamp regression checks passed."
