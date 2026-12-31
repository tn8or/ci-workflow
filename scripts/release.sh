#!/usr/bin/env bash
# release.sh <commit>: tag the next vX.Y.Z on a commit of main and move the major tag (v1) to it.
# Only when the review workflow changed since the latest version; a re-run finishes a half-done release.
# Run by check.yml on main. For a minor or major version, push that tag by hand first, then re-run.
set -euo pipefail
sha=$1
git fetch -q --force --tags origin
last=$(git tag --list 'v*' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -1 || true)
if [ -n "$last" ] && ! git merge-base --is-ancestor "$last" "$sha"; then
  echo "$last is newer than ${sha:0:12}: nothing to release"; exit 0
fi
if [ -z "$last" ]; then
  version=v1.0.0
elif git diff --quiet "$last" "$sha" -- .github/workflows/claude-review.yml; then
  version=$last
else
  version="${last%.*}.$((${last##*.} + 1))"
fi
if [ "$version" != "$last" ]; then
  git tag "$version" "$sha"
  git push -q origin "refs/tags/$version"
  echo "Released $version at ${sha:0:12}"
else
  echo "Nothing new since $last"
fi
major=${version%%.*}
want=$(git rev-parse "$version^{commit}")
if ! git ls-remote --tags origin "refs/tags/$major" | grep -q "^$want"; then
  git tag -f "$major" "$want" >/dev/null
  # GitHub can refuse to let the Actions token move a tag across commits that change workflow files.
  # Then replace it: the tag is gone for a moment, and nothing else can move it from here.
  git push -q --force origin "refs/tags/$major" ||
    { git push -q origin ":refs/tags/$major" && git push -q origin "refs/tags/$major"; }
  echo "$major now points to $version"
fi
