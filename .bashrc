# 20261218 Kirby
# shellcheck shell=bash disable=SC1090,SC1091,SC2009


if [[ ! $- == *i* ]]
then
    export COLUMNS=80
fi


##################################################
# SETUP PATH
##################################################
export HOME=${HOME:-~}
export oldPATH=$PATH
unset PATH

for i in \
    $HOME/.local/bin \
    $HOME/bin \
    $HOME/scripts \
    $HOME/perl5/bin \
    /opt/homebrew/bin \
    /opt/homebrew/sbin \
    /opt/homebrew/libexec \
    /home/linuxbrew/.linuxbrew/bin \
    /home/linuxbrew/.linuxbrew/sbin \
    /home/linuxbrew/.linuxbrew/libexec \
    /opt/local/bin \
    /opt/local/sbin \
    /opt/local/libexec \
    /usr/pkg/bin \
    /usr/pkg/sbin \
    /usr/pkg/libexec \
    /opt/pkg/bin \
    /opt/pkg/sbin \
    /opt/pkg/libexec \
    /bin \
    /usr/bin \
    /sbin \
    /usr/sbin \
    /usr/libexec \
    /usr/local/bin \
    /usr/local/sbin
do
    [[ -d "$i" ]] && export PATH="${PATH:+${PATH}:}${i}"
done

IFS=: read -ra dirs <<< "$oldPATH"
for i in "${dirs[@]}"
do
    if [[ ":$PATH:" != *":$i:"* ]]
    then
        PATH="${PATH}:${i}"
    fi
done

##################################################
# SETUP LD_LIBRARY_PATH
##################################################
export oldLD_LIBRARY_PATH=$LD_LIBRARY_PATH

newldpath="/lib64:/usr/lib64:/lib:/usr/lib"
if [[ -e /etc/ld.so.conf ]]
then
    while IFS= read -r i
    do
        newldpath="${newldpath}:${i}"
    done < <(grep -hE '^/' /etc/ld.so.conf /etc/ld.so.conf.d/* 2>/dev/null)
fi
for i in \
    $HOME/.local/lib64 \
    $HOME/.local/lib \
    /opt/homebrew/lib64 \
    /opt/homebrew/lib \
    /opt/local/lib64 \
    /opt/local/lib \
    /usr/pkg/lib64 \
    /usr/pkg/lib
do
    [[ -d "$i" ]] && newldpath="$newldpath:$i"
done
export LD_LIBRARY_PATH=$newldpath

##################################################
# ENV VARS
##################################################
export USER=${USER:-$LOGNAME}

if [[ "$USER" == "root" ]] \
|| [[ "$USER" == "Administrator" ]]
then
    #umask 022
    umask 077
else
    umask 077
fi

export VISUAL=vi
export EDITOR=vi

if [[ -d /opt/homebrew ]]
then
    eval "$(PATH=/usr/bin:/bin /opt/homebrew/bin/brew shellenv bash |grep -v 'export PATH=')"
fi

if [[ -d "${HOME}/perl5" ]]
then
    export PERL5LIB="${HOME}/perl5/lib/perl5${PERL5LIB:+:${PERL5LIB}}"
    export PERL_LOCAL_LIB_ROOT="${HOME}/perl5${PERL_LOCAL_LIB_ROOT:+:${PERL_LOCAL_LIB_ROOT}}"
    export PERL_MB_OPT="--install_base \"${HOME}/perl5\""
    export PERL_MM_OPT="INSTALL_BASE=${HOME}/perl5"
fi

##################################################
# ALIASES
##################################################
# FreeBSD's grep says "BSD grep, GNU compatible", and takes these too. No
# space at the end: that would alias-expand the next word, the pattern, so
# "grep free file" ran the free alias's command line
if grep --version 2>&1 |grep -q GNU
then
    alias grep='grep --color=auto -a'
    alias egrep='grep -E --color=auto -a'
fi

if cp --help -v >/dev/null 2>&1 \
&& mv --help -v >/dev/null 2>&1 \
&& rm --help -v >/dev/null 2>&1
then
    alias cp="cp -v"
    alias mv="mv -v"
    alias rm="rm -v"
elif [[ -f /opt/homebrew/bin/gcp ]] \
&&   [[ -f /opt/homebrew/bin/gmv ]] \
&&   [[ -f /opt/homebrew/bin/grm ]]
then
    alias cp="/opt/homebrew/bin/gcp -v"
    alias mv="/opt/homebrew/bin/gmv -v"
    alias rm="/opt/homebrew/bin/grm -v"
elif [[ -f /usr/local/bin/gcp ]] \
&&   [[ -f /usr/local/bin/gmv ]] \
&&   [[ -f /usr/local/bin/grm ]]
then
    alias cp="/usr/local/bin/gcp -v"
    alias mv="/usr/local/bin/gmv -v"
    alias rm="/usr/local/bin/grm -v"
elif [[ -f /opt/local/bin/gcp ]] \
&&   [[ -f /opt/local/bin/gmv ]] \
&&   [[ -f /opt/local/bin/grm ]]
then
    alias cp="/opt/local/bin/gcp -v"
    alias mv="/opt/local/bin/gmv -v"
    alias rm="/opt/local/bin/grm -v"
else
    unalias cp >/dev/null 2>&1
    unalias mv >/dev/null 2>&1
    unalias rm >/dev/null 2>&1
fi

alias ll='"ls" -Fl'
alias l='"ls" -1AF'
if /bin/ls -FAbd --color=never / >/dev/null 2>&1
then
    alias ls='ls -FAb --color=never'
elif /bin/ls -FAbd >/dev/null 2>&1
then
    alias ls='ls -FAb'
else
    alias ls='ls -FA'
fi
alias dusk='du -sk * |sort -k1 -n'
alias myltrace='ltrace -Sif'
alias mystrace='strace -yy -s 1024 -a 80 -f -v -y'

alias ifsd="export IFS=$' \t\n'"
alias ifsn="export IFS=$'\n'"

if [[ $(uname -s) =~ BSD ]]
then
    alias psa='ps auxwww'
elif ps -eww -o user,pid,ppid,pgid,stat,tty,nice,pcpu,pmem,stime,command >/dev/null 2>&1
then
    alias psa='ps -eww -o user,pid,ppid,pgid,stat,tty,nice,pcpu,pmem,stime,command'
elif ps -axwww -o user,pid,ppid,%cpu,%mem,vsz,rss,tt,stat,start,etime,time,command >/dev/null 2>&1
then
    alias psa='ps -axwww -o user,pid,ppid,%cpu,%mem,vsz,rss,tt,stat,start,etime,time,command'
else
    alias psa='ps -ef'
fi
alias pslxc='ps -eww -o lxc,cgroup,user,pid,ppid,nice,pcpu,pmem,command'

alias sc='systemctl -l --no-pager'
alias jc='journalctl -xa --no-pager'
alias s='sudo'
alias si='sudo -i'
alias tidyperl='perltidy -ce -l=240'
alias zrm='scrub -S -pfillzero -f'
command -v vim >/dev/null 2>&1 && alias vi=vim
command -v rdap >/dev/null 2>&1 && alias whois='rdap'

##################################################
function mynmap
{
    local tmpd=$(mktemp -d)
    local mydate=$(date +'%Y%m%d%H%M')
    mkbanner "Report in ${tmpd}" "=" yellow
    nmap -vvv -O -R -T4 -Pn --open \
        --script-timeout 30s \
        -sT -sU -pU:53,111,161,443,500,4500,1194,51820,T:0-65535 \
        -sV --version-all \
        --script "(safe or info or external or discovery) and not broadcast" \
        --stats-every 1m \
        -oN ${tmpd}/nmap-${mydate}.nmap \
        -oG ${tmpd}/nmap-${mydate}.ngrep \
        -oX ${tmpd}/nmap-${mydate}.xml \
        "$@"
    cat ${tmpd}/nmap-${mydate}.nmap
    mkbanner "Report in ${tmpd}" "=" yellow
}

##################################################
# Usage: mkbanner [text] [char] [color]
# color: black|red|green|yellow|blue|magenta|cyan|white (always bold)
function mkbanner()
{
    local display="${1:-}"
    local chars="${2:-#}"
    local color="${3:-}"
    local on='' off=''
    local count
    case "$color" in
        '')      ;;
        black)   on=$'\e[30;1m' ;;
        red)     on=$'\e[31;1m' ;;
        green)   on=$'\e[32;1m' ;;
        yellow)  on=$'\e[33;1m' ;;
        blue)    on=$'\e[34;1m' ;;
        magenta) on=$'\e[35;1m' ;;
        cyan)    on=$'\e[36;1m' ;;
        white)   on=$'\e[37;1m' ;;
        *)       echo "mkbanner: unknown color '$color'" >&2 ;;
    esac
    [[ -n "$on" ]] && off=$'\e[0m'
    count=$(echo "$display" |wc -c |awk '{print $1}')
    local printnum=$(( ( ${COLUMNS:-$(tput cols)} / 2 ) - ( count / 2 ) - 2 ))

    printf '%s' "$on"
    printf '%*s' $printnum ' '|tr ' ' "$chars"
    echo -n "  $display  "
    printf '%*s' $printnum ' '|tr ' ' "$chars"
    printf '%s\n' "$off"
}

##################################################

if [[ $- == *i* ]] \
&& [[ -e ~/.bash_int ]]
then
    . ~/.bash_int
fi


##################################################
true

# Added by LM Studio CLI (lms)
export PATH="$PATH:/Users/mkirby/.lmstudio/bin"
# End of LM Studio CLI section


# Added by LM Studio CLI (lms)
export PATH="$PATH:/Users/mkirby/.lmstudio/bin"
# End of LM Studio CLI section

