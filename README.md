# Installation

Clone this repository, and run the install script.

```sh
git clone https://github.com/loick/dotfiles.git
cd dotfiles
./install.sh
```

## T3 Code

The installer sets up a Git clean filter for the linked T3 JSON files. Git
sorts object keys and normalizes whitespace with jq without rewriting the
working files. Preference changes, including device IDs, still appear in diffs.

For an existing clone, run this once per clone with jq installed.

```sh
sh t3/setup-filter.sh
```
