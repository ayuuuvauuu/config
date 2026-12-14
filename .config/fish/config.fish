# Shell behavior
set -U fish_greeting ""
set -g fish_key_bindings fish_vi_key_bindings
set -gx fish_cursor_insert block

# Theme: Quiet Punch — bright neutral, electric lime git, gold arrow, red errors
set -g hydro_color_pwd f4f4f5       # bright neutral — path
set -g hydro_color_git a3e635       # electric lime — git status
set -g hydro_color_prompt ffb020    # gold — prompt arrow
set -g hydro_color_error ff4d6d     # vivid red — errors
set -g hydro_color_duration a1a1aa  # gray — slow commands
set -g hydro_color_start a1a1aa
set -g hydro_symbol_prompt ❯
set -g hydro_multiline true
set -g fish_prompt_pwd_dir_length 10
set -g hydro_fetch true             # keep ahead/behind counts fresh (async)
set -g hydro_cmd_duration_threshold 500

# Key bindings
bind -M insert ctrl-backspace backward-kill-path-component
bind ctrl-backspace backward-kill-path-component
bind -M visual ctrl-backspace backward-kill-path-component

# FZF
# set fzf_fd_opts --no-ignore
set -gx fzf_fd_opts --hidden --no-ignore

# Environment: locale, editors, terminal
set -gx LANG "en_US.UTF-8"
set -gx EDITOR nvim
set -gx GIT_EDITOR vim
# set -gx RUSTC_WRAPPER "/usr/bin/sccache" use only for old pc
set -gx TERMINAL foot
set -gx TERM foot

# Aliases: file listing
alias l "eza --icons=always --git"
alias la "eza -all --icons=always --git"
alias ll "eza -l --icons=always --git"
alias lla "ll -A"

# Aliases: editing and git
alias nv "nvim"
alias g git
alias lz lazygit

# Aliases: apps and tools
alias bat "bat -p"
# alias pdf "MESA_GL_VERSION_OVERRIDE=2.1 MESA_GLSL_VERSION_OVERRIDE=330 sioyek"
alias pdf "sioyek"
alias ff "sway --unsupported-gpu"
alias gpu "__NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia"

# Aliases: clear screen
alias cl "clear"
alias c "clear"

# Aliases: opencode
alias opc "opencode"
alias opcl "opencode session list"

# Aliases: art
alias 1 'arttime --nolearn -a stars -t "You are Destained for Greatness." --ac 0 -g "7m;60m;loop4"'
# alias 2 'arttime --nolearn -a unix -g "60m;loop10"'

# Functions: opencode
function opcr
    opencode run -m opencode/crouton-alpha-free $argv
end

function opcs
    opencode mini --session $argv
end

# Functions: utilities
function nmtui
    env NEWT_COLORS_FILE=$HOME/.config/nmtui/colors \
        NMT_NEWT_COLORS_FILE=$HOME/.config/nmtui/colors \
        /usr/bin/nmtui $argv
end

function t
    tmux $argv
end

function n
    set tmp (mktemp -t "yazi-cwd.XXXXXX")
    yazi $argv --cwd-file="$tmp"
    if set cwd (cat -- "$tmp"); and [ -n "$cwd" ]; and [ "$cwd" != "$PWD" ]
        cd -- "$cwd"
    end
    rm -f -- "$tmp"
end

# PATH (order preserved)
set -gx PATH bin $PATH
set -U fish_user_paths /home/ayu/.cargo/bin
set -gx PATH $HOME/.npm/bin $PATH
set -gx PATH /usr/local/go/bin $PATH
set -gx PATH /home/ayu/.local/share/nvim/mason/bin $PATH
set -gx PATH /home/ayu/Public/zulu21.46.19-ca-jdk21.0.9-linux_x64/bin $PATH
set -gx PATH /home/ayu/Public/gradle-9.5.1/bin $PATH
set -gx PATH $HOME/go/bin $PATH
set -gx PATH ~/.local/bin/ $PATH
set -gx ANDROID_HOME /opt/android-sdk # Or your manual path
set -gx PATH $ANDROID_HOME/bin $PATH
set -gx PATH $ANDROID_HOME/platform-tools $PATH

# Anthropic local API
set -Ux ANTHROPIC_BASE_URL "http://localhost:8080"
set -Ux ANTHROPIC_AUTH_TOKEN "test"

# Tool init
zoxide init fish --hook pwd | source
fish_add_path /home/ayu/.opencode/bin

# Package manager: snapshot reminder before install/remove
function __snap_remind -a name
    echo
    echo "  ┌──────────────────────────────────────────┐"
    echo "  │         TAKE A SNAPSHOT FIRST!           │"
    echo "  └──────────────────────────────────────────┘"
    echo "  snapper -c root create -d \"before $name\" && limine-snapper-sync"
    echo
end

function pacman
    switch "$argv[1]"
        case -S -U -R -Syu -Syyu
            __snap_remind pacman
    end
    command sudo pacman $argv
end

function paru
    switch "$argv[1]"
        case -S -U -R -Syu -Syyu
            __snap_remind paru
    end
    command paru $argv
end

function sudo
    if test (count $argv) -ge 2
        switch "$argv[1]"
            case pacman
                switch "$argv[2]"
                    case -S -U -R -Syu -Syyu
                        __snap_remind pacman
                end
            case paru
                switch "$argv[2]"
                    case -S -U -R -Syu -Syyu
                        __snap_remind paru
                end
        end
    end
    command sudo $argv
end

# Autostart Sway on TTY login
if not set -q WAYLAND_DISPLAY; and not set -q DISPLAY; and string match -q '/dev/tty*' (tty)
    # ~/.config/fish/config.fish, before `exec sway`
    set -gx WLR_DRM_DEVICES /dev/dri/card1:/dev/dri/card0
    exec sway --unsupported-gpu 2>/var/tmp/sway-last.log
    # exec sway --unsupported-gpu
end
