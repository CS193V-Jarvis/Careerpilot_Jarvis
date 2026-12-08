#!/bin/zsh
# Symlink PM team skills and agents into ~/.claude so they work in every project.
set -e
here="${0:A:h}"
mkdir -p ~/.claude/skills ~/.claude/agents
for d in "$here"/skills/*/; do
  name=$(basename "$d")
  target=~/.claude/skills/$name
  if [ -e "$target" ] && [ ! -L "$target" ]; then echo "skip $name: a real folder already exists at $target"; continue; fi
  ln -sfn "${d%/}" "$target" && echo "skill  $name"
done
for f in "$here"/agents/*.md; do
  name=$(basename "$f")
  target=~/.claude/agents/$name
  if [ -e "$target" ] && [ ! -L "$target" ]; then echo "skip $name: a real file already exists at $target"; continue; fi
  ln -sfn "$f" "$target" && echo "agent  ${name%.md}"
done
