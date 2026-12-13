#!/bin/sh
# Syntax- und Grobprüfung aller Luau-Dateien (Roblox-Globale werden ignoriert)
ANALYZE=${LUAU_ANALYZE:-/home/user/luau-lang/luau/build/luau-analyze}
for f in $(find src tests -name "*.luau"); do
	$ANALYZE "$f" 2>&1 | grep -v "Unknown global\|Unknown require\|Unknown type\|unknown type\|Cannot add property\|Key '.*' not found\|Type '.*' could not be converted\|is not a table\|not have key\|Unknown property\|Type function\|nil\b.*could not\|Cannot call a value\|only has" | grep -v "^$"
done
