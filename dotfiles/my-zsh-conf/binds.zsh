bindkey "^[;" forward-word # Ctrl+; to complete go forward a word in order to complete the next word from suggestions
# Shift+Space: Ghostty/Rex send the modifyOtherKeys form (CSI 27;2;32~) so nvim can tell it apart; in the shell it's just a space
bindkey -s '^[[27;2;32~' ' '
