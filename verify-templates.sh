#!/usr/bin/env bash
# Verify the templates generate what they promise, and that the package ships
# template content and nothing else. Run from anywhere: ./verify-templates.sh
#
# This is the only real check for a template pack: `dotnet build` cannot fail
# on a broken symbol, a leaked replacement token, or a conditional that never
# stripped. CI runs exactly this script.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$REPO_ROOT"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
step() { printf '\n==> %s\n' "$1"; }
pass() { printf '  ok  %s\n' "$1"; }

require_file() { [ -f "$1" ] || fail "missing ${1#"$WORK"/}"; pass "generated ${1#"$WORK"/}"; }
reject_file() { [ ! -e "$1" ] || fail "unexpected ${1#"$WORK"/}"; pass "absent ${1#"$WORK"/}"; }
require_text() {
	grep -qF -- "$2" "$1" || fail "${1#"$WORK"/} is missing: $2"
	pass "$(basename "$1") has: $2"
}
reject_text() {
	! grep -qF -- "$2" "$1" || fail "${1#"$WORK"/} still contains: $2"
	pass "$(basename "$1") free of: $2"
}
require_xml() {
	python3 -c 'import sys, xml.etree.ElementTree as ET; ET.parse(sys.argv[1])' "$1" \
		|| fail "${1#"$WORK"/} is not well-formed XML — generated projects will not evaluate"
	pass "$(basename "$1") is well-formed XML"
}

step "Install the pack under test"
dotnet new uninstall . >/dev/null 2>&1 || true
dotnet new install . >/dev/null

step "bitcrafter-buildprops defaults: CPM on, warnings as errors on"
dotnet new bitcrafter-buildprops -o "$WORK/default" >/dev/null
props="$WORK/default/Directory.Build.props"
require_file "$props"
require_file "$WORK/default/Directory.Packages.props"
require_text "$props" "<ManagePackageVersionsCentrally>true"
require_text "$props" "<TreatWarningsAsErrors>true"
require_text "$props" "<Authors>John Doe</Authors>"
# The generated symbols must have consumed their placeholder tokens.
reject_text "$props" "01/01/1999"
reject_text "$props" "<Copyright>Copyright © 1999"
require_text "$props" "Copyright © $(date +%Y)"

step "Help advertises the flags the README documents"
help="$(dotnet new bitcrafter-buildprops -h)"
for flag in --authors --company --treat-warnings-as-errors --enable-cpm; do
	grep -q -- "$flag" <<<"$help" || fail "help does not list $flag"
	pass "help lists $flag"
done
# Names are pinned in dotnetcli.host.json. Without it the engine invents
# aliases from the symbol names (-tr, -e) and the README goes stale.
for gone in --twae --cpm --treatWarningsAsErrors --enableCpm; do
	! grep -q -- "$gone" <<<"$help" || fail "help still lists $gone — dotnetcli.host.json is not applying"
done
pass "no auto-derived aliases in help"

step "bitcrafter-buildprops with both options off"
dotnet new bitcrafter-buildprops -o "$WORK/off" --treat-warnings-as-errors false --enable-cpm false >/dev/null
off="$WORK/off/Directory.Build.props"
require_file "$off"
reject_file "$WORK/off/Directory.Packages.props"
reject_text "$off" "TreatWarningsAsErrors"
reject_text "$off" "ManagePackageVersionsCentrally"
# The surrounding comment must survive the stripped conditional block.
require_text "$off" "Generated and added on"

step "bitcrafter-buildprops symbol replacement"
dotnet new bitcrafter-buildprops -o "$WORK/syms" -au "Jane Doe" -c "Some Company, LLC" >/dev/null
syms="$WORK/syms/Directory.Build.props"
require_text "$syms" "<Authors>Jane Doe</Authors>"
require_text "$syms" "<Company>Some Company, LLC</Company>"
require_text "$syms" "Copyright © $(date +%Y) Some Company, LLC"
reject_text "$syms" "Acme Inc"

step "Generated files are well-formed and actually build"
require_xml "$props"
require_xml "$WORK/default/Directory.Packages.props"
require_xml "$off"
# Text assertions cannot see a malformed element: a stray character inside
# <PropertyGroup> ships fine and then fails MSB4067 in the user's repo.
probe="$WORK/probe"
mkdir -p "$probe/app"
cp "$props" "$WORK/default/Directory.Packages.props" "$probe/"
cat >"$probe/app/app.csproj" <<'PROBE'
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <TargetFramework>net11.0</TargetFramework>
  </PropertyGroup>
</Project>
PROBE
cat >"$probe/app/Placeholder.cs" <<'PROBE'
namespace Probe;

/// <summary>
/// Gives the compiler something to build. The generated props turn warnings
/// into errors and runs the recommended analyzers, so this has to be a
/// namespace-scoped, fully documented type — anything sloppier fails the probe.
/// </summary>
public static class Placeholder
{
	/// <summary>A value.</summary>
	public static int Value => 1;
}
PROBE
if ! dotnet build "$probe/app/app.csproj" --nologo -v q >"$WORK/build.log" 2>&1; then
	cat "$WORK/build.log" >&2
	fail "a project using the generated Directory.Build.props does not build"
fi
pass "a project using the generated props builds"
cpm="$(dotnet msbuild "$probe/app/app.csproj" -getProperty:ManagePackageVersionsCentrally -nologo)"
[ "$cpm" = "true" ] || fail "generated props do not enable CPM (ManagePackageVersionsCentrally=$cpm)"
pass "MSBuild evaluates CPM as true from the generated props"

step "bitcrafter-editorconfig"
dotnet new bitcrafter-editorconfig -o "$WORK/ec" >/dev/null
ec="$WORK/ec/.editorconfig"
require_file "$ec"
require_text "$ec" "root = true"
reject_text "$ec" "01/01/1999"
require_text "$ec" "via bitcrafter-editorconfig"

step "Pack layout"
dotnet pack Templates.slnx -c Release >/dev/null
nupkg="$(ls -t "$REPO_ROOT"/bin/Release/*.nupkg | head -1)"
[ -f "$nupkg" ] || fail "no package produced"
pass "$(basename "$nupkg")"
entries="$(unzip -Z1 "$nupkg")"
content="$(printf '%s\n' "$entries" | grep '^content/' || true)"
[ -n "$content" ] || fail "package carries no content/"
stray="$(printf '%s\n' "$content" | grep -v '^content/templates/' || true)"
[ -z "$stray" ] || fail "unexpected entries under content/: $stray"
pass "every content entry is under content/templates/"
count="$(printf '%s\n' "$content" | grep -c '\.template\.config/template\.json$' || true)"
[ "$count" -eq 2 ] || fail "expected 2 template.json, found $count"
pass "2 template.json files"
nuspec="$(unzip -p "$nupkg" '*.nuspec')"
grep -qF '<readme>README.md</readme>' <<<"$nuspec" || fail "nuspec has no readme"
grep -qF '<license type="expression">MIT</license>' <<<"$nuspec" || fail "nuspec has no MIT license"
grep -qF 'url="https://github.com/disgone/bitcrafter-templates"' <<<"$nuspec" || fail "nuspec has no repository url"
! grep -qF '<dependencies>' <<<"$nuspec" || fail "nuspec declares a dependency group (NU5128) — a template package ships no assemblies"
pass "nuspec: readme, MIT license, repository url, no dependency group"

step "Package installs and generates"
dotnet new uninstall . >/dev/null 2>&1 || true
dotnet new install "$nupkg" >/dev/null
dotnet new bitcrafter-editorconfig -o "$WORK/pkg" >/dev/null
require_file "$WORK/pkg/.editorconfig"
dotnet new uninstall bitcrafter-cli-templates >/dev/null 2>&1 || true
pass "installed from the .nupkg and generated output"

printf '\nAll template checks passed.\n'
