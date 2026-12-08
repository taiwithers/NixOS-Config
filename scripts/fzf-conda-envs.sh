#!/usr/bin/env bash

set -euo pipefail

fetch_conda() {
  conda_opts=("conda" "mamba" "micromamba")
  for conda in "${conda_opts[@]}"; do
    # check if the conda command exists
    # it may not be an executable file, hence `type`
    # if not found, `type` prints to stderr, so /dev/null
    if [[ $(type "$conda" 2>/dev/null) ]]; then
      conda_command=$conda
      echo "$conda"
      exit 0
    fi
  done
  exit 1
}

fzf-conda-envs() {
  # modified from https://github.com/junegunn/fzf/wiki/examples#conda-activate-for-bash
  conda_command=$(fetch_conda)

  # get environment list; remove the headers, currently active indicator, and the base
  prefixes=$($conda_command env list | sed 's/\*/ /' | sed '1,2d' | rg --invert-match /nix/store)

  # format for fzf
  fzf_entries+=()
  for prefix in $prefixes; do
    name=$(basename "$prefix")

    version_command="$prefix/bin/python --version"
    version_output=$($version_command 2>&1)
    readarray -d " " -t py_version <<<"$version_output"
    version_number=$(echo "${py_version[1]}" | xargs) # trim whitespace

    fzf_entries+=("$name $version_number $prefix\n")
  done

  preview_args=""
  if [[ -x $(command -v pipdeptree) ]]; then
    pipdeptree_command="pipdeptree --python {3}/bin/python --depth 0 --warn silence"
    preview_command="$pipdeptree_command 2>&1 | sed \"s/==/ /;1d\" | column --table"
    preview_args="--preview='$preview_command' --preview-window='right:30%' --preview-label='packages'"
  fi

  # run fzf
  tabular=$(echo -e "${fzf_entries[@]}" | column --table)
  eval "echo '$tabular' | fzf $preview_args --accept-nth 3"
}
fzf-conda-envs
