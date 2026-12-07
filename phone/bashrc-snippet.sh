# Interactive SSH logins open herdr (not exec: detaching or a crash drops you to a normal shell).
if [[ $- == *i* && -n $SSH_TTY && -z $HERDR_ENV ]] && command -v herdr >/dev/null; then
  herdr
fi
