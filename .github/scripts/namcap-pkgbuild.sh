#!/usr/bin/env bash
set -euo pipefail

shopt -s nullglob
summary="${GITHUB_STEP_SUMMARY:-}"
report=$(mktemp)
errors=0
# namcap output: "PKGBUILD (pkgname) E: msg" (W: = warning; "Error:" = fatal)
error_re='^PKGBUILD \([^)]+\) +E: '

# PR: touched packages only; push: all
if [[ -n "${HEAD_SHA:-}" ]]; then
	touched=$(git -c safe.directory="$PWD" diff --name-only --diff-filter=ACMR "$BASE_SHA" "$HEAD_SHA" -- '*/PKGBUILD' | sort -u)
	[[ -n "$touched" ]] && mapfile -t pkgbuilds <<<"$touched"
else
	pkgbuilds=(*/PKGBUILD)
fi

for p in "${pkgbuilds[@]}"; do
	pkgdir=$(dirname "$p")
	mapfile -t lines < <(
		cd "$pkgdir" || exit
		namcap PKGBUILD 2>&1 || true
	)
	[[ "${#lines[@]}" -eq 0 ]] && continue
	{
		echo "### namcap: ${pkgdir}"
		echo '```'
		printf '%s\n' "${lines[@]}"
		echo '```'
	} | tee -a "$report"
	for line in "${lines[@]}"; do
		[[ -z "$line" ]] && continue
		level=warning
		[[ "$line" =~ $error_re || "$line" == Error:* ]] && {
			level=error
			errors=1
		}
		echo "::$level file=${pkgdir}/PKGBUILD::namcap: ${line}"
	done
done

if [[ ! -s "$report" ]]; then
	echo "namcap: no issues"
else
	[[ -z "$summary" ]] || cat "$report" >>"$summary"
fi
.github/scripts/pr-comment.sh '<!-- namcap-pkgbuild -->' "$report"

# errors fail PRs only
if [[ -n "${HEAD_SHA:-}" && $errors -eq 1 ]]; then
	exit 1
fi
