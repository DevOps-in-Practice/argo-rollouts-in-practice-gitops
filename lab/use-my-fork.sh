#!/bin/bash
# Point every Argo CD Application at the repository you cloned from, so Argo CD reads your fork.
set -euo pipefail
cd "$(dirname "$0")/.."

url=$(git remote get-url origin)
# git@github.com:you/repo.git and https://github.com/you/repo both become https://github.com/you/repo.git
url=$(printf '%s' "$url" | sed -E 's#^(ssh://)?git@github\.com[:/]#https://github.com/#; s#\.git$##; s#/$##').git

for f in argocd/*.yaml migration/application.yaml lectures/*/application.yaml lectures/7.1-production/mistake.yaml; do
  sed -E "s#^( *(- )?repoURL: ).*#\1$url#" "$f" > "$f.new" && mv "$f.new" "$f"
done
echo "The Applications read $url"
git diff --stat -- argocd migration lectures
