# shellcheck shell=bash disable=SC2154,SC2155  # sourced by catppuccin-tmux, which defines thm_* and get_tmux_option
show_jira_counts() {
  local index=$1
  local icon="$(get_tmux_option "@catppuccin_jira_counts_icon" "🎫")"
  local color="$(get_tmux_option "@catppuccin_jira_counts_color" "$thm_blue")"
  local text="$(get_tmux_option "@catppuccin_jira_counts_text" "#($(get_tmux_option "@jira-views-dir")/scripts/jira-counts.sh)")"

  local module=$( build_status_module "$index" "$icon" "$color" "$text" )

  echo "$module"
}
