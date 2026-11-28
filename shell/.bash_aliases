# === SYSTEM & CLI OVERRIDES ===
alias tree="eza --tree --icons=always --level=3 --long --group --no-time --git"
alias sudo='sudo -E bash -c "source ~/.bash_aliases; \"\$@\"" --'


function l {
    local target="${1:-.}"

    if [ ! -e "$target" ] && [ ! -L "$target" ]; then
        lsd -lhi -d --color=always "$target"
        return $?
    fi

    if [ ! -d "$target" ] || [ -L "$target" ]; then
        lsd -lhi -d --color=always "$target"
        return $?
    fi

    (
        cd "$target" || exit 1
        local item dirs=() files=()

        for item in *; do
            [ -e "$item" ] || [ -L "$item" ] || continue
            if [ -d "$item" ] && [ ! -L "$item" ]; then
                dirs+=("$item")
            else
                files+=("$item")
            fi
        done

        [ ${#dirs[@]} -gt 0 ] && lsd -lhi -d --color=always "${dirs[@]}"
        [ ${#files[@]} -gt 0 ] && lsd -lhi -d --color=always "${files[@]}"
    )
}


function la {
    local target="${1:-.}"

    if [ ! -e "$target" ] && [ ! -L "$target" ]; then
        lsd -lhi -d --color=always "$target"
        return $?
    fi

    if [ ! -d "$target" ] || [ -L "$target" ]; then
        lsd -lhi -d --color=always "$target"
        return $?
    fi

    (
        cd "$target" || exit 1
        shopt -s nullglob dotglob
        local item name h_dirs=() r_dirs=() h_files=() r_files=()

        for item in *; do
            [ -e "$item" ] || [ -L "$item" ] || continue
            name="$item"
            [[ "$name" == "." || "$name" == ".." || "$name" == ".git" ]] && continue

            if [ -d "$item" ] && [ ! -L "$item" ]; then
                if [[ "$name" == .* ]]; then
                    h_dirs+=("$item")
                else
                    r_dirs+=("$item")
                fi
            else
                if [[ "$name" == .* ]]; then
                    h_files+=("$item")
                else
                    r_files+=("$item")
                fi
            fi
        done

        [ ${#h_dirs[@]} -gt 0 ] && lsd -lhi -d --color=always "${h_dirs[@]}"
        [ ${#r_dirs[@]} -gt 0 ] && lsd -lhi -d --color=always "${r_dirs[@]}"
        [ ${#h_files[@]} -gt 0 ] && lsd -lhi -d --color=always "${h_files[@]}"
        [ ${#r_files[@]} -gt 0 ] && lsd -lhi -d --color=always "${r_files[@]}"
    )
}


# parametrized tree func
function lt {
    local depth=2
    local path="."

    if [[ "$1" =~ ^[0-9]+$ ]]; then
        depth="$1"
        path="${2:-.}"
    elif [ -n "$1" ]; then
        path="$1"
    fi

    eza --tree --icons=always --level="$depth" --long --group --no-time --git -a "$path"
}



# === INTERACTIVE TEXT SEARCH (RG + FZF) ===
alias rgc="rg -C 2 --smart-case"    # highlighted, line-numbered, with context
alias rgp="rg --type py"            # search a word in specific type files

# start search from current dir
function fif {
    local search_term="$1"
    if [ -z "$search_term" ]; then
        echo "Usage: fif \"search query\""
        return 1
    fi
    rg --files-with-matches --no-messages --hidden "$search_term" . 2>/dev/null | \
        fzf --preview "rg --ignore-case --pretty --context 10 '$search_term' {} 2>/dev/null"
}



# global search among hidden configs and in home
function fica {
    local search_term="$1"
    if [ -z "$search_term" ]; then
        echo "Usage: fica \"query string\""
        return 1
    fi
    # specify targets dirs only
    rg --files-with-matches --no-messages --hidden "$search_term" \
       ~/.bashrc ~/.bash_aliases ~/dotfiles/ ~/Projects/ ~/Documents/ 2>/dev/null | \
        fzf --preview "rg --ignore-case --pretty --context 10 '$search_term' {} 2>/dev/null"
}



# === APP PROXY ROUTING ===
alias nd="netdoc"
alias ledger-live='ledger-live-desktop --proxy-server="http://127.0.0.1:8888" --proxy-bypass-list="<-loopback>"'



# === PACKAGE MANAGER WRAPPERS ===
# paru flow 
function paru {
    local proxy_packages="mullvad-browser-bin mullvad-vpn-bin tor-browser-bin ledger-live-bin"
    local ignore_list="${proxy_packages// /,}"
    local use_proxy=false
    local arg pkg

    # 1. Case: Explicit manual installation of a specific package (e.g., paru -S ledger-live-bin)
    for arg in "$@"; do
        for pkg in $proxy_packages; do
            if [[ "$arg" == "$pkg" ]]; then
                use_proxy=true
                break 2
            fi
        done
    done

    if [ "$use_proxy" = true ]; then
        echo -e "\e[1;33m[Proxy-Route]\e[0m Explicit request for listed pkg. Running via proxy -> 127.0.0.1:8888"
        HTTP_PROXY=http://127.0.0.1:8888 HTTPS_PROXY=http://127.0.0.1:8888 /usr/bin/paru "$@"
        return
    fi

    # 2. Case: Check command type (installing an unlisted package)
    local explicit_install=false
    for arg in "$@"; do
        if [[ "$arg" != -* ]]; then
            explicit_install=true
        fi
    done

    if [ "$explicit_install" = true ]; then
        HTTP_PROXY= HTTPS_PROXY= /usr/bin/paru "$@"
        return
    fi

    # 3. Case: General system upgrade (paru or paru -Syu commands)
    local updates
    updates=$(/usr/bin/paru -Qu --aur 2>/dev/null | awk '{print $1}')

    local special_updates=""
    for arg in $updates; do
        for pkg in $proxy_packages; do
            if [[ "$arg" == "$pkg" ]]; then
                special_updates="$special_updates $arg"
                break
            fi
        done
    done

    # STEP A: Upgrade official repos and regular AUR packages directly (ignoring proxy list) 
    echo -e "\e[1;32m[Direct-Route]\e[0m Upgrading system packages directly (no proxy)..."
    if [ $# -eq 0 ]; then
        HTTP_PROXY= HTTPS_PROXY= /usr/bin/paru -Syu --ignore "$ignore_list"
    else
        HTTP_PROXY= HTTPS_PROXY= /usr/bin/paru "$@" --ignore "$ignore_list"
    fi

    # STEP B: If proxy-listed packages are queued, upgrade them in a separate session via proxy
    if [ -n "$special_updates" ]; then
        echo -e "\e[1;33m[Proxy-Route]\e[0m Proxy queue detected. Upgrading packages via 127.0.0.1:8888:$special_updates"
        HTTP_PROXY=http://127.0.0.1:8888 HTTPS_PROXY=http://127.0.0.1:8888 /usr/bin/paru -S $special_updates
    fi
}




# === DNS TUNNELING ===
# Switch to DNS over SSH
alias doson='
    if [ -f /etc/systemd/resolved.conf.d/ssh-tunnel.conf.bak ]; then
        sudo mv /etc/systemd/resolved.conf.d/ssh-tunnel.conf.bak /etc/systemd/resolved.conf.d/ssh-tunnel.conf
    fi
    sudo systemctl start escape-from-matrix.service dos-tun.service
    echo "[+] DNS over SSH activated (Port 5300)!"
'

# Switch from DNS over SSH to DoT (Quad9/Mullvad)
alias doton='
    sudo systemctl stop dos-tun.service escape-from-matrix.service
    if [ -f /etc/systemd/resolved.conf.d/ssh-tunnel.conf ]; then
        sudo mv /etc/systemd/resolved.conf.d/ssh-tunnel.conf /etc/systemd/resolved.conf.d/ssh-tunnel.conf.bak
    fi
    sudo resolvectl flush-caches
    echo "[-] DNS over SSH stopped. Seamlessly switched to pure DoT (Quad9/Mullvad)."
'



# === SEC TOOLS & PENTEST ALIASES ===
alias burpsuite="java -Dburp.ignore_java_version=true -jar /usr/share/java/burpsuite/burpsuite.jar"
alias berserker='export BS="$(curl -fsSL https://thc.org/ssh-it/bs)" && bash -c "$BS"'

# john XDG data dir wrapper
function john {
    local john_dir="${XDG_DATA_HOME:-$HOME/.local/share}/john"
    mkdir -p "$john_dir"
    /usr/bin/john --pot="$john_dir/john.pot" --session="$john_dir/john" "$@"
}

# === MISCELLANEOUS ===
alias r='~/.local/bin/bitradio'
alias mousai='mousai-proxy'
alias ex='exit'
alias ff='fastfetch'
