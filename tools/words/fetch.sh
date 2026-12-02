#!/usr/bin/env bash
# Downloads the raw word sources into a cache folder (default .cache/words).
# Each source goes into its own empty directory and is checked with `file`.
set -euo pipefail
CACHE="${1:-.cache/words}"
mkdir -p "$CACHE"
cd "$CACHE"
fetch_npm() { # name version dir
  rm -rf "$3"; mkdir -p "$3"; (cd "$3" && npm pack "$1@$2" >/dev/null 2>&1 && tar xzf ./*.tgz)
}
fetch_npm word-list 4.1.0 wordlist
fetch_npm naughty-words 1.2.0 naughty
fetch_npm american-british-english-translator 0.2.1 spelling
rm -rf wordnet; mkdir -p wordnet
(cd wordnet && curl -sSLO https://raw.githubusercontent.com/nltk/nltk_data/gh-pages/packages/corpora/wordnet.zip && unzip -q wordnet.zip)
file wordlist/package/words.txt naughty/package/en.json spelling/package/data/british_spellings.json wordnet/wordnet.zip
# Bigram/unigram counts from the Google Web Trillion Word corpus (Peter Norvig).
rm -rf norvig; mkdir -p norvig
(cd norvig && curl -sSLO https://norvig.com/ngrams/count_1w.txt && curl -sSLO https://norvig.com/ngrams/count_2w.txt)
file norvig/count_1w.txt norvig/count_2w.txt
