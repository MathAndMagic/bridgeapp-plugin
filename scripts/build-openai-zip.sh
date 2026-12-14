#!/usr/bin/env bash
# Builds the package uploaded to the OpenAI plugin directory: the plugin folder
# with only the Codex manifest, and openai/mcp.json as its MCP config in place
# of the .mcp.json that local installs use. Both come from the HEAD commit, so
# uncommitted and untracked files never reach the package.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dist_dir="$repo_root/dist"

package_dir="$(mktemp -d)"
trap 'rm -rf "$package_dir"' EXIT

git -C "$repo_root" archive HEAD plugins/bridgeapp | tar -x -C "$package_dir" --strip-components=2
rm -rf \
  "$package_dir/.mcp.json" \
  "$package_dir/.claude-plugin" \
  "$package_dir/.cursor-plugin" \
  "$package_dir/README.md"
git -C "$repo_root" show HEAD:openai/mcp.json > "$package_dir/mcp.json"

version="$(python3 - "$package_dir/.codex-plugin/plugin.json" <<'PY'
import json
import sys

path = sys.argv[1]
with open(path, encoding="utf-8") as manifest_file:
    manifest = json.load(manifest_file)
manifest["mcpServers"] = "./mcp.json"
with open(path, "w", encoding="utf-8") as manifest_file:
    manifest_file.write(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n")
print(manifest["version"])
PY
)"

archive="$dist_dir/bridgeapp-$version-openai.zip"
mkdir -p "$dist_dir"
rm -f "$archive"
(cd "$package_dir" && zip -qrX "$archive" . -x '*.DS_Store')
unzip -l "$archive"
