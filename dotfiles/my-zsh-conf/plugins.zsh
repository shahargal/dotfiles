# if ! $IS_REMOTE; then
# 	zinit ice wait lucid
# 	zinit light MichaelAquilina/zsh-auto-notify
# fi

# ---------------------------
#		  atuin (history search)
# ---------------------------
# Turbo-loaded after zsh-fzf-history-search and zsh-vi-mode init, so atuin owns ^R
if command -v atuin &> /dev/null; then
	zinit ice wait lucid nocd id-as'atuin-init' atload'eval "$(atuin init zsh --disable-up-arrow)"'
	zinit light zdharma-continuum/null
fi
