# Links the tracked config from the store into the default config dir.
# Any other CLAUDE_CONFIG_DIR, such as dispatch's, keeps its own config.

config=$1

[ "$CLAUDE_CONFIG_DIR" = "$HOME/.claude" ] || exit 0

# skills/ stays a real directory: Claude writes skills/synced/ and skills/.trash/ into it.
mkdir --parents "$CLAUDE_CONFIG_DIR/skills"

ln --symbolic --force --no-dereference \
  "$config/CLAUDE.md" "$config/settings.json" "$config/rules" "$CLAUDE_CONFIG_DIR/"

# Unlinked first, so a skill the config no longer has goes too.
find "$CLAUDE_CONFIG_DIR/skills" -maxdepth 1 -type l -lname '/nix/store/*' -delete
ln --symbolic --force --no-dereference "$config"/skills/* "$CLAUDE_CONFIG_DIR/skills/"
