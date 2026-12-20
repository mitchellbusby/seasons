#!/usr/bin/env bash
# Deploys dist/ to Dokku as a new commit on top of the app's deploy branch.
# The image is built from deploy/Dockerfile, with deploy/default.conf as the
# Apache config.
set -euo pipefail

remote="${DEPLOY_REMOTE:-dokku@dokku.mitchs.website:seasons}"
branch="${DEPLOY_BRANCH:-main}"

root="$(cd "$(dirname "$0")/.." && pwd)"

[ -f "$root/dist/index.html" ] || { echo "dist/ is missing: run the build first" >&2; exit 1; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

git init -q -b deploy "$tmp/site"
cd "$tmp/site"
git fetch -q "$remote" "$branch"
git reset -q --soft FETCH_HEAD

cp "$root/deploy/Dockerfile" "$root/deploy/default.conf" .
mkdir public
cp -R "$root/dist/." public/
find . -name .DS_Store -delete

git add -A
git commit -q --allow-empty -m "Deploy"
git push "$remote" "HEAD:refs/heads/$branch" 2>&1 | tee "$tmp/push.log"

# Dokku accepts a push to the wrong branch without deploying it.
grep -q "Application deployed" "$tmp/push.log" || { echo "Pushed, but Dokku didn't deploy it." >&2; exit 1; }
