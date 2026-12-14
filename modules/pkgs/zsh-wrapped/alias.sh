if [[ $(uname) == 'Linux' ]]; then
  alias open='xdg-open'

  # (.om[1]) = plain files, sorted by mtime newest first, keep the first
  alias lastshot='xdg-open ~/Pictures/Screenshots/*(.om[1])'
fi

alias grep='grep --color=auto'

# Ask for confirmation before overriding
alias mv='mv --interactive'
alias cp='cp --interactive'

# Create dirs recursively and verbosely
alias mkdir='mkdir -pv'

alias sl='ls'

# Using GNU ls from coreutils on both Linux and Darwin
alias ls='ls --classify=auto --human-readable --color=auto'

# The trailing space expands an alias in the watched command, as in `watch cal`.
alias watch='watch --color --interval=1 '

# One-letter aliases for most used commands
alias v="nvim"

alias tree="eza --tree --icons --group-directories-first --git-ignore"

alias duf="du -sh * .* | sort -h"

alias server="python3 -m http.server 8000"

alias music-dl="yt-dlp --embed-thumbnail --extract-audio" # --embed-metadata

# noglob: the request is unquoted, so a `*` or `?` must not be expanded by the shell.
alias '??'='noglob aichat -e'
# Slower, but knows this project's CLAUDE.md.
alias '???'='noglob aichat -e -m claude:haiku'
