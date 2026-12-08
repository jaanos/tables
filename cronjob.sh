#!/bin/bash

# Download all sites in parallel (each site is still crawled sequentially,
# with its own wait), then commit sequentially to avoid git lock conflicts.
#
# Daily (quick) run, in two passes per site:
#   1. refresh only the HTML pages (these are the only files that change),
#   2. fetch files that do not exist locally yet (no requests for existing ones).
# Sunday (full) run: check every file for changes.

if [ "$(date +%u)" = 7 ] || [ "$1" = full ]; then
	FULL=1
fi

# Links that are known to be dead (404) on the servers; skipped in the daily
# run, but still checked in the full run in case they appear.
DEAD='/pub/planes49/(autgp/|plane/(134[2-7]|hughes)/)'

# mirror WAIT URL...
mirror() {
	local wait=$1
	shift
	if [ "$FULL" ]; then
		wget --mirror --no-if-modified-since --no-parent --wait="$wait" "$@"
	else
		wget --mirror --no-if-modified-since --no-parent --wait="$wait" -A '*.html,*.htm' --reject-regex="$DEAD" "$@"
		wget -r -l inf -nc --no-parent --wait="$wait" --reject-regex="$DEAD" "$@"
	fi
}

fetch_aeb() {
	mirror 5 \
		https://aeb.win.tue.nl/graphs/ \
		https://aeb.win.tue.nl/drg/drgtables.html
}

#fetch_williford() {
#	mirror 1 \
#		https://www.uwyo.edu/jwilliford/files/data/qprim3table.html \
#		https://www.uwyo.edu/jwilliford/files/data/tableqbip4.html \
#		https://www.uwyo.edu/jwilliford/files/data/tableqbip5.html
#	sed -r -i -e "s/\r//" qpoly/qprim3table.html
#	sed -r -i -e "s/\r//" qpoly/tableqbip4.html
#	sed -r -i -e "s/\r//" qpoly/tableqbip5.html
#}

fetch_moorhouse() {
	mirror 1 \
		https://ericmoorhouse.org/pub/planes/ \
		https://ericmoorhouse.org/pub/planes16/ \
		https://ericmoorhouse.org/pub/planes25/ \
		https://ericmoorhouse.org/pub/planes27/ \
		https://ericmoorhouse.org/pub/planes32/ \
		https://ericmoorhouse.org/pub/planes49/ \
		https://ericmoorhouse.org/pub/genpoly/
	for f in ericmoorhouse.org/pub/planes49/plane/*.*; do
		[ -f "$f" ] && mv "$f" "${f%.*}/index.html"
	done
	f="ericmoorhouse.org/pub/planes49/nsrvpz.asp?filename=\\sample.txt"
	[ -f "$f" ] && mv "$f" ericmoorhouse.org/pub/planes49/nsrvpz.asp
}

fetch_aeb > aeb.log 2>&1 &
#fetch_williford > williford.log 2>&1 &
fetch_moorhouse > moorhouse.log 2>&1 &
wait

DATE=$(date "+%Y-%m-%d")

git add aeb.win.tue.nl
git commit -m "Update $DATE" --author "Andries E. Brouwer <aeb@cwi.nl>"

#git add www.uwyo.edu
#git commit -m "Update $DATE" --author "Jason S. Williford <jwillif1@uwyo.edu>"

git add ericmoorhouse.org
git commit -m "Update $DATE" --author "G. Eric Moorhouse <moorhous@uwyo.edu>"

git push
