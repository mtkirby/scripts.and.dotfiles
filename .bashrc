# 20261206 Kirby
# shellcheck shell=bash disable=SC1090,SC1091,SC2009

##################################################
# SETUP PATH
##################################################
export HOME=${HOME:-~}
export oldPATH=$PATH
unset PATH
#export PATH=/bin:/usr/bin:/sbin:/usr/sbin:/usr/libexec:/usr/local/bin:/usr/local/sbin:$HOME/.local/bin:$HOME/bin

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
    umask 022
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
# Interactive setup: shell options, aliases, history, prompt, ssh-agent, terraform.
# Non-interactive shells (ssh host cmd, scp, rsync, scripts that source this file)
# skip it but still get the functions further down. Not indented; it ends at
# "end of interactive setup". Functions that use these aliases (psg uses psa) must
# be defined after that, since bash expands aliases when it reads a function.
if [[ $- == *i* ]]
then

##################################################
# TAGGED JOBS
# run_tag ingest ./fetch_data.sh
# run_tag sync rsync -av /source /dest
# 
# list_tags
# # ingest -> PID 41203 (Running)
# # sync -> PID 41204 (Running)
# 
# kill_tag ingest
##################################################
declare -A TAGGED_JOBS

# Usage: run_tag <tag> <command...>
run_tag() {
    local tag="$1"
    shift
    "$@" &
    TAGGED_JOBS["$tag"]=$!
    echo "Started '$tag' (PID: ${TAGGED_JOBS[$tag]})"
}

# Usage: kill_tag <tag> [signal]
kill_tag() {
    local tag="$1"
    local sig="${2:-TERM}"
    local pid="${TAGGED_JOBS[$tag]}"

    if [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null; then
        kill -s "$sig" "$pid" && echo "Killed '$tag' (PID: $pid)"
        unset "TAGGED_JOBS[$tag]"
    else
        echo "Tag '$tag' not found or process already stopped."
        unset "TAGGED_JOBS[$tag]"
    fi
}

# Usage: list_tags
list_tags() {
    for tag in "${!TAGGED_JOBS[@]}"; do
        local pid="${TAGGED_JOBS[$tag]}"
        if kill -0 "$pid" 2>/dev/null; then
            echo "$tag -> PID $pid (Running)"
        else
            echo "$tag -> PID $pid (Terminated)"
        fi
    done
}

##################################################
if command -v bat >/dev/null 2>&1
then
    if command -v less >/dev/null 2>&1
    then
        export BAT_PAGER="less -RFX"
    fi
    if bat --list-themes 2>&1 |grep -q Catppuccin
    then
        export BAT_THEME='Catppuccin Mocha'
    elif bat --list-themes 2>&1 |grep -q zenburn
    then
        export BAT_THEME='zenburn'
    elif bat --list-themes 2>&1 |grep -q 1337
    then
        export BAT_THEME='1337'
    else
        export BAT_THEME='ansi'
    fi
fi

##################################################
# SHELL OPTS
##################################################
set -o vi         # vi shell mode
set -o pipefail   # if any command in pipefile fails, return failure status
shopt -s dotglob >/dev/null 2>&1
shopt -s checkjobs >/dev/null 2>&1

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
# HISTORY
##################################################
#mytty=`tty` >/dev/null 2>&1
#export SESSION_HIST_DIR="$HOME/.bash_histories"
#[[ ! -d "$SESSION_HIST_DIR" ]] && mkdir "$SESSION_HIST_DIR" >/dev/null 2>&1
#history -w
#history -c
#for histfile in $('ls' -tr "${SESSION_HIST_DIR}"/* 2>/dev/null)
#do
    #history -r "$histfile" >/dev/null 2>&1
#done
#export HISTFILE="$HOME/.bash_histories/$(date +%Y%m%d).$(tty |tr '/' '_')"
export HISTFILE=~/.bash_history
#export HISTTIMEFORMAT="%Y-%m-%d %H:%M:%S # "
export HISTTIMEFORMAT="%Y%m%d.%H:%M:%S# "
export HISTSIZE=100000
export HISTCONTROL=ignoredups:erasedups:ignorespace
shopt -s histappend
shopt -s histverify
shopt -s cmdhist

##################################################
function stopwatch()
{
    # Count up until Ctrl+C, printing a lap time and the split since the
    # previous lap on each Enter.
    # Runs no external commands in its loop. Bash 4+ updates every 0.1s
    # (bash 3 once a second), and bash 5's EPOCHREALTIME keeps whole seconds
    # exact, where SECONDS can make the first one short.
    local start now elapsed time split key oldstty oldtrap tick=1 stop="" lap=1 last=0 icon=""

    if [[ ! -t 0 || ! -t 1 ]]
    then
        echo "FAIL: stopwatch needs a terminal"
        return 1
    fi
    (( BASH_VERSINFO[0] >= 4 )) && tick=0.1
    case "${LC_ALL:-${LC_CTYPE:-$LANG}}" in
        *[Uu][Tt][Ff]-8*|*[Uu][Tt][Ff]8*) icon="⏱  " ;;
    esac

    # Put back the terminal settings and any earlier Ctrl+C trap afterwards
    oldstty="$(stty -g)"
    oldtrap="$(trap -p INT)"
    trap 'stop=1' INT
    # Hide the cursor, and take keys one at a time without echoing them.
    # min 1 makes read -t wait for a key instead of returning at once.
    printf '\033[?25l'
    stty -echo -icanon min 1 time 0

    printf 'Stopwatch started. [Enter] = Lap, [Ctrl+C] = Stop\n'
    # Microseconds, from EPOCHREALTIME (its decimal point varies by locale) or SECONDS
    start="${EPOCHREALTIME//[!0-9]/}"
    [[ -n "$start" ]] || start=$(( SECONDS * 1000000 ))
    while [[ -z "$stop" ]]
    do
        now="${EPOCHREALTIME//[!0-9]/}"
        [[ -n "$now" ]] || now=$(( SECONDS * 1000000 ))
        elapsed=$(( (now - start) / 1000000 ))
        printf -v time '%02d:%02d:%02d' $(( elapsed / 3600 )) $(( elapsed % 3600 / 60 )) $(( elapsed % 60 ))
        # \r goes to the start of the line, \033[K clears the rest of it
        printf '\r\033[K%s%s' "$icon" "$time"
        # Enter reads as an empty key with status 0. Timeouts and Ctrl+C fail.
        if read -r -n 1 -t "$tick" key && [[ -z "$key" ]]
        then
            split=$(( elapsed - last ))
            printf '\r\033[KLap %02d: %s (+%02d:%02d:%02d)\n' "$lap" "$time" \
                $(( split / 3600 )) $(( split % 3600 / 60 )) $(( split % 60 ))
            last=$elapsed
            lap=$(( lap + 1 ))
        fi
    done

    stty "$oldstty"
    printf '\n\033[?25h'
    if [[ -n "$oldtrap" ]]
    then
        eval "$oldtrap"
    else
        trap - INT
    fi
}

##################################################
# PROMPT
##################################################
#Color,Regular Code,Bold/Bright Code
#Black,30m,30;1m
#Red,31m,31;1m
#Green,32m,32;1m
#Yellow,33m,33;1m
#Blue,34m,34;1m
#Magenta,35m,35;1m
#Cyan,36m,36;1m
#White,37m,37;1m

rstcolor='\[\e[0m\]'     # Text Reset

#if [[ "$DESKTOP_SESSION" == "xfce" ]] \
#|| [[ "$OS" == "Windows_NT" ]]

case "$USER" in
    "root")          pscolor='\[\e[93;1;40m\]' ; hcolor='\[\e[30;101m\]' ;;
    "Administrator") pscolor='\[\e[93;1;40m\]' ; hcolor='\[\e[30;101m\]' ;;
    "pgsql")         pscolor='\[\e[92;1;40m\]' ; hcolor='\[\e[30;102m\]' ;;
    *)               pscolor='\[\e[96;1;40m\]' ; hcolor='\[\e[30;106m\]' ;;
esac

mkpromptcmd() {
    local last_status=$?
    #local last_cmd
    local load
    #last_cmd=$(history 1)

    history -a >/dev/null 2>&1

    ERROR_MSG=""
    # error code 130 is from ctrl-c
    #if [[ $last_status -ne 0 && $last_status -ne 130 ]]
    if [[ $last_status -ne 0 ]] \
    && [[ $last_status -ne 130 ]]
    then
        local err_text="${ERR_MAP[$last_status]}"
# disabled because of bash: child setpgid (22926 to 22926): Operation not permitted
#        if [[ -z "$err_text" ]]
#        then
#            if echo "$last_cmd" |grep -qE 'aws |AWS'
#            then
#                err_text="${AWS_ERR_MAP[$last_status]}"
#            elif echo "$last_cmd" |grep -qE 'curl |CURL'
#            then
#                err_text="${CURL_ERR_MAP[$last_status]}"
#            fi
#        fi
        #ERROR_MSG=$(echo -e "\a\033[5;30;1;101m[ERR:$last_status]\033[0m ")
        ERROR_MSG=$(echo -e "\n  \e[0m\a\e[5;30;101m## ERR:${last_status}${err_text} ##\e[0m")
        TAB_TITLE=$(echo -ne "\033]0;❌ ERR:$last_status $USER@$HOSTNAME\007")
    else
        TAB_TITLE=$(echo -ne "\033]0;$USER@$HOSTNAME\007")
    fi
    # minix console doesn't understand the title escape and prints it as text
    [[ "$TERM" == "minix" ]] && TAB_TITLE=''

# disabled because of bash: child setpgid (22926 to 22926): Operation not permitted
#    if [[ "$AWS_PROFILE" != "$myoldawsprofile" ]] \
#    && [[ "$AWS_PROFILE" != "localstack" ]] \
#    && echo "$last_cmd" |grep -qE 'aws |AWS'
#    then
#        myawsrole=$(aws sts get-caller-identity --query 'Arn' --output text 2>/dev/null | cut -d'/' -f2 |cut -d':' -f6 2>/dev/null)
#
#        myawsaccountname=$(aws account get-account-information 2>/dev/null | jq -r '.AccountName' 2>/dev/null)
#
#        PSAWS=$(echo -e "\n\033[93;1;40m  ## ${AWS_PROFILE}: ${myawsrole} @ ${myawsaccountname} @ ${AWS_REGION:-$AWS_DEFAULT_REGION} ##\033[0m ")
#
#        myoldawsprofile="$AWS_PROFILE"
#    fi

    #if [[ "$ihavegit" == "YES" ]] \
    #&& echo "$last_cmd" |grep -qE 'git |GIT'
    #then
    #    dogitps
    #fi

    if [[ -f ~/psalert ]]
    then
        PSALERT=$(echo -e "\033[93;1;40m  ## $(cat ~/psalert) ##\033[0m ")
    else
        PSALERT=''
    fi

    if [[ -e /proc/loadavg ]]
    then
        load=$(awk '{print $1}' /proc/loadavg)
    elif sysctl vm.loadavg >/dev/null 2>&1
    then
        load=$(sysctl vm.loadavg |awk '{print $3}')
    else
        load=$(uptime |awk '{print $10}')
    fi
    #LOAD_INFO=$(echo -e "[L:$load] ")
    LOAD_INFO=$(echo -e "${load}${PSCPUCOUNT} ")

    if [[ ${oldcols:-0} != "${COLUMNS}" ]]
    then
        mycol=${COLUMNS:-55}
        #mycol=$((mycol - 5))
        oldcols=$COLUMNS
        printf -v PSBANNER '%*s' "$mycol" ''
        PSBANNER="${PSBANNER// /-}"
    fi
}

if [[ -e /proc/cpuinfo ]]
then
    PSCPUCOUNT="/$(grep -c -E '^processor' /proc/cpuinfo)"
elif sysctl hw.ncpu 2>/dev/null |grep -q hw.ncpu
then
    PSCPUCOUNT="/$(sysctl -n hw.ncpu)"
else
    PSCPUCOUNT=""
fi

PROMPT_COMMAND=mkpromptcmd

shicon=""
if sysctl machdep.cpu.brand_string 2>/dev/null |grep -q Apple
then
    shicon="🍎"
fi
[[ $HOSTNAME =~ vps ]] && shicon="☁️"
[[ $HOSTNAME =~ hostinger ]] && shicon="☁️"
[[ $HOSTNAME =~ nas ]] && shicon="💾"
[[ $HOSTNAME =~ kali ]] && shicon="🔥"
[[ $HOSTNAME =~ studio ]] && shicon="🍎🏠"
[[ $HOSTNAME =~ nomad ]] && shicon="🍎💻"
[[ $HOSTNAME =~ [rv][123456789]\.mk\.lan ]] && shicon="🔩"

declare -A ERR_MAP >/dev/null 2>&1
ERR_MAP=(
    [1]=":General Error"
    [2]=":Syntax/Command Error"
    [3]=":ESRCH No Such Process"
    [4]=":EINTR Interrupted System Call"
    [5]=":EIO I/O Error"
    [8]=":ENOEXEC Exec Format Error"
    [9]=":EBADF Bad File Descriptor"
    [10]=":ECHILD No Child Processes"
    [12]=":ENOMEM Out Of Memory"
    [13]=":EACCES Permission Denied"
    [14]=":EFAULT Bad Address"
    [15]=":ENOTBLK Block Device Required"
    [16]=":EBUSY Device/Resource Busy"
    [17]=":EEXIST File Exists"
    [18]=":EXDEV Cross-Device Link"
    [19]=":ENODEV No Such Device"
    [20]=":ENOTDIR Not A Directory"
    [21]=":EISDIR Is A Directory"
    [22]=":EINVAL Invalid Arg"
    [23]=":ENFILE File Table Overflow"
    [24]=":EMFILE Too Many Open Files"
    [25]=":ENOTTY Inappropriate ioctl"
    [26]=":ETXTBSY Text File Busy"
    [27]=":EFBIG File Too Large"
    [29]=":ESPIPE Illegal Seek"
    [30]=":EROFS Read-Only File System"
    [31]=":EMLINK Too Many Links"
    [32]=":EPIPE Broken Pipe"
    [33]=":EDOM Numerical Arg Out Of Domain"
    [34]=":ERANGE Numerical Result Out Of Range"
    [126]=":Permission Denied (Exec)"
    [127]=":Command Not Found"
    [128]=":Invalid Exit / Git Error"
    [129]=":SIGHUP (Hangup)"
    [130]=":SIGINT (Ctrl+C)"
    [131]=":SIGQUIT (Ctrl+\)"
    [132]=":SIGILL Illegal Instruction"
    [133]=":SIGTRAP Trace/Breakpoint Trap"
    [134]=":SIGABRT Abort"
    [136]=":SIGFPE Floating Point Exception"
    [137]=":SIGKILL (Kill -9)"
    [139]=":SIGSEGV Segmentation Fault"
    [141]=":SIGPIPE (Broken Pipe)"
    [143]=":SIGTERM (Termination)"
    [255]=":General Runtime Error"
)

declare -A AWS_ERR_MAP >/dev/null 2>&1
# shellcheck disable=SC2034 # used by the commented-out code in mkpromptcmd
AWS_ERR_MAP=(
    [252]=":AWS Invalid Syntax/Parameter"
    [253]=":AWS Invalid Configuration"
    [254]=":AWS Service Error"
)

declare -A CURL_ERR_MAP >/dev/null 2>&1
# shellcheck disable=SC2034 # used by the commented-out code in mkpromptcmd
CURL_ERR_MAP=(
    [6]=":DNS Resolution Error"
    [7]=":Failed Connect"
    [28]=":Timeout"
    [35]=":SSL/TLS Error"
    [45]=":Interface Error"
    [52]=":Empty Reply"
    [56]=":Connection Reset"
)

case "$(uname -s 2>/dev/null)" in
    Linux)
        ERR_MAP[135]=":SIGBUS Bus Error"
        ERR_MAP[110]=":ETIMEDOUT Connection Timed Out"
        ERR_MAP[111]=":ECONNREFUSED Connection Refused"
        ERR_MAP[36]=":ENAMETOOLONG File Name Too Long"
        ;;
    Darwin|FreeBSD|NetBSD|OpenBSD)
        ERR_MAP[138]=":SIGBUS Bus Error"
        ERR_MAP[60]=":ETIMEDOUT Connection Timed Out"
        ERR_MAP[61]=":ECONNREFUSED Connection Refused"
        ERR_MAP[63]=":ENAMETOOLONG File Name Too Long"
        ;;
    SunOS)
        ERR_MAP[138]=":SIGBUS Bus Error"
        ERR_MAP[145]=":ETIMEDOUT Connection Timed Out"
        ERR_MAP[146]=":ECONNREFUSED Connection Refused"
        ERR_MAP[78]=":ENAMETOOLONG File Name Too Long"
        ;;
    CYGWIN*)
        ERR_MAP[138]=":SIGBUS Bus Error"
        ERR_MAP[116]=":ETIMEDOUT Connection Timed Out"
        ERR_MAP[111]=":ECONNREFUSED Connection Refused"
        ERR_MAP[91]=":ENAMETOOLONG File Name Too Long"
        ;;
    Haiku)
        unset 'ERR_MAP[133]' 'ERR_MAP[141]'
        ERR_MAP[135]=":SIGPIPE (Broken Pipe)"
        ERR_MAP[150]=":SIGTRAP Trace/Breakpoint Trap"
        ERR_MAP[158]=":SIGBUS Bus Error"
        ;;
    Minix)
        ERR_MAP[$(( 128 + $(kill -l BUS) ))]=":SIGBUS Bus Error"
        ;;
esac

true
#export PS1="\${TAB_TITLE}\n    \[\e[${pscolor}\]### \u@\H \${shicon} \${LOAD_INFO}\${AWS_INFO}\${ERROR_MSG}\[\e[${pscolor}\] ?\$? &\j \d \t ###\[\e[0m\]\n\w # "
#export PS1="\${TAB_TITLE}\n    \[\e[${pscolor}\]### \u@\h \${shicon} \${LOAD_INFO}\${AWS_INFO}\${ERROR_MSG}\[\e[${pscolor}\] ?\$? &\j \A ###\[\e[0m\]\n\w # "
#export PS1="\${TAB_TITLE}\n    \[\e[${pscolor}\]### \u@\h \${shicon} \${LOAD_INFO}\${ERROR_MSG}\[\e[${pscolor}\] ?\$? &\j \A ###\[\e[0m\]\n\w # "
#export PS1="\${TAB_TITLE}\n  ${rstcolor}${hcolor}##${pscolor} \u@\h \${shicon} \${LOAD_INFO}\${ERROR_MSG}${pscolor} ?\$? &\j \A ${rstcolor}${hcolor}##${rstcolor}\${PSGITREPO}\${PSAWS}\n\w # "
#export PS1="\${TAB_TITLE}  ${rstcolor}${pscolor}#\${PSBANNER}${rstcolor}\n  ${hcolor}##${pscolor} \u@\h \${shicon} \${LOAD_INFO}\${ERROR_MSG}${pscolor} ?\$? &\j \A ${rstcolor}${hcolor}##${rstcolor}\${PSGITREPO}\${PSAWS}\n# \w \n# "
#export PS1="\${TAB_TITLE}${rstcolor}${pscolor}\${PSBANNER}${rstcolor}\n  ${hcolor}##${pscolor} \u@\h \${shicon} \${LOAD_INFO}\${ERROR_MSG}${pscolor}?\$? &\j \A ${rstcolor}${hcolor}##${rstcolor}\${PSALERT}\${PSGITREPO}\${PSAWS}\n\w # "
#export PS1="\${TAB_TITLE}${rstcolor}${pscolor}\${PSBANNER}${rstcolor}\n  ${hcolor}##${pscolor} \u@\h \${shicon} \${LOAD_INFO}${pscolor}?\$? &\j \t \$VIRTUAL_ENV_PROMPT ${rstcolor}${hcolor}##${rstcolor}\${PSALERT}\${PSGITREPO}\${PSAWS}\${ERROR_MSG}\n\w # "
export PS1="\${TAB_TITLE}${rstcolor}${pscolor}\${PSBANNER}${rstcolor}\n  ${hcolor}##${pscolor} \u@\h \${shicon} \${LOAD_INFO}${pscolor}?\$? &\j \t \$VIRTUAL_ENV_PROMPT ${rstcolor}${hcolor}##${rstcolor}\${PSALERT}\${PSGITREPO}\${ERROR_MSG}\n\w # "

##################################################
# SSH AGENT
##################################################
if [[ -f ~/.ssh/.agent ]]
then
    . ~/.ssh/.agent >/dev/null 2>&1
    # ssh-add exits 2 only when it can't reach the agent (avoids ps -p, which minix lacks)
    ssh-add -l >/dev/null 2>&1
    if [[ $? -eq 2 ]]
    then
        rm -f ~/.ssh/.agent >/dev/null 2>&1
        ssh-agent -s > ~/.ssh/.agent 2>/dev/null
        . ~/.ssh/.agent >/dev/null 2>&1
    fi
fi

##################################################
# compiler security
##################################################
# -fharden-control-flow-redundancy (GCC 14+) intentionally left out: real
# perf cost, and silently unavailable/errors pre-14.
export myCFLAGS="-O2 -pipe -Wall -Wextra -Wformat=2 -Wtrampolines -Wbidi-chars=any -Wimplicit-fallthrough -Werror=format-security -Wconversion -Wshadow -D_FORTIFY_SOURCE=3 -D_GLIBCXX_ASSERTIONS -fstack-protector-strong -fstack-clash-protection -fcf-protection=full -ftrivial-auto-var-init=zero -fstrict-flex-arrays=3 -fzero-call-used-regs=used-gpr -fno-delete-null-pointer-checks -fno-strict-overflow -fno-strict-aliasing -fPIE -fno-plt"
export myLDFLAGS="-pie -Wl,-z,now -Wl,-z,relro -Wl,-z,noexecstack -Wl,-z,separate-code -Wl,-z,defs -Wl,--as-needed -Wl,-z,nodlopen"

if [[ "$(uname -s 2>/dev/null)" == "Darwin" ]]
then
    export myCFLAGS="${myCFLAGS/ -fcf-protection=full/}"
    export myLDFLAGS=""
fi

# minix 3.3: clang 3.4, no PIE
if [[ "$(uname -s 2>/dev/null)" == "Minix" ]]
then
    export myCFLAGS="-O2 -pipe -Wall -Wextra -Wformat=2 -Werror=format-security -Wconversion -Wshadow -fstack-protector -fno-strict-aliasing -fwrapv"
    export myLDFLAGS=""
fi

mkdir -p ~/.terraform.d/plugin-cache

##################################################
# terraform
##################################################
export TF_PLUGIN_CACHE_DIR="$HOME/.terraform.d/plugin-cache"
if ! grep -Eq "^plugin_cache_dir" ~/.terraformrc >/dev/null 2>&1
then
    echo "plugin_cache_dir = \"$TF_PLUGIN_CACHE_DIR\"" >> ~/.terraformrc
fi

##################################################
# python
##################################################
export PYTHONSTARTUP=~/.pythonrc.py
export WORKON_HOME=~/.virtualenvs
export VIRTUAL_ENV_DISABLE_PROMPT=1

# pip mgmt
alias pipup="pip list --outdated"
alias pipug="pip list --outdated | cut -d' ' -f1 | xargs -n1 pip install -U"
alias pipr="pip freeze > requirements.txt"
alias pipi="pip install -r requirements.txt"

# python debugging
# pdb myscript.py
alias pdb="python -m pdb"
# debug in VS: debugpy --listen 5678 myscript.py
alias debugpy="python -m debugpy"

fi # end of interactive setup

##################################################

function psg()
{
    local out
    out="$(psa |grep -Ev " $$ .*grep .*$*")"
    head -n 1 <<<"$out"
    tail -n +2 <<<"$out" | grep -Ei -- "$*"
}

##################################################
function dogitps()
{
    PSGITREPO=""
    local mypwd="$PWD"
    local mygitbranch mygitbranchcount mygitrepo
    while [[ -n "$mypwd" ]]
    do
        if [[ -d "${mypwd}/.git" ]]
        then
            if mygitrepo=$(git config remote.origin.url 2>/dev/null)
            then
                mygitbranch=$(git branch --show-current)
                mygitbranchcount=$(git branch |wc -l |awk '{print $1}')
                PSGITREPO=$(echo -e "\n\033[93;1;40m  ## GIT ${mygitbranch}/${mygitbranchcount} @ ${mygitrepo} ##\033[0m")
            else
                PSGITREPO=""
            fi
            break
        else
            mypwd="${mypwd%/*}"
        fi
    done
}

##################################################
# Interactive only: the prompt shows the repo, and scripts don't need git run on every cd
if [[ $- == *i* ]] \
&& [[ -e ~/.gitconfig ]] \
&& command -v git >/dev/null 2>&1
then
    #ihavegit="YES"
    function cd()
    {
        builtin cd "$@" || return
        dogitps
        return 0
    }
else
    #ihavegit="NO"
    PSGITREPO=""
fi

##################################################
function mydotfiles()
{
    # Clone scripts.and.dotfiles, or pull it if it's already there.
    # Usage: mydotfiles [DIR]   (default ~/Documents/GitHub/scripts.and.dotfiles)
    local url="https://github.com/mtkirby/scripts.and.dotfiles.git"
    local dir="${1:-${HOME}/Documents/GitHub/scripts.and.dotfiles}"
    local origin

    if ! command -v git >/dev/null 2>&1
    then
        echo "FAIL: NO GIT"
        return 1
    fi

    if [[ -d "$dir/.git" ]]
    then
        # Don't pull some other repo that happens to live there
        origin="$(git -C "$dir" config remote.origin.url)"
        if [[ "${origin%.git}" != *github.com[:/]mtkirby/scripts.and.dotfiles ]]
        then
            echo "FAIL: $dir is a clone of ${origin:-nothing}, not $url"
            return 1
        fi
        # --ff-only won't make a merge commit if local commits have diverged
        git -C "$dir" pull --ff-only
    else
        # git clone refuses a dir that exists and isn't empty
        mkdir -p "$(dirname "$dir")" || return 1
        git clone "$url" "$dir"
    fi
}

##################################################
function strip_pkg_versions()
{
    sed -E 's/-[0-9]+([.][0-9]+)*([a-z][0-9]*)*$//'
}

##################################################
function getaws()
{
    if [[ ! -n "$AWS_PROFILE" ]]
    then
        echo "FAIL: YOU NEED TO SETUP \$AWS_PROFILE"
        return 1
    fi

    local myawsrole myawsaccountname myregion
    PSAWS=""

    # shellcheck disable=SC2034 # used by the commented-out code in mkpromptcmd
    myoldawsprofile=""

    myawsrole=$(aws sts get-caller-identity --query 'Arn' --output text 2>/dev/null | cut -d'/' -f2 |cut -d':' -f6 2>/dev/null)

    myawsaccountname=$(aws account get-account-information 2>/dev/null | jq -r '.AccountName' 2>/dev/null)

    myregion=$(aws configure get region)
    if [[ "$myregion" != '' ]]
    then
        export AWS_DEFAULT_REGION="$myregion"
    fi
    export AWS_DEFAULT_REGION=${AWS_DEFAULT_REGION:-us-east-1}

    PSAWS=$(echo -e "\n\033[93;1;40m  ## ${AWS_PROFILE}: ${myawsrole} @ ${myawsaccountname} @ ${AWS_REGION:-$AWS_DEFAULT_REGION} ##\033[0m ")
    export PSAWS

    echo "AWS  Profile: $AWS_PROFILE"
    echo "Amazon  Role: $myawsrole"
    echo "Account Name: $myawsaccountname"
    echo "Default Region: $AWS_DEFAULT_REGION"
    echo "Manual Region: $AWS_REGION"
    echo "Policy Names:"
    for i in $(aws iam list-attached-role-policies --role-name "$(aws sts get-caller-identity --query "Arn" --output text 2>/dev/null |cut -d'/' -f2)" | jq -r '.AttachedPolicies[].PolicyName' 2>/dev/null)
    do
        echo -e "\t$i\n"
    done
}

##################################################
function bail()
{
    tail "$@" |bat --paging=never -l log
}

##################################################
function sshagent()
{
    local file

    if [[ -f ~/.ssh/.agent ]]
    then
        . ~/.ssh/.agent
        ssh-add -l >/dev/null 2>&1
        if [[ $? -ne 2 ]]
        then
            echo "ssh-agent already running.  importing environment..."
        else
            rm -f ~/.ssh/.agent >/dev/null 2>&1
            echo "starting ssh-agent"
            ssh-agent -s > ~/.ssh/.agent
            . ~/.ssh/.agent
        fi
    fi
    if ! ssh-add -l >/dev/null 2>&1
    then
        [[ -f /usr/lib/ssh-keychain.dylib ]] && ssh-add -s /usr/lib/ssh-keychain.dylib
        [[ -f /usr/lib64/pkcs11/opensc-pkcs11.so ]] && ssh-add -s /usr/lib64/pkcs11/opensc-pkcs11.so
        for file in ~/.ssh/*
        do
            grep -q PRIVATE "$file" && ssh-add "$file"
        done
    fi
    true
}

##################################################
function dnstxtwrap() {
    cat "$1" |gzip -9|base64 -w75 |sed -e 's/^/  "/' |sed -e 's/$/"/'
}

##################################################
function dnstxt2txt()
{
    if ! command -v base64 >/dev/null 2>&1
    then
        echo "FAIL: base64 not found" >&2
        return 1
    fi
    host -t TXT "$1" ${2:+"$2"} \
        |grep -v ':' \
        |sed -e 's/^[^"]*"//' \
        |tr -d '" ' \
        |base64 -d \
        |gzip -d
}

##################################################
function getarpa()
{
    echo "$1" | awk -F. '{print $4"."$3"."$2"."$1".in-addr.arpa."}'
}

##################################################
function mysleep
{
    local c=1
    local i=0
    for (( i=$1; i>=1; i-- ))
    do
        printf "\e[K#sleeping %s/%s T-%s\r" "$c" "$1" "$i"
        sleep 1
        (( c++ ))
    done
    printf "\e[K\r"
}

##################################################
whoipy() {
    if [ -z "$1" ]
    then
        echo "Usage: whoipy <IP_ADDRESS>" >&2
        return 1
    fi
    if ! python3 -c 'import ipwhois' &>/dev/null
    then
        echo "FAIL: ipwhois not found."
        echo "Install with python3 -m pip install ipwhois"
        return 1
    fi

    local clean_ip
    clean_ip=$(printf '%s' "$1" | tr -cd '0-9a-fA-F.:')

    if [ -z "$clean_ip" ]
    then
        echo "Error: No valid IP address characters provided." >&2
        return 1
    fi

    python3 -c '
import json
from ipwhois import IPWhois
from sys import argv

print(json.dumps(IPWhois(argv[1]).lookup_rdap()))
' "$clean_ip" |jq
}
# jq -r '.asn_description'
# jq -r '.network.name'
# jq -r '.objects[].contact.name'
# jq '.network.cidr |split(", ")[]'
# jq '.asn_cidr |split(", ")[]'

##################################################
function patchgem()
{
    mkbanner "patchgem" '#' yellow
    local gem='' brewprefix='' candidate gemdir ruby
    # Homebrew's Ruby first. It's keg-only, so it's often not in PATH, and
    # the gem found there would be macOS's own (/usr/bin/gem).
    for candidate in \
        ${HOMEBREW_PREFIX:+"$HOMEBREW_PREFIX/opt/ruby/bin/gem"} \
        /opt/homebrew/opt/ruby/bin/gem \
        /usr/local/opt/ruby/bin/gem \
        /home/linuxbrew/.linuxbrew/opt/ruby/bin/gem \
        "$HOME/.linuxbrew/opt/ruby/bin/gem"
    do
        if [[ -x "$candidate" ]]
        then
            gem="$candidate"
            brewprefix="${candidate%/opt/ruby/bin/gem}"
            break
        fi
    done
    if [[ -z "$gem" ]]
    then
        gem="$(type -P gem)"
    fi
    if [[ -z "$gem" ]]
    then
        echo "FAIL: no gem installed"
        return 1
    fi
    echo "Using $gem"

    # Only gems in a non-system location:
    # - Homebrew's Ruby installs gems in <prefix>/lib/ruby/gems, outside its
    #   Cellar. Homebrew doesn't manage them, and keeps them when it upgrades Ruby.
    # - Otherwise, a Ruby under $HOME (rbenv, rvm, chruby, asdf), or GEM_HOME
    #   set to a folder there. A system or pkgsrc Ruby's gems belong to its
    #   package manager.
    gemdir="$("$gem" env gemdir 2>/dev/null)"
    if [[ -n "$brewprefix" && "$gemdir" == "$brewprefix"/lib/ruby/gems/* ]] \
    || [[ "$gemdir" == "$HOME"/* ]]
    then
        echo "Installing into $gemdir"
    else
        echo "SKIPPING: $gem would install into ${gemdir:-its system gem dir}"
        echo "          Use Homebrew's Ruby (brew install ruby) or a Ruby under \$HOME (rbenv, rvm, chruby), or set GEM_HOME to a folder there"
        return 0
    fi

    # RubyGems itself lives with Ruby, so only when that's under $HOME too.
    # Homebrew's comes with its Ruby, and brew upgrade ruby updates it.
    ruby="$("$gem" env 2>/dev/null | sed -n 's/^ *- RUBY EXECUTABLE: //p')"
    if [[ "$ruby" == "$HOME"/* ]]
    then
        "$gem" update --system
    else
        echo "Not updating RubyGems itself: it belongs to ${ruby:-the system Ruby}"
    fi
    # Everything outdated except rdoc. Ruby comes with its own rdoc, which
    # brew upgrade ruby (or a new Ruby) updates. Each rdoc installs a RubyGems
    # plugin, and with a second copy every gem command loads both and prints
    # "already initialized constant RDoc::..." warnings.
    # (read loop, not mapfile: macOS's bash 3.2 has no mapfile)
    local name
    local -a outdated=()
    while read -r name _
    do
        if [[ -n "$name" && "$name" != rdoc ]]
        then
            outdated+=("$name")
        fi
    done < <("$gem" outdated 2>/dev/null)
    if (( ${#outdated[@]} ))
    then
        "$gem" update "${outdated[@]}"
    else
        echo "No gems to update"
    fi
    # gem update never removes old versions, and once several versions satisfy
    # one dependency gem warns "Unresolved or ambiguous specs". GEM_PATH keeps
    # cleanup to $gemdir, away from the Ruby's own gems.
    GEM_PATH="$gemdir" "$gem" cleanup
    mkbanner "gem outdated report" '.' yellow
    "$gem" outdated
    mkbanner '' '.' yellow
}

##################################################
function patchmods()
{
    mkbanner "patchmods" '#' yellow
    patchpip 2>&1 |tee /tmp/patchpip.log
    patchpipx 2>&1 |tee /tmp/patchpipx.log
    patchgem 2>&1 |tee /tmp/patchgem.log
    patchcpan 2>&1 |tee /tmp/patchcpan.log
    patchnpm 2>&1 |tee /tmp/patchnpm.log
    patchcargo 2>&1 |tee /tmp/patchcargo.log
}

##################################################
# Usage: patchpip [python]   (default python3, or the active venv's)
# "python -m pip" so a non-Python "pip" earlier in PATH (pkgsrc's Perl one) isn't used
# Only a virtual environment, or a Python of your own under $HOME (pyenv, uv,
# conda): a system, Homebrew or pkgsrc Python's packages belong to its package
# manager, and pip would replace them behind its back. Others are skipped.
function patchpip()
{
    mkbanner "patchpip" '#' yellow
    local py="${1:-python3}" pkg where
    if ! "$py" -m pip --version >/dev/null 2>&1
    then
        echo "FAIL: no pip for $py ($(command -v "$py"))"
        return 1
    fi
    where="$("$py" -c 'import sys, sysconfig; print("venv" if sys.prefix != sys.base_prefix else sysconfig.get_paths()["purelib"])' 2>/dev/null)"
    if [[ "$where" != venv && "$where" != "$HOME"/* ]]
    then
        echo "SKIPPING: $py ($(command -v "$py")) isn't a virtual environment; pip would install into ${where:-its system site-packages}"
        echo "          Activate a venv first, or: patchpip /path/to/venv/bin/python"
        return 0
    fi
    echo "Using $("$py" -m pip --version)"
    "$py" -m pip install --upgrade pip
    "$py" -m pip install pip-review
    "$py" -m pip_review --auto --continue-on-fail
    for pkg in $("$py" -m pip list --outdated | tail -n +3 | awk '{print $1}')
    do
        mkbanner "Upgrading $pkg" '.' yellow
        "$py" -m pip install -U --force-reinstall --ignore-requires-python "$pkg" 2>&1 |tail -n 20
    done
    if [[ -d ~/Library/Caches/pip ]]
    then
        echo 'Deleting ~/Library/Caches/pip'
        rm -rf ~/Library/Caches/pip >/dev/null 2>&1
    fi
    mkbanner 'pip list --outdated report' '.' yellow
    "$py" -m pip list --outdated
    mkbanner '' '.' yellow
}

##################################################
# Python CLI tools installed with pipx or "uv tool", each in its own venv.
# Every one is a virtual environment, so unlike patchpip there's nothing of
# the system's to skip: upgrade-all doesn't touch pipx --global's /opt/pipx.
function patchpipx()
{
    mkbanner "patchpipx" '#' yellow
    local found=0
    if command -v pipx >/dev/null 2>&1
    then
        found=1
        pipx upgrade-all
        mkbanner 'pipx list --short report' '.' yellow
        pipx list --short
    fi
    if command -v uv >/dev/null 2>&1
    then
        found=1
        uv tool upgrade --all
        mkbanner 'uv tool list report' '.' yellow
        uv tool list
    fi
    if (( ! found ))
    then
        echo "FAIL: neither pipx nor uv found"
        return 1
    fi
}

##################################################
function cpanhbinstall()
{
    mkbanner "cpanhbinstall" '#' yellow
    if ! command -v brew >/dev/null 2>&1 || ! brew list perl >/dev/null 2>&1
    then
        echo "FAIL: brew perl not found"
        return 1
    fi
    rm -rf ~/.cpan/build >/dev/null 2>&1
    brew list xz >/dev/null 2>&1 || brew install -y xz
    local prefix pbin xz LIBLZMA_INCLUDE LIBLZMA_LIB CFLAGS LDFLAGS
    prefix="$(brew --prefix)"
    pbin="$(brew --prefix perl)/bin"
    xz="$(brew --prefix xz)"
    PATH="$pbin:$PATH" \
    LIBLZMA_INCLUDE="$xz/include" \
    LIBLZMA_LIB="$xz/lib" \
    CFLAGS="-I$prefix/include" \
    LDFLAGS="-L$prefix/lib" \
    "$pbin/cpan" "$@"
}

##################################################
# Upgrade all outdated CPAN modules.
#   Mac:            Homebrew perl
#   Linux, Cygwin:  system perl (/usr/bin/perl)
#   Installs into ~/perl5 (local::lib layout), never into a system location:
#   root, which would install into perl's own site dirs (the OS's or
#   Homebrew's), is skipped unless that perl is under root's $HOME (perlbrew,
#   plenv).
function patchcpan()
{
    mkbanner "patchcpan" '#' yellow
    local os perl pbin brewprefix is_root=0
    os="$(uname -s 2>/dev/null)"

    #case "$os" in
    #    CYGWIN*|MSYS*|MINGW*) id -G | grep -qw 544 && is_root=1 ;;
    #    *)                    [[ "$(id -u)" -eq 0 ]] && is_root=1 ;;
    #esac
    [[ "$(id -u)" -eq 0 ]] && is_root=1
    case "$os" in
        Darwin)
            brewprefix="${HOMEBREW_PREFIX:-$(brew --prefix 2>/dev/null)}"
            perl="$brewprefix/opt/perl/bin/perl"
            if [[ -z "$brewprefix" ]] || [[ ! -x "$perl" ]]
            then
                echo "FAIL: brew perl not found (brew install perl)"
                return 1
            fi
            ;;
        *)
            perl=/usr/bin/perl
            [[ -x "$perl" ]] || perl="$(command -v perl 2>/dev/null)"
            if [[ -z "$perl" ]]
            then
                echo "FAIL: perl not found"
                return 1
            fi
            ;;
    esac
    pbin="$(dirname "$perl")"

    if [[ "$is_root" == 1 ]]
    then
        local sitelib
        # shellcheck disable=SC2016 # $Config is perl, not shell
        sitelib="$("$perl" -MConfig -e 'print $Config{installsitelib}')"
        if [[ "$sitelib" != "$HOME"/* ]]
        then
            echo "SKIPPING: as root, cpan would install into ${sitelib:-the site dirs of $perl}, a system location"
            echo "          Run patchcpan as yourself to upgrade ~/perl5"
            return 0
        fi
    fi

    if [[ ! -x "$pbin/cpan" ]]
    then
        echo "FAIL: $pbin/cpan not found"
        if command -v dnf >/dev/null 2>&1
        then
            echo "      dnf install perl-CPAN"
        elif command -v apt-get >/dev/null 2>&1
        then
            echo "      apt-get install perl"
        elif [[ "$os" == CYGWIN* ]]
        then
            echo "      install the Cygwin perl package with setup"
        fi
        return 1
    fi
    if ! command -v make >/dev/null 2>&1
    then
        echo "FAIL: make not found (needed to build modules)"
        return 1
    fi

    local -x PATH="$pbin:$PATH"
    local -x PERL_MM_USE_DEFAULT=1

    local ll="$HOME/perl5"
    if [[ "$is_root" == 1 ]]
    then
        echo "Running as root: installing into $perl site dirs"
        # empty == unset to perl, and keeps the caller's values intact
        local -x PERL5LIB="" PERL_LOCAL_LIB_ROOT="" PERL_MB_OPT="" PERL_MM_OPT=""
    else
        echo "Running as $(id -un): installing into $ll"
        mkdir -p "$ll"
        PATH="$ll/bin:$PATH"
        local -x PERL5LIB="$ll/lib/perl5"
        local -x PERL_LOCAL_LIB_ROOT="$ll"
        local -x PERL_MB_OPT="--install_base \"$ll\""
        local -x PERL_MM_OPT="INSTALL_BASE=$ll"
    fi

    if [[ -n "$brewprefix" ]]
    then
        if [[ -d "$brewprefix/opt/xz" ]]
        then
            local -x LIBLZMA_INCLUDE="$brewprefix/opt/xz/include"
            local -x LIBLZMA_LIB="$brewprefix/opt/xz/lib"
        fi
        local -x CFLAGS="-I$brewprefix/include"
        local -x LDFLAGS="-L$brewprefix/lib"
    fi

    echo "Using $pbin/cpan"
    "$pbin/cpan" CPAN App::cpanoutdated

    local outdated="" dir dirs=()
    [[ "$is_root" == 1 ]] || dirs+=("$ll/bin")
    # shellcheck disable=SC2016 # $Config is perl, not shell
    dirs+=("$("$perl" -MConfig -e 'print $Config{installsitescript}')" \
           "$("$perl" -MConfig -e 'print $Config{installsitebin}')" \
           "$pbin")
    for dir in "${dirs[@]}"
    do
        if [[ -f "$dir/cpan-outdated" ]]
        then
            outdated="$dir/cpan-outdated"
            break
        fi
    done
    if [[ -z "$outdated" ]]
    then
        echo "FAIL: cpan-outdated not found after installing App::cpanoutdated"
        return 1
    fi

    "$pbin/cpan" -O
    "$pbin/cpan" -u
    for mod in $("$perl" "$outdated" -p)
    do
        mkbanner "Upgrading $mod" '.' yellow
        "$pbin/cpan" -f -i "$mod" 2>&1 |tail -n 20
    done
    for mod in $("$perl" "$outdated" --verbose | awk '{print $4}')
    do
        mkbanner "Upgrading $mod" '.' yellow
        "$pbin/cpan" -f -i "$mod"
    done

    # New XS DLLs need a rebase on Cygwin. Every setup run rebases new DLLs from
    # packages and from advertised paths, so list ~/perl5 to include its DLLs:
    # userpath.d files hold one absolute path per line, named starting with the account
    if [[ "$os" == CYGWIN* && "$is_root" != 1 ]] \
    && command -v rebase-trigger >/dev/null 2>&1
    then
        local userpath
        userpath="/var/lib/rebase/userpath.d/$(id -un)-perl5"
        if ! grep -qxF "$ll" "$userpath" 2>/dev/null
        then
            mkdir -p "${userpath%/*}" && echo "$ll" >> "$userpath"
        fi
    fi

    for dir in ~/.cpan/build ~/.local/share/.cpan/build
    do
        if [[ -d "$dir" ]]
        then
            echo "Deleting $dir"
            rm -rf "$dir" >/dev/null 2>&1
        fi
    done
    mkbanner "cpan-outdated --verbose report" '.' yellow
    "$perl" "$outdated" --verbose
    mkbanner '' '.' yellow
}

##################################################
function patchnpm()
{
    mkbanner "patchnpm" '#' yellow
    local prefix
    if ! command -v npm >/dev/null 2>&1
    then
        echo "FAIL: npm not found"
        return 1
    fi
    # Only a non-system global prefix: a Node under $HOME (nvm, fnm) or a
    # prefix set to one. A system or Homebrew Node's -g folder, and its npm,
    # belong to its package manager.
    prefix="$(npm prefix -g 2>/dev/null)"
    if [[ "$prefix" != "$HOME"/* ]]
    then
        echo "SKIPPING: npm ($(command -v npm)) would install into ${prefix:-its system prefix}"
        echo "          Use a Node under \$HOME (nvm, fnm), or: npm config set prefix ~/.npm-global"
        return 0
    fi
    echo "Installing into $prefix"
    npm install -g npm@latest
    npm outdated -g
    npm update -g
    mkbanner "npm outdated -g report" '.' yellow
    npm outdated -g
    mkbanner '' '.' yellow
}

##################################################
# rustup update only refreshes the toolchains (rustc, cargo, clippy...);
# binaries from "cargo install" are updated separately
function patchcargo()
{
    mkbanner "patchcargo" '#' yellow
    local crate root rustuphome
    if ! command -v cargo >/dev/null 2>&1
    then
        echo "FAIL: cargo not found"
        return 1
    fi
    # Only a non-system install root. cargo install uses ~/.cargo even with
    # a system or Homebrew cargo, so this normally runs; it skips when
    # CARGO_INSTALL_ROOT or CARGO_HOME points outside $HOME. (An install.root
    # in .cargo/config.toml isn't checked.)
    root="${CARGO_INSTALL_ROOT:-${CARGO_HOME:-$HOME/.cargo}}"
    if [[ "$root" != "$HOME"/* ]]
    then
        echo "SKIPPING: cargo install would install into $root"
        return 0
    fi
    echo "Installing into $root"
    rustuphome="${RUSTUP_HOME:-$HOME/.rustup}"
    if command -v rustup >/dev/null 2>&1 && [[ "$rustuphome" == "$HOME"/* ]]
    then
        rustup self update
        rustup update
    fi
    if command -v cargo-install-update >/dev/null 2>&1
    then
        # cargo-update also handles crates installed from git
        cargo install-update -a
    else
        # Registry crates only ("name vX.Y.Z:"); cargo install is a no-op
        # when the installed version is already the latest
        for crate in $(cargo install --list | awk '/^[^ ]+ v[^ ]+:$/ { print $1 }')
        do
            cargo install --locked "$crate" || cargo install "$crate"
        done
    fi
    mkbanner "cargo install --list report" '.' yellow
    cargo install --list
    mkbanner '' '.' yellow
}

##################################################
function patchpkgin()
{
    mkbanner "patchpkgin" '#' yellow
    local pkgin
    local -a asroot=(sudo)
    pkgin="$(type -P pkgin)"
    if [[ -z "$pkgin" ]]
    then
        for pkgin in /opt/pkg/bin/pkgin /opt/local/bin/pkgin ''
        do
            [[ -x "$pkgin" ]] && break
        done
    fi
    if [[ -z "$pkgin" ]]
    then
        echo "FAIL: pkgin not found"
        return 1
    fi
    (( EUID == 0 )) && asroot=()
    "${asroot[@]}" "$pkgin" -y update || return
    # After upgrading itself or pkg_install, pkgin stops with "Package tools
    # were upgraded.  Re-run "pkgin upgrade" to complete the upgrade."  So run
    # it again (at most 3 times in all).
    local out rc
    out="$(mktemp)" || return
    for _ in 1 2 3
    do
        "${asroot[@]}" "$pkgin" -y upgrade 2>&1 |tee "$out"
        rc=${PIPESTATUS[0]}
        if (( rc != 0 ))
        then
            rm -f "$out"
            return "$rc"
        fi
        grep -q 'Package tools were upgraded' "$out" || break
    done
    rm -f "$out"
    # -y doesn't apply to autoremove, so answer its prompt here
    yes | "${asroot[@]}" "$pkgin" autoremove
    "${asroot[@]}" "$pkgin" clean
}

##################################################
function patchhaiku()
{
    mkbanner "patchhaiku" '#' yellow
    pkgman refresh
    pkgman update -y
    pkgman full-sync
}

##################################################
function _myprocsigs_listed()
{
    # True if any line of $1 names one of the paths $2... as a whole word.
    # Used by the my*procsigs functions to find a program in verify output.
    local text="$1" line p
    shift
    while IFS= read -r line
    do
        for p in "$@"
        do
            case " $line " in
                *" $p "*|*" $p:"*) return 0 ;;
            esac
        done
    done <<<"$text"
    return 1
}

##################################################
# Linux functions
##################################################
if [[ "$(uname -s 2>/dev/null)" == Linux ]]
then

    ##
    function patchdnf()
    {
        mkbanner "patchdnf" '#' yellow
        local -a asroot=(sudo)
        if ! command -v dnf >/dev/null 2>&1
        then
            echo "FAIL: dnf not found"
            return 1
        fi
        (( EUID == 0 )) && asroot=()
        if uname -r 2>/dev/null |grep -qi amzn
        then
            "${asroot[@]}" dnf --refresh update -y --releasever=latest
        else
            "${asroot[@]}" dnf --refresh update -y
        fi
        command -v rpmconf >/dev/null 2>&1 || "${asroot[@]}" dnf install -y rpmconf
        "${asroot[@]}" rpmconf -a
        # As root, so it sees every user's processes
        "${asroot[@]}" dnf needs-restarting
    }

    ##
    function patchapt()
    {
        mkbanner "patchapt" '#' yellow
        local -a asroot=(sudo) aptget
        if ! command -v apt >/dev/null 2>&1
        then
            echo "FAIL: apt not found"
            return 1
        fi
        (( EUID == 0 )) && asroot=()
        # env, not export: sudo drops the caller's environment, and this way
        # the setting doesn't stay behind in the shell
        aptget=("${asroot[@]}" env DEBIAN_FRONTEND=noninteractive apt-get
            -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold")
        "${aptget[@]}" update -y
        "${aptget[@]}" dist-upgrade -y
        "${aptget[@]}" update -y
        "${aptget[@]}" upgrade -y
        "${aptget[@]}" update -y
        "${aptget[@]}" auto-remove -y
        "${aptget[@]}" autoremove -y
        "${aptget[@]}" clean -y
        command -v apt-file >/dev/null 2>&1 && "${asroot[@]}" apt-file update
        systemctl --failed
    }

    ##
    function patchapk()
    {
        mkbanner "patchapk" '#' yellow
        local -a asroot=(sudo)
        if ! command -v apk >/dev/null 2>&1
        then
            echo "FAIL: apk not found"
            return 1
        fi
        (( EUID == 0 )) && asroot=()
        "${asroot[@]}" apk update || return
        "${asroot[@]}" apk upgrade
    }

    ##
    # Homebrew on Linux. Homebrew refuses to run as root, so when run by root
    # or another user it runs as the user who owns the Homebrew folder.
    function patchlinuxbrew()
    {
        mkbanner "patchlinuxbrew" '#' yellow
        local brew prefix owner
        local -a asowner=()
        for brew in "$(type -P brew)" /home/linuxbrew/.linuxbrew/bin/brew "$HOME/.linuxbrew/bin/brew" ''
        do
            [[ -x "$brew" ]] && break
        done
        if [[ -z "$brew" ]]
        then
            echo "FAIL: Homebrew not found"
            return 1
        fi
        prefix="${brew%/bin/brew}"
        owner="$(stat -c %U "$prefix" 2>/dev/null)"
        if [[ -z "$owner" || "$owner" == root ]]
        then
            echo "FAIL: $prefix is owned by ${owner:-nobody}; Homebrew won't run as root"
            return 1
        fi
        [[ "$(id -un)" != "$owner" ]] && asowner=(sudo -u "$owner" -H)
        # From the prefix, since the owner may not be able to read root's current directory
        (
            cd "$prefix" || exit 1
            "${asowner[@]}" "$brew" update
            "${asowner[@]}" "$brew" upgrade
            "${asowner[@]}" "$brew" cleanup
            "${asowner[@]}" "$brew" doctor
        )
    }

    ##
    # Like patchmacvs and patchwinvs: update VS Code's extensions, then delete
    # the old versions it has marked obsolete (VS Code only deletes them
    # itself at its next start). Also cleans ~/.vscode-server, where VS Code
    # Remote-SSH keeps extensions on this machine; the VS Code that connects
    # updates those. Works on the current user's extensions, so run it as that
    # user, not root.
    function patchlinvs()
    {
        mkbanner "patchlinvs" '#' yellow
        local code extdir obsolete ext

        if pgrep -x code >/dev/null 2>&1
        then
            echo "FAIL: must exit VS Code first"
            return 1
        fi

        # Update extensions (code from a .deb, .rpm, tarball or snap)
        code="$(type -P code)"
        if [[ -n "$code" ]]
        then
            mkbanner "VS Code Extension Update" '.' yellow
            "$code" --update-extensions || return 1
        else
            echo "SKIPPING extension update.  No VS Code (code) installed"
        fi

        # Remove obsolete extensions
        if ! command -v jq >/dev/null 2>&1
        then
            echo "SKIPPING obsolete extension cleanup.  Install jq"
            return 0
        fi
        for extdir in "$HOME/.vscode/extensions" "$HOME/.vscode-server/extensions"
        do
            obsolete="$extdir/.obsolete"
            [[ -f "$obsolete" ]] || continue
            # A Remote-SSH session still using its extensions
            if [[ "$extdir" == */.vscode-server/* ]] && pgrep -u "$(id -u)" -f "$HOME/.vscode-server/" >/dev/null 2>&1
            then
                echo "SKIPPING $extdir.  A VS Code Remote session is connected"
                continue
            fi
            jq -r 'to_entries[] | select(.value == true) | .key' "$obsolete" |
            while IFS= read -r ext
            do
                case "$ext" in
                    ""|.|..|*/*) continue ;;
                esac

                if [[ -d "$extdir/$ext" && ! -L "$extdir/$ext" ]]
                then
                    echo "Removing obsolete extension: $ext"
                    rm -rf -- "${extdir:?}/${ext:?}" >/dev/null 2>&1
                fi
            done
        done
    }

    ##
    function mylinuxprocsigs()
    {
        # Linux programs aren't signed, so list running programs that are
        #   DELETED   replaced on disk since they started (usually just needs a restart)
        #   UNOWNED   not installed by any package
        #   MODIFIED  changed since their package installed them
        # Works with dpkg (apt), rpm (dnf/yum), and apk. Container processes are skipped.
        mkbanner "mylinuxprocsigs" '#' yellow
        local pm exe alt p pkg key
        local -a asroot=(sudo) exes
        local -A verify

        if [[ "$(uname -s 2>/dev/null)" != Linux ]]
        then
            echo "FAIL: mylinuxprocsigs is for Linux"
            return 1
        fi
        if command -v dpkg-query >/dev/null 2>&1 && [[ -s /var/lib/dpkg/status ]]
        then
            pm=dpkg
        elif command -v rpm >/dev/null 2>&1
        then
            pm=rpm
        elif command -v apk >/dev/null 2>&1
        then
            pm=apk
        else
            echo "FAIL: no dpkg, rpm, or apk found"
            return 1
        fi
        (( EUID == 0 )) && asroot=()

        # One path per running program, only for processes in the host's mount namespace
        # shellcheck disable=SC2016
        mapfile -t exes < <("${asroot[@]}" sh -c '
            m=$(readlink /proc/1/ns/mnt)
            for d in /proc/[0-9]*
            do
                [ "$(readlink "$d/ns/mnt")" = "$m" ] && readlink "$d/exe"
            done' 2>/dev/null | sort -u)

        for exe in "${exes[@]}"
        do
            if [[ "$exe" != /* || "$exe" == *" (deleted)" ]]
            then
                printf '%-9s %s\n' DELETED "$exe"
                continue
            fi
            # Merged /usr: the package may list /bin/x for /usr/bin/x
            alt="${exe#/usr}"

            pkg=""
            for p in "$exe" "$alt"
            do
                case "$pm" in
                    dpkg)
                        pkg="$(dpkg-query -S "$p" 2>/dev/null |grep -v '^diversion' |head -n1)"
                        pkg="${pkg%%: /*}"
                        pkg="${pkg%%,*}"
                        ;;
                    rpm)
                        pkg="$(rpm -qf --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}\n' "$p" 2>/dev/null)" \
                            || pkg=""
                        pkg="${pkg%%$'\n'*}"
                        ;;
                    apk)
                        pkg="$(apk info --who-owns "$p" 2>/dev/null)"
                        [[ "$pkg" == *" is owned by "* ]] && pkg="${pkg##* is owned by }" || pkg=""
                        ;;
                esac
                [[ -n "$pkg" ]] && break
            done
            if [[ -z "$pkg" ]]
            then
                printf '%-9s %s\n' UNOWNED "$exe"
                continue
            fi

            # Verify each package (apk: each directory) once
            case "$pm" in
                apk) key="${exe%/*}" ;;
                *)   key="$pkg" ;;
            esac
            if [[ -z "${verify[$key]+set}" ]]
            then
                case "$pm" in
                    dpkg) verify[$key]="$("${asroot[@]}" dpkg --verify "$pkg" 2>/dev/null)" ;;
                    rpm)  verify[$key]="$("${asroot[@]}" rpm -V "$pkg" 2>/dev/null)" ;;
                    apk)  verify[$key]="$("${asroot[@]}" apk audit --system "$key" 2>/dev/null)" ;;
                esac
            fi

            # Any verify line naming this program means it differs from the package
            _myprocsigs_listed "${verify[$key]}" "$exe" "$alt" "${exe#/}" "${alt#/}" \
                && printf '%-9s %s (%s)\n' MODIFIED "$exe" "$pkg"
        done
    }

    ##
    function modpkgcheck()
    {
        # List loaded kernel modules that weren't installed by any package, or
        # that changed since their package installed them.
        # Works with dpkg (apt), rpm (dnf/yum), and apk.
        mkbanner "modpkgcheck" '#' yellow
        local pm module filename real p pkg key
        local found=0 modified=0
        local -a modules
        local -A verify

        if [[ ! -r /proc/modules ]]
        then
            echo "FAIL: modpkgcheck needs Linux /proc/modules"
            return 1
        fi
        if ! command -v modinfo >/dev/null 2>&1
        then
            echo "FAIL: no modinfo found"
            return 1
        fi
        if command -v dpkg-query >/dev/null 2>&1 && [[ -s /var/lib/dpkg/status ]]
        then
            pm=dpkg
        elif command -v rpm >/dev/null 2>&1
        then
            pm=rpm
        elif command -v apk >/dev/null 2>&1
        then
            pm=apk
        else
            echo "FAIL: no dpkg, rpm, or apk found"
            return 1
        fi

        # Read /proc/modules, since busybox lsmod may not print a header line
        mapfile -t modules < <(awk '{print $1}' /proc/modules)
        for module in "${modules[@]}"
        do
            filename="$(modinfo "$module" 2>/dev/null |awk '/^filename:/ {print $2; exit}')"
            if [[ "$filename" != /* ]]
            then
                # Loaded from a file that's gone, or from outside /lib/modules
                echo "ALERT=\"No file for module=$module\""
                found=$((found+1))
                continue
            fi
            # Follow symlinks (e.g. weak-updates), and with merged /usr the
            # package may list /lib/modules/x for /usr/lib/modules/x
            real="$(readlink -f "$filename")"
            [[ -n "$real" ]] || real="$filename"

            pkg=""
            for p in "$filename" "$real" "${real#/usr}"
            do
                case "$pm" in
                    dpkg)
                        pkg="$(dpkg-query -S "$p" 2>/dev/null |grep -v '^diversion' |head -n1)"
                        pkg="${pkg%%: /*}"
                        pkg="${pkg%%,*}"
                        ;;
                    rpm)
                        pkg="$(rpm -qf --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}\n' "$p" 2>/dev/null)" \
                            || pkg=""
                        pkg="${pkg%%$'\n'*}"
                        ;;
                    apk)
                        pkg="$(apk info --who-owns "$p" 2>/dev/null)"
                        [[ "$pkg" == *" is owned by "* ]] && pkg="${pkg##* is owned by }" || pkg=""
                        ;;
                esac
                [[ -n "$pkg" ]] && break
            done
            if [[ -z "$pkg" ]]
            then
                echo "ALERT=\"No package for module=$module filename=$real\""
                found=$((found+1))
                continue
            fi

            # Verify each package (apk: each directory) once. Module files are
            # world-readable, so this doesn't need root.
            case "$pm" in
                apk) key="${p%/*}" ;;
                *)   key="$pkg" ;;
            esac
            if [[ -z "${verify[$key]+set}" ]]
            then
                case "$pm" in
                    dpkg) verify[$key]="$(dpkg --verify "$pkg" 2>/dev/null)" ;;
                    rpm)  verify[$key]="$(rpm -V "$pkg" 2>/dev/null)" ;;
                    apk)  verify[$key]="$(apk audit --system "$key" 2>/dev/null)" ;;
                esac
            fi

            # Any verify line naming this module means it differs from the package
            if _myprocsigs_listed "${verify[$key]}" "$filename" "$real" "${real#/usr}" \
                "${filename#/}" "${real#/}" "${real#/usr/}"
            then
                echo "ALERT=\"Modified module=$module filename=$real package=$pkg\""
                modified=$((modified+1))
            fi
        done
        (( found > 0 )) && echo "Found $found modules without packages"
        (( modified > 0 )) && echo "Found $modified modules modified since install"
        if (( found == 0 && modified == 0 ))
        then
            echo "All kernel modules have packages and match them"
        fi
    }

fi

##################################################
function myunixclam()
{
    mkbanner "myunixclam" '#' yellow
    local freshclam clamscan confdir conf db log hint t
    local -a asroot=(sudo) targets paths

    case "$(uname -s 2>/dev/null)" in
        FreeBSD) hint="sudo pkg install -y clamav" ;;
        SunOS)   hint="sudo pkg install antivirus/clamav" ;;
        Linux)
            if command -v apt-get >/dev/null 2>&1
            then
                hint="sudo apt-get install -y clamav clamav-freshclam"
            elif command -v apk >/dev/null 2>&1
            then
                hint="apk add clamav (as root)"
            else
                hint="sudo dnf install -y clamav clamav-update"
            fi
            ;;
        *)
            echo "FAIL: myunixclam is for FreeBSD, OpenIndiana, Fedora, Ubuntu, and Alpine"
            return 1
            ;;
    esac

    freshclam="$(command -v freshclam)"
    clamscan="$(command -v clamscan)"
    if [[ -z "$freshclam" || -z "$clamscan" ]]
    then
        echo "FAIL: NO CLAMAV: RUN $hint"
        return 1
    fi
    (( EUID == 0 )) && asroot=()

    # Ask ClamAV which config dir it was built with, since every OS differs
    confdir="$(clamconf 2>/dev/null | awk '/^Checking configuration files in/ {print $NF; exit}')"
    if [[ -z "$confdir" ]]
    then
        for t in /etc/clamav /etc /usr/local/etc
        do
            [[ -e "$t/freshclam.conf" ]] && { confdir="$t"; break; }
        done
    fi
    if [[ -z "$confdir" ]]
    then
        echo "FAIL: can't find the ClamAV config directory"
        return 1
    fi
    conf="$confdir/freshclam.conf"
    if [[ ! -s "$conf" ]]
    then
        # Leave paths and DatabaseOwner to this build's defaults
        "${asroot[@]}" tee "$conf" >/dev/null <<EOF
DatabaseMirror    database.clamav.net
MaxAttempts       5
CompressLocalDatabase no
EOF
    fi
    # The config is root's, in a folder only root can write
    grep -q '^Example' "$conf" && "${asroot[@]}" perl -pi -e 's/^Example//' "$conf"
    if grep -q '^Example' "$conf"
    then
        echo "FAIL: comment out the Example line in $conf"
        return 1
    fi

    # clamscan doesn't read freshclam.conf, so pass it the database freshclam updates
    db="$(clamconf 2>/dev/null | awk -F'"' '/^Config file:/ { f = ($0 ~ /freshclam/) } f && /^DatabaseDirectory = / { print $2; exit }')"

    # A running freshclam daemon holds the update lock and keeps the database current
    if pgrep -x freshclam >/dev/null 2>&1
    then
        echo "SKIPPING freshclam.  The freshclam daemon is already updating the database"
    else
        "${asroot[@]}" nice "$freshclam" --show-progress -v >/dev/null 2>&1
    fi

    targets=(
        ${VIRTUAL_ENV:+"$VIRTUAL_ENV"}
        "${HOME}"/Downloads
        "${HOME}"/Documents
        "${HOME}"/.cpan
        "${HOME}"/.local
        "${HOME}"/.npm
        "${HOME}"/.vscode
        "${HOME}"/.vscode-server
        "${HOME}"/.mozilla/firefox/*/extensions
        "${HOME}"/snap/firefox/common/.mozilla/firefox/*/extensions
        "${HOME}"/.var/app/org.mozilla.firefox/.mozilla/firefox/*/extensions
    )
    for t in "${targets[@]}"
    do
        [[ -e "$t" ]] && paths+=("$t")
    done
    if (( ${#paths[@]} == 0 ))
    then
        echo "FAIL: nothing to scan"
        return 1
    fi

    log="${HOME}/.cache/clamscan.log"
    rm -f "$log" >/dev/null 2>&1
    mkdir -p "${HOME}/.cache" || return 1

    # Show a running clock while clamscan works. It writes to /dev/tty so
    # it stays out of the log when the output is piped to tee.
    local start=$SECONDS timer_pid="" oldtrap elapsed
    if ( : >/dev/tty ) 2>/dev/null
    then
        # The 2>/dev/null hides bash's "[1] PID" job notice
        {
            while :
            do
                elapsed=$(( SECONDS - start ))
                printf '\r\033[Kclamscan running: %02d:%02d:%02d' \
                    $(( elapsed / 3600 )) $(( elapsed % 3600 / 60 )) $(( elapsed % 60 ))
                sleep 1
            done >/dev/tty &
        } 2>/dev/null
        timer_pid=$!
    fi
    # Ctrl+C stops clamscan but still falls through to stop the clock
    oldtrap="$(trap -p INT)"
    trap ':' INT

    # Rootless podman storage is huge and mostly unreadable by its owner
    nice "$clamscan" -r -i \
        ${db:+--database="$db"} \
        --detect-pua=no \
        --fail-if-cvd-older-than=7 \
        --exclude-dir="^$HOME/\.local/share/containers" \
        --max-filesize=500M --max-scansize=1000M --max-dir-recursion=30 \
        --log="$log" \
        "${paths[@]}" >/dev/null 2>&1

    if [[ -n "$timer_pid" ]]
    then
        # The 2>/dev/null hides bash's "Terminated" job notice
        { kill "$timer_pid" && wait "$timer_pid"; } 2>/dev/null
        printf '\r\033[K' >/dev/tty
    fi
    if [[ -n "$oldtrap" ]]
    then
        eval "$oldtrap"
    else
        trap - INT
    fi
    elapsed=$(( SECONDS - start ))
    printf 'clamscan took %02d:%02d:%02d\n' \
        $(( elapsed / 3600 )) $(( elapsed % 3600 / 60 )) $(( elapsed % 60 ))
    mkbanner "CLAMSCAN RESULTS" '-' yellow
    cat "$log"
}

##################################################
# Like mymacpatchall and mywinpatchall, for FreeBSD, OpenBSD, NetBSD,
# OpenIndiana, Haiku, and Linux with apt, dnf or apk: patch the OS and its
# packages (and pkgsrc where installed), then patchmods, then the ClamAV,
# running-program and kernel-module checks this OS has. Each step's output
# is also saved to /tmp/<step>.log.
function mynixpatchall()
{
    mkbanner "mynixpatchall" '#' yellow
    local os pm
    os="$(uname -s 2>/dev/null)"

    # Run as root, or as a user with sudo: each step runs its root commands
    # through sudo, and patchmods and myunixclam then work on that user's own
    # modules and files rather than root's. Ask for the password now, not
    # partway through a step. (Haiku has a single user, and no sudo.)
    case "$os" in
        Linux|FreeBSD|OpenBSD|NetBSD|SunOS)
            if (( EUID != 0 ))
            then
                if ! command -v sudo >/dev/null 2>&1
                then
                    echo "FAIL: sudo isn't installed: run as root, or install and set up sudo"
                    return 1
                fi
                if ! sudo -v
                then
                    echo "FAIL: sudo didn't work: run as root, or as a user with sudo"
                    return 1
                fi
            fi
            ;;
    esac

    case "$os" in
        Linux)
            for pm in apt dnf apk ''
            do
                [[ -n "$pm" ]] && command -v "$pm" >/dev/null 2>&1 && break
            done
            if [[ -z "$pm" ]]
            then
                echo "FAIL: no apt, dnf, or apk found"
                return 1
            fi
            "patch$pm" 2>&1 |tee "/tmp/patch$pm.log"
            if command -v brew >/dev/null 2>&1 || [[ -x /home/linuxbrew/.linuxbrew/bin/brew ]]
            then
                patchlinuxbrew 2>&1 |tee /tmp/patchlinuxbrew.log
            fi
            ;;
        FreeBSD) patchfreebsd 2>&1 |tee /tmp/patchfreebsd.log ;;
        OpenBSD) patchopenbsd 2>&1 |tee /tmp/patchopenbsd.log ;;
        NetBSD)  patchpkgin 2>&1 |tee /tmp/patchpkgin.log ;;
        SunOS)
            # It has its own order (ZFS cleanup first, pkg update after the scan)
            myopenindianapatchall
            return
            ;;
        Haiku)   patchhaiku 2>&1 |tee /tmp/patchhaiku.log ;;
        Darwin)
            echo "FAIL: on macOS, run mymacpatchall"
            return 1
            ;;
        CYGWIN*)
            echo "FAIL: on Windows, run mywinpatchall"
            return 1
            ;;
        *)
            echo "FAIL: mynixpatchall is for FreeBSD, OpenBSD, NetBSD, OpenIndiana, Haiku, and Linux (apt, dnf, apk)"
            return 1
            ;;
    esac

    # pkgsrc, where it's installed alongside the OS's packages (NetBSD's is above)
    if [[ "$os" != NetBSD ]] &&
        { command -v pkgin >/dev/null 2>&1 || [[ -x /opt/pkg/bin/pkgin || -x /opt/local/bin/pkgin ]]; }
    then
        patchpkgin 2>&1 |tee /tmp/patchpkgin.log
    fi

    mkbanner "patchmods" '#' yellow
    patchmods

    # myunixclam knows these OSes' ClamAV packages
    case "$os" in
        Linux|FreeBSD) myunixclam 2>&1 |tee /tmp/myunixclam.log ;;
    esac

    # Running programs and kernel modules not from a package, or changed since
    case "$os" in
        Linux)
            mylinuxprocsigs 2>&1 |tee /tmp/mylinuxprocsigs.log
            modpkgcheck 2>&1 |tee /tmp/modpkgcheck.log
            ;;
        FreeBSD)
            myfreebsdprocsigs 2>&1 |tee /tmp/myfreebsdprocsigs.log
            freebsdmodpkgcheck 2>&1 |tee /tmp/freebsdmodpkgcheck.log
            ;;
        OpenBSD) myopenbsdprocsigs 2>&1 |tee /tmp/myopenbsdprocsigs.log ;;
        NetBSD)  mynetbsdprocsigs 2>&1 |tee /tmp/mynetbsdprocsigs.log ;;
    esac
}

##################################################
function highlight()
{
    if [ -z "$1" ]
    then
        echo "Usage: <command> | highlight <pattern> [color]" >&2
        echo -e "Colors:\n\tred\n\tgreen\n\tyellow\n\tblue\n\tpurple\n\tcyan\n\twhite\n\tbg-red\n\tbg-yellow"

        return 1
    fi
    local pattern="$1"
    local color="${2:-cyan}"
    local code
    local grepcmd

    case "$color" in
        red)     code="1;31" ;;
        green)   code="1;32" ;;
        yellow)  code="1;33" ;;
        blue)    code="1;34" ;;
        magenta|purple) code="1;35" ;;
        cyan)    code="1;36" ;;
        white)   code="1;37" ;;
        # Background colors
        bg-red)    code="41;97;1" ;;
        bg-yellow) code="43;30;1" ;;
        *)       code="$color" ;; # Fallback: allows raw ANSI like "0;35" or "48;5;208"
    esac

    if grep --help 2>&1 |grep -q color \
    && [[ "${PIPESTATUS[1]}" == 0 ]] \
    && command -v ggrep >/dev/null 2>&1
    then
        grepcmd='ggrep'
    else
        grepcmd='grep'
    fi
    GREP_COLORS="mt=$code" $grepcmd -E --color=always "$pattern|$"
}

##################################################
function shellcolors()
{
    for i in {0..255}
    do
        reg="\e[${i}m"
        bold="\e[${i};1m"
        bak="\e[$((i+10))m"
        reset="\e[0m"
        name="COLOR$i"
        printf "%-10s ${reg}%-10s${reset} ${bold}%-10s${reset} ${bak}%-10s${reset}\n" \
        "$name" "Text" "Bold" "  BG  "
    done
}

##################################################
function mybeep()
{
    echo -e "\a\a\a\a\a"
    sleep 3
    echo -e "\a\a\a\a\a"
    sleep 3
    echo -e "\a\a\a\a\a"
}

##################################################
function urldecode()
{
    local url_encoded="${1//+/ }"
    printf '%b\n' "${url_encoded//%/\\x}"
}

##################################################
function mytfdoc()
{
    if [[ ! -d ".terraform" ]]
    then
        echo "This is not a terraform dir"
        return 1
    fi
    mkdir -p docs >/dev/null 2>&1
    terraform-docs markdown . --output-file docs/tfdoc.md
    terraform-docs json . --output-file docs/tfdoc.json
    terraform-docs tfvars hcl . --output-file docs/tfdoc.tfvars.hcl
    terraform-docs tfvars json . --output-file docs/tfdoc.tfvars.json
    terraform-docs toml . --output-file docs/tfdoc.toml
    terraform-docs xml . --output-file docs/tfdoc.xml
    terraform-docs yaml . --output-file docs/tfdoc.yaml
    terraform graph -type=plan |terraform-graph-beautifier --output docs/tfgraph.html
}

##################################################
function tferaws()
{
    local accountname
    local res

    if [[ -n "$1" ]]
    then
        accountname="$1"
    else
        echo "FAIL: must provide account name as arg 1"
        return 1
    fi

    if [[ -z "$AWS_REGION" ]]
    then
        echo "FAIL: AWS_REGION is not set"
        return 1
    fi

    if [[ -z "$AWS_PROFILE" ]]
    then
        echo "FAIL: AWS_PROFILE is not set"
        return 1
    fi

    for res in $(terraformer import aws list |grep -v identitystore)
    do
        terraformer import aws \
            --resources="${res}" \
            --regions="${AWS_REGION}" \
            --profile="${AWS_PROFILE}" \
            --path-pattern="${accountname}/${AWS_REGION}/${res}"
    done
}

##################################################
function tferazure()
{
    local accountname
    local subscription_id
    local subscription_name
    local res

    if [[ -n "$1" ]]
    then
        accountname="$1"
    else
        echo "FAIL: must provide account name as arg 1"
        return 1
    fi

    subscription_id="$(az account show --query id -o tsv)"
    subscription_name="$(az account show --query name -o tsv)"

    if [[ -z "$subscription_id" ]]
    then
        echo "FAIL: unable to determine active Azure subscription"
        return 1
    fi

    export ARM_SUBSCRIPTION_ID="$subscription_id"

    for res in $(terraformer import azure list)
    do
        terraformer import azure \
            --resources="${res}" \
            --path-pattern="${accountname}/${subscription_name}/${res}"
    done
}

##################################################
function tferk8s()
{
    local context
    local res

    context="$(kubectl config current-context)"

    if [[ -z "$context" ]]
    then
        echo "FAIL: unable to determine current Kubernetes context"
        return 1
    fi

    export KUBE_CONFIG_PATH="${KUBECONFIG:-$HOME/.kube/config}"
    export KUBE_CTX="$context"

    for res in $(terraformer import kubernetes list)
    do
        terraformer import kubernetes \
            --resources="${res}" \
            --path-pattern="${context}/${res}"
    done
}

##################################################
function mycheckov()
{
    terraform init
    terraform plan --out delme.binary
    terraform show -json delme.binary | jq > delme.json
    checkov -f delme.json
}

##################################################
function failalarm()
{
    mkbanner "FAIL" '#' red
    local reg
    local bold
    local bak
    local reset
    local name
    local i
    for i in {30..37}
    do
        reg="\e[${i}m"
        bold="\e[${i};1m"
        bak="\e[$((i+10))m"
        reset="\e[0m"
        name="FAIL"
        printf "${bold}%-10s${reset} ${bak}%-10s${reset} " \
            "$name" "$name"
    done
    echo ''
    mkbanner "FAIL" '#' red
    false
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
function mysysinfo()
{
    local lbl=$'\e[96;1m' dim=$'\e[2m' rst=$'\e[0m'
    local os kernel arch cpu cores ncpu load up s secs hsecs boot b k
    local memtotal memavail swaptotal swapused dfopt ro l1 l5 l15 sys n v ext
    local reg='/proc/registry/HKEY_LOCAL_MACHINE/SOFTWARE/Microsoft/Windows NT/CurrentVersion'
    local -a info words
    local -x IFS=$' \t\n'

    #printf '%*s\n' "${COLUMNS:-$(tput cols)}" '' | tr ' ' '-'
    mkbanner "SYSTEM INFO" '=' yellow

    kernel="$(uname -sr 2>/dev/null)"
    arch="$(uname -m 2>/dev/null)"
    sys="$(uname -s 2>/dev/null)"
    case "$sys" in
        Linux|CYGWIN*)
            if [[ -d "$reg" ]]
            then
                os="$(tr -d '\0' <"$reg/ProductName" 2>/dev/null)"
                b="$(tr -d '\0' <"$reg/CurrentBuild" 2>/dev/null)"
                # Windows 11 still reports its ProductName as Windows 10
                (( ${b:-0} >= 22000 )) && os="${os/Windows 10/Windows 11}"
                os="$os $(tr -d '\0' <"$reg/DisplayVersion" 2>/dev/null) (build $b)"
            else
                os="$(awk '/^PRETTY_NAME=/ { v = substr($0, 13); gsub(/"/, "", v); print v }' /etc/os-release 2>/dev/null)"
            fi
            cpu="$(awk -F': *' '/^model name/ { print $2; exit }' /proc/cpuinfo 2>/dev/null)"
            # ARM's /proc/cpuinfo has no model name
            [[ -z "$cpu" ]] && cpu="$(lscpu 2>/dev/null | awk -F': *' '/^Model name/ { print $2; exit }')"
            read -r memtotal memavail swaptotal swapused < <(awk '
                /^MemTotal:/ { t = $2 } /^MemAvailable:/ { a = $2 } /^MemFree:/ { f = $2 }
                /^SwapTotal:/ { st = $2 } /^SwapFree:/ { sf = $2 }
                END { if (!a) a = f
                    printf "%.0f %.0f %.0f %.0f\n", t * 1024, a * 1024, st * 1024, (st - sf) * 1024 }' /proc/meminfo 2>/dev/null)
            ;;
        Darwin)
            os="$(sw_vers 2>/dev/null | awk -F':[ \t]*' '
                /ProductName/ { n = $2 } /ProductVersion/ { v = $2 } /BuildVersion/ { b = $2 }
                END { print n " " v " (" b ")" }')"
            cpu="$(sysctl -n machdep.cpu.brand_string 2>/dev/null)"
            if [[ "$(sysctl -n hw.nperflevels 2>/dev/null)" == 2 ]]
            then
                cores="($(sysctl -n hw.perflevel0.logicalcpu)P+$(sysctl -n hw.perflevel1.logicalcpu)E)"
            fi
            memtotal="$(sysctl -n hw.memsize 2>/dev/null)"
            # Same "available" as the Mac free(): free + file cache + purgeable
            memavail="$(vm_stat 2>/dev/null | awk '
                NR == 1 { match($0, /page size of [0-9]+/); ps = substr($0, RSTART + 13, RLENGTH - 13); next }
                { split($0, kv, ":"); v = kv[2]; gsub(/[^0-9]/, "", v); p[kv[1]] = v }
                END { printf "%.0f\n", (p["Pages free"] + p["File-backed pages"] + p["Pages purgeable"]) * ps }')"
            # "total = 2048.00M  used = 1024.50M  free = 1023.50M  (encrypted)"
            read -r swaptotal swapused < <(sysctl -n vm.swapusage 2>/dev/null | awk '
                function b(s) { return s * (s ~ /G$/ ? 1073741824 : s ~ /M$/ ? 1048576 : s ~ /K$/ ? 1024 : 1) }
                $1 == "total" { printf "%.0f %.0f\n", b($3), b($6) }')
            ;;
        FreeBSD)
            os="$(freebsd-version 2>/dev/null)"
            os="${os:+FreeBSD $os}"
            cpu="$(sysctl -n hw.model 2>/dev/null)"
            read -r memtotal memavail < <(sysctl -n hw.physmem hw.pagesize \
                vm.stats.vm.v_free_count vm.stats.vm.v_inactive_count 2>/dev/null |
                awk '{ v[NR] = $1 } END { printf "%.0f %.0f\n", v[1], (v[3] + v[4]) * v[2] }')
            ;;
        OpenBSD|NetBSD)
            cpu="$(sysctl -n hw.model 2>/dev/null)"
            # NetBSD's 64-bit total is hw.physmem64; OpenBSD's is hw.physmem, and its
            # sysctl exits 0 on unknown names, so test the output, not the status
            memtotal="$(sysctl -n hw.physmem64 2>/dev/null)"
            [[ -n "$memtotal" ]] || memtotal="$(sysctl -n hw.physmem 2>/dev/null)"
            memavail="$(vmstat -s 2>/dev/null | awk '
                /bytes per page/ { ps = $1 } /pages free$/ { f = $1 } /pages inactive$/ { i = $1 }
                END { printf "%.0f\n", (f + i) * ps }')"
            ;;
        SunOS)
            os="$(awk '{ sub(/^[ \t]+/, ""); print; exit }' /etc/release 2>/dev/null)"
            cpu="$(psrinfo -pv 2>/dev/null | awk '{ l = $0 } END { sub(/^[ \t]+/, "", l); print l }')"
            read -r memtotal memavail < <(kstat -p unix:0:system_pages:physmem \
                unix:0:system_pages:freemem 2>/dev/null |
                awk -v ps="$(pagesize 2>/dev/null)" '
                    /physmem/ { t = $2 } /freemem/ { f = $2 }
                    END { printf "%.0f %.0f\n", t * ps, f * ps }')
            boot="$(kstat -p unix:0:system_misc:boot_time 2>/dev/null | awk '{ print $2 }')"
            # swap -l counts 512-byte blocks
            read -r swaptotal swapused < <(swap -l 2>/dev/null | awk '
                NR > 1 { t += $4; f += $5 } END { if (NR > 1) printf "%.0f %.0f\n", t * 512, (t - f) * 512 }')
            ;;
    esac

    # BSD swap: FreeBSD prints "Total: 2097152 0", OpenBSD and NetBSD print
    # "total: 2097152 1K-blocks allocated, 0 used, 2097152 available"
    if [[ -z "$swaptotal" ]] && command -v swapctl >/dev/null 2>&1
    then
        read -r swaptotal swapused < <(swapctl -sk 2>/dev/null | awk '
            tolower($1) == "total:" { u = ($3 ~ /^[0-9]+$/) ? $3 : $5; printf "%.0f %.0f\n", $2 * 1024, u * 1024 }')
    fi

    if [[ -z "$os" || "$os" == "$kernel" ]]
    then
        os="$kernel, $arch"
    else
        os="$os, $kernel, $arch"
    fi
    read -ra words <<<"${cpu:-$(uname -p 2>/dev/null)}"
    cpu="${words[*]}"
    ncpu="$(getconf _NPROCESSORS_ONLN 2>/dev/null)"
    ncpu="${ncpu:-${PSCPUCOUNT#/}}"

    if [[ -r /proc/loadavg ]]
    then
        read -r l1 l5 l15 _ </proc/loadavg
        load="$l1 $l5 $l15"
    else
        s="$(uptime 2>/dev/null)"
        load="${s##*load average*: }"
        load="${load//,/}"
    fi

    if [[ -r /proc/uptime ]]
    then
        read -r secs _ </proc/uptime
        secs="${secs%.*}"
        # lxcfs already gives a container its own /proc/uptime; without it a container
        # sees the host's, and has been up as long as its PID 1. PID 1's start time
        # (stat field 22) is in clock ticks since host boot, within seconds of it on a host
        if [[ -r /proc/1/stat && "$(</proc/mounts)" != *" /proc/uptime fuse.lxcfs "* ]]
        then
            s="$(</proc/1/stat)"
            read -ra words <<<"${s##*) }"
            k=$(( ${words[19]:-0} / $(getconf CLK_TCK 2>/dev/null || echo 100) ))
            (( k > 60 && k < secs )) && hsecs=$secs secs=$(( secs - k ))
        fi
    else
        [[ -z "$boot" ]] && boot="$(sysctl -n kern.boottime 2>/dev/null)"
        # macOS and FreeBSD print "{ sec = N, usec = N } date", OpenBSD prints N
        [[ "$boot" =~ sec\ =\ ([0-9]+) ]] && boot="${BASH_REMATCH[1]}"
        [[ "$boot" =~ ^[0-9]+$ ]] && secs=$(( ${EPOCHSECONDS:-$(date +%s)} - boot ))
    fi
    if [[ -n "$secs" ]]
    then
        up="$((secs / 86400))d $((secs % 86400 / 3600))h $((secs % 3600 / 60))m"
        up="${up#0d }"
        if [[ -n "$hsecs" ]]
        then
            s="$((hsecs / 86400))d $((hsecs % 86400 / 3600))h $((hsecs % 3600 / 60))m"
            up="$up ${dim}(container; host ${s#0d })${rst}"
        fi
    else
        s="$(uptime 2>/dev/null)"
        up="${s#*up }"
        up="${up%,*user*}"
        up="${up%,*load*}"
    fi

    info=(
        Host   "$HOSTNAME"
        User   "$USER (uid $UID)"
        OS     "$os"
        CPU    "$cpu, $ncpu cpus${cores:+ $cores}"
        Load   "$load (1, 5, 15 min)"
        Uptime "$up"
    )

    # Each source emits "A|iface|addr[/len]|netmask" and "R|gateway|iface";
    # temporary and deprecated IPv6 addresses are dropped at the source
    while IFS='|' read -r n v
    do
        info+=("$n" "$v")
    done < <(
        if [[ "$sys" == CYGWIN* ]]
        then
            # English ipconfig only; "Default Gateway" may continue on the next lines
            ipconfig 2>/dev/null | awk '
                { sub(/\r$/, "") }
                /^[^ \t]/ { ifc = $0; sub(/^.* adapter /, "", ifc); sub(/:$/, "", ifc); gw = 0; next }
                / : / { gw = 0; v = $0; sub(/^[^:]*: */, "", v) }
                !/ : / { v = $0 }
                { gsub(/^ +| +$/, "", v); sub(/\(.*/, "", v) }
                /IPv4 Address/ { a = v }
                /IPv6 Address/ && !/Temporary|Link-local/ { print "A|" ifc "|" v }
                /Subnet Mask/ && a != "" { print "A|" ifc "|" a "|" v; a = "" }
                /Default Gateway/ { gw = 1 }
                gw && v ~ /^[0-9]+\.[0-9.]+$/ && !r++ { print "R|" v "|" ifc }'
        elif [[ "$sys" == Linux ]] && command -v ip >/dev/null 2>&1
        then
            ip -o addr show 2>/dev/null | awk '
                / temporary| deprecated/ { next }
                {
                    ifc = $2; sub(/@.*/, "", ifc); a = $4
                    # Point-to-point: "inet 10.8.0.2 peer 10.8.0.1/32"
                    if (a !~ /\// && $5 == "peer") { p = $6; sub(/^[^\/]*/, "", p); a = a p }
                    print "A|" ifc "|" a
                }'
            ip route show default 2>/dev/null | awk 'NR == 1 {
                for (i = 1; i < NF; i++) { if ($i == "via") g = $(i + 1); if ($i == "dev") d = $(i + 1) }
                print "R|" g "|" d }'
        else
            # BSD/macOS/Solaris/net-tools ifconfig: hex, dotted or "Mask:" netmasks,
            # "prefixlen N", or the length already on the address
            ifconfig -a 2>/dev/null | awk '
                /^[^ \t]/ { ifc = $1; sub(/:$/, "", ifc) }
                $1 == "inet" || $1 == "inet6" {
                    a = $2; m = ""
                    if (a == "addr:") a = $3
                    sub(/^addr:/, "", a)
                    for (i = 3; i <= NF; i++) {
                        if ($i == "netmask") m = $(i + 1)
                        else if ($i ~ /^Mask:/) m = substr($i, 6)
                        else if ($i == "prefixlen") a = a "/" $(i + 1)
                        else if ($i == "temporary" || $i == "deprecated") next
                    }
                    sub(/%[^\/]*/, "", a)
                    print "A|" ifc "|" a "|" m
                }'
            { route -n get default 2>/dev/null || netstat -rn 2>/dev/null; } | awk '
                $1 == "gateway:" { g = $2 } $1 == "interface:" { d = $2 }
                ($1 == "default" || $1 == "0.0.0.0") && g d == "" { g = $2; d = $NF }
                END { if (g d != "") print "R|" g "|" d }'
        fi | awk -F'|' '
            function bits(m,  n, i, v, o) {
                if (m ~ /\./) {
                    split(m, o, ".")
                    for (i = 1; i <= 4; i++) for (v = o[i] + 0; v > 0; v = int(v / 2)) n += v % 2
                } else {
                    sub(/^0x/, "", m); m = tolower(m)
                    for (i = 1; i <= length(m); i++)
                        for (v = index("0123456789abcdef", substr(m, i, 1)) - 1; v > 0; v = int(v / 2)) n += v % 2
                }
                return n + 0
            }
            $1 == "R" { gw = $2; dev = $3; next }
            $1 != "A" || tolower($3) ~ /^(127\.|169\.254\.|::1(\/|$)|fe80:)/ { next }
            {
                a = $3
                if (a !~ /\// && $4 != "") a = a "/" bits($4)
                if (!($2 in addrs)) { order[++n] = $2; addrs[$2] = a }
                else if (index(", " addrs[$2] ", ", ", " a ", ") == 0) addrs[$2] = addrs[$2] ", " a
                if (length($2) > w) w = length($2)
            }
            END {
                # Default route interface first
                lbl = "Network"
                if (dev in addrs) { printf "%s|%-" w "s  %s\n", lbl, dev, addrs[dev]; lbl = "" }
                for (i = 1; i <= n; i++) {
                    if (order[i] == dev) continue
                    printf "%s|%-" w "s  %s\n", lbl, order[i], addrs[order[i]]; lbl = ""
                }
                if (gw dev == "") print "Gateway|none"
                else print "Gateway|" (gw != "" ? gw : "direct") (dev != "" ? " on " dev : "")
            }'
    )

    # Runs at every interactive login, so keep it short when offline: both
    # lookups run at once with a 1s timeout. dig +short prints ";;" errors on
    # stdout, so only keep address-shaped answers
    if command -v dig >/dev/null 2>&1
    then
        ext="$( {
            dig -4 +short +time=1 +tries=1 A myip.opendns.com @resolver1.opendns.com &
            dig -6 +short +time=1 +tries=1 AAAA myip.opendns.com @resolver1.opendns.com &
            wait
        } 2>/dev/null | awk '
            /^[0-9]+(\.[0-9]+)+$/ && v4 == "" { v4 = $0 }
            /:/ && /^[0-9A-Fa-f:]+$/ && v6 == "" { v6 = $0 }
            END { print v4 (v4 != "" && v6 != "" ? ", " : "") v6 }')"
        info+=(External "${ext:-unavailable}")
    else
        info+=(External "dig not installed")
    fi

    for (( k = 0; k < ${#info[@]}; k += 2 ))
    do
        printf '  %s%-8s%s %s\n' "$lbl" "${info[k]}" "$rst" "${info[k+1]}"
    done

    # -l keeps df off network mounts, which can hang a new shell
    if df -Plk / >/dev/null 2>&1
    then
        dfopt=-Plk
    else
        dfopt=-lk
    fi
    # Read-only mounts (disk images, ISOs) always look full, so skip them
    ro="$(mount 2>/dev/null | awk '/[(, ](ro|read-only)[,)]/ {
        sub(/^[^ ]+ on /, ""); sub(/ type [^ ]+ \(.*$/, ""); sub(/ \([^()]*\)$/, "")
        printf "%s|", $0 }')"
    printf '  %s%-22s %7s %7s %7s %5s%s\n' "$dim" "" size used avail use "$rst"
    {
        [[ "${memtotal:-0}" -gt 0 ]] \
            && echo "Memory|$memtotal|$(( memtotal - memavail ))|$memavail"
        [[ -n "$swaptotal" ]] && echo "Swap|$swaptotal|$swapused|$(( swaptotal - swapused ))"
        df "$dfopt" 2>/dev/null | awk -v ro="|$ro" '
            NR == 1 { next }
            {
                dev = $1; mnt = $6
                for (i = 7; i <= NF; i++) mnt = mnt " " $i
                if (mnt != "/" && index(ro, "|" mnt "|")) next
                if (dev ~ /^[A-Za-z]:/) {
                    # Cygwin and WSL drive letters: show each drive once. Cygwin df
                    # folds C: into its root ("C:/cygwin64 ... /"), so keep "/" too
                    if (mnt != "/" && mnt !~ /^(\/cygdrive|\/mnt)?\/[A-Za-z]$/) next
                    dev = toupper(substr(dev, 1, 1))
                } else if (mnt != "/" && (dev !~ /^\/dev\// || dev ~ /^\/dev\/loop/)) next
                # macOS APFS helper volumes and Xcode simulator runtimes
                if (mnt ~ /^\/System\/Volumes\// && mnt != "/System/Volumes/Data") next
                if (mnt ~ /^\/Library\/Developer\/CoreSimulator\//) next
                if (seen[dev]++) next
                printf "%s|%.0f|%.0f|%.0f\n", mnt, $2 * 1024, $3 * 1024, $4 * 1024
            }'
        # ZFS datasets share their pool, so report pools instead
        command -v zpool >/dev/null 2>&1 \
            && zpool list -Hp -o name,size,alloc,free 2>/dev/null \
            | awk -F'\t' '{ printf "pool %s|%s|%s|%s\n", $1, $2, $3, $4 }'
    } | awk -F'|' '
        function h(b,  u, i) {
            split("B K M G T P", u, " ")
            for (i = 1; b >= 1024 && i < 6; i++) b /= 1024
            return sprintf((i > 1 && b < 10) ? "%.1f%s" : "%.0f%s", b, u[i])
        }
        function bar(p,  n, i, s) {
            n = int(p / 5 + 0.5)
            s = "\033[" (p >= 90 ? 31 : p >= 70 ? 33 : 32) "m"
            for (i = 1; i <= 20; i++) s = s (i <= n ? "#" : i == n + 1 ? "\033[2m." : ".")
            return "[" s "\033[0m]"
        }
        NF >= 4 {
            name = length($1) > 22 ? "..." substr($1, length($1) - 18) : $1
            p = ($3 + $4) > 0 ? $3 * 100 / ($3 + $4) : 0
            printf "  %-22s %7s %7s %7s %4d%%  %s\n", name, h($2), h($3), h($4), p, bar(p)
        }'
    #printf '%*s\n' "${COLUMNS:-$(tput cols)}" '' | tr ' ' '-'
    mkbanner "================================" '=' yellow

    return 0
}

##################################################
# Usage: mytemps [-f]   (-f for Fahrenheit)
# Hardware temperatures from what each OS exposes: Linux (Alpine, OpenWrt,
# Raspberry Pi, WSL) sysfs, macOS, FreeBSD/OpenBSD/NetBSD sysctl and envstat,
# Solaris/illumos PICL and fmtopo, Haiku ACPI, Windows WMI; plus nvidia-smi,
# smartctl and ipmitool when they're installed
function mytemps()
{
    local lbl=$'\e[96;1m' rst=$'\e[0m'
    local unit=C deg='' sys d f n v s b i base label crit hint nlbl note ps
    local -a flags=("under-voltage" "freq capped" "throttled" "soft temp limit")
    local -A count idx

    case "$1" in
        '') ;;
        -f) unit=F ;;
        *)  echo "Usage: mytemps [-f]"; return 1 ;;
    esac
    [[ "${LC_ALL:-${LC_CTYPE:-$LANG}}" == *[Uu][Tt][Ff]* ]] && deg='°'
    sys="$(uname -s 2>/dev/null)"

    # Windows, from Cygwin/MSYS or WSL. Emits "label|celsius|crit". Passed
    # base64 so there is no quoting to survive Windows command-line parsing
    # shellcheck disable=SC2016
    ps='
        $ErrorActionPreference = "SilentlyContinue"
        $ic = [Globalization.CultureInfo]::InvariantCulture
        function emit($n, $t, $c) { [string]::Format($ic, "{0}|{1:0.0}|{2:0.0}", $n, $t, $c) }
        # ACPI zones: the perf counter needs no admin, MSAcpi does
        $z = Get-CimInstance -Namespace root/cimv2 -ClassName Win32_PerfFormattedData_Counters_ThermalZoneInformation
        foreach ($i in $z) {
            $k = if ($i.HighPrecisionTemperature) { $i.HighPrecisionTemperature / 10 } else { $i.Temperature }
            emit ("acpi " + ($i.Name -replace "^\\_TZ\.", "")) ($k - 273.15)
        }
        if (-not $z) {
            foreach ($i in (Get-CimInstance -Namespace root/wmi -ClassName MSAcpi_ThermalZoneTemperature)) {
                emit ("acpi " + ($i.InstanceName -replace "^.*\\", "")) ($i.CurrentTemperature / 10 - 273.15) ($i.CriticalTripPoint / 10 - 273.15)
            }
        }
        # CPU cores and the rest, only while LibreHardwareMonitor or OpenHardwareMonitor runs
        foreach ($ns in "LibreHardwareMonitor", "OpenHardwareMonitor") {
            foreach ($i in (Get-CimInstance -Namespace root/$ns -ClassName Sensor | Where-Object SensorType -eq Temperature)) {
                emit ($i.Parent + " " + $i.Name) $i.Value
            }
        }
        # Drives, admin only
        foreach ($d in (Get-PhysicalDisk)) {
            $r = $d | Get-StorageReliabilityCounter
            if ($r.Temperature) { emit $d.FriendlyName $r.Temperature }
        }'
    ps="$(printf '%s' "$ps" | iconv -f UTF-8 -t UTF-16LE 2>/dev/null | base64 | tr -d '\n')"

    mkbanner "TEMPERATURES" '#' yellow

    case "$sys" in
        Linux)
            hint="no hwmon or thermal zones (VM or container?)" ;;
        Darwin)
            hint="Apple Silicon needs smctemp or macmon (brew install smctemp)" ;;
        FreeBSD)
            hint="kldload coretemp (Intel) or amdtemp (AMD), and add it to /boot/loader.conf" ;;
        SunOS)
            (( EUID == 0 )) || hint="run as root to read fmtopo sensors" ;;
        CYGWIN*|MINGW*|MSYS*)
            hint="Windows hides most sensors: run as Administrator, or run LibreHardwareMonitor" ;;
    esac

    if ! {
        case "$sys" in
            Linux)
                # hwmon covers CPU, chipset, GPU, NVMe and (with drivetemp) disks.
                # A name several devices share (two NVMe drives) gets an index
                for d in /sys/class/hwmon/hwmon*
                do
                    # Kernels before 3.15 kept the attributes under device/
                    [[ -r "$d/name" ]] || d="$d/device"
                    [[ -r "$d/name" ]] && n="$(<"$d/name")" && count[$n]=$(( ${count[$n]:-0} + 1 ))
                done
                {
                    for d in /sys/class/hwmon/hwmon*
                    do
                        [[ -r "$d/name" ]] || d="$d/device"
                        [[ -r "$d/name" ]] || continue
                        n="$(<"$d/name")"
                        v="$n"
                        (( count[$n] > 1 )) && v="$n.$(( idx[$n]++ ))"
                        for f in "$d"/temp*_input
                        do
                            [[ -r "$f" ]] || continue
                            base="${f%_input}"
                            label="${base##*/}"
                            [[ -r "${base}_label" ]] && label="$(<"${base}_label")"
                            crit=""
                            [[ -r "${base}_crit" ]] && crit="$(<"${base}_crit")"
                            [[ -z "$crit" && -r "${base}_max" ]] && crit="$(<"${base}_max")"
                            echo "$v $label|$(<"$f")|$crit"
                        done
                    done
                    # Thermal zones that didn't register a hwmon (its name swaps - for _);
                    # crit is the "critical" trip, else "passive", where throttling starts
                    for d in /sys/class/thermal/thermal_zone*
                    do
                        [[ -r "$d/temp" ]] || continue
                        n="$(<"$d/type")"
                        [[ -n "${count[${n//-/_}]}" ]] && continue
                        [[ "$n" == x86_pkg_temp && -n "${count[coretemp]}" ]] && continue
                        crit="" v=""
                        for f in "$d"/trip_point_*_type
                        do
                            case "$(<"$f")" in
                                passive)  [[ -z "$v" ]] && v="$(<"${f%_type}_temp")" ;;
                                critical) crit="$(<"${f%_type}_temp")" ;;
                            esac
                        done
                        echo "${d##*/thermal_} $n|$(<"$d/temp")|${crit:-$v}"
                    done
                } | awk -F'|' '{ printf "%s|%s|%s\n", $1, $2 / 1000, ($3 != "" ? $3 / 1000 : "") }'
                # No sysfs sensors: old Pi firmware, or WSL (which can ask Windows)
                if [[ ! -e /sys/class/thermal/thermal_zone0 && ! -e /sys/class/hwmon/hwmon0 ]]
                then
                    if command -v vcgencmd >/dev/null 2>&1
                    then
                        # "temp=48.3'C"
                        v="$(vcgencmd measure_temp)"
                        v="${v#temp=}"
                        echo "soc|${v%%[!0-9.]*}|"
                    fi
                    command -v powershell.exe >/dev/null 2>&1 \
                        && powershell.exe -NoProfile -NonInteractive -EncodedCommand "$ps" | tr -d '\r'
                fi
                ;;
            Darwin)
                # osx-cpu-temp reads 0 on Apple Silicon, which the filter below drops
                if command -v smctemp >/dev/null 2>&1
                then
                    echo "cpu|$(smctemp -c)|"
                    echo "gpu|$(smctemp -g)|"
                elif command -v macmon >/dev/null 2>&1
                then
                    v="$(macmon pipe -s 1)"
                    [[ "$v" =~ \"cpu_temp_avg\":([0-9.]+) ]] && echo "cpu (avg)|${BASH_REMATCH[1]}|"
                    [[ "$v" =~ \"gpu_temp_avg\":([0-9.]+) ]] && echo "gpu (avg)|${BASH_REMATCH[1]}|"
                elif command -v osx-cpu-temp >/dev/null 2>&1
                then
                    echo "cpu|$(osx-cpu-temp -c)|"
                    echo "gpu|$(osx-cpu-temp -g)|"
                fi
                # Intel SMC
                (( EUID == 0 )) && [[ "$(uname -m)" == x86_64 ]] \
                    && powermetrics --samplers smc -i 1 -n 1 | awk -F': *' '
                        / die temperature/ { sub(/ die temperature/, "", $1); print tolower($1) "|" $2 "|" }'
                # Laptop battery, in hundredths of a degree
                ioreg -rn AppleSmartBattery | awk '$1 == "\"Temperature\"" { printf "battery|%.1f|\n", $3 / 100 }'
                ;;
            FreeBSD)
                # coretemp/amdtemp and ACPI print "45.0C", as do the trip points, so
                # take tjmax/_CRT as crit and drop other limits. The Pi's is
                # millidegrees with no unit
                sysctl -a | awk '
                    $1 !~ /:$/ { next }
                    { n = $1; sub(/:$/, "", n); v = $2 + 0 }
                    n == "hw.cpufreq.temperature" && $2 ~ /^[0-9]+$/ { k[++m] = "hw.soc"; t["hw.soc"] = v / 1000; next }
                    $2 !~ /^-?[0-9.]+C$/ { next }
                    n ~ /\.coretemp\.tjmax$/ { sub(/\.coretemp\.tjmax$/, "", n); c[n] = v; next }
                    n ~ /\._CRT$/ { sub(/\._CRT$/, "", n); c[n] = v; next }
                    n ~ /\.(_[A-Za-z0-9]+|[a-z_]*(max|min|delta|limit|throttle|passive|active)[a-z_]*)$/ { next }
                    { sub(/\.temperature$/, "", n); k[++m] = n; t[n] = v }
                    END {
                        for (i = 1; i <= m; i++) {
                            l = k[i]; sub(/^(dev|hw)\./, "", l)
                            print l "|" t[k[i]] "|" c[k[i]]
                        }
                    }'
                ;;
            OpenBSD)
                # "hw.sensors.acpitz0.temp0=27.80 degC (zone temperature)"
                sysctl hw.sensors | awk -F= '$2 ~ / degC/ {
                    n = $1; sub(/^hw\.sensors\./, "", n)
                    if (match($2, /\([^)]*\)/)) n = n " " substr($2, RSTART + 1, RLENGTH - 2)
                    printf "%s|%s|\n", n, $2 + 0
                }'
                ;;
            NetBSD)
                # "[coretemp0]" then "  cpu0 temperature:  43.000  100.000  degC";
                # limit columns may be blank, so only Current is reliable
                envstat | awk '
                    /^\[/ { dev = $0; gsub(/[][ ]/, "", dev); next }
                    $NF == "degC" && /:/ {
                        l = $0; sub(/:.*/, "", l); sub(/^[ \t]+/, "", l); sub(/ *temperature$/, "", l)
                        v = $0; sub(/^[^:]*: */, "", v)
                        printf "%s|%s|\n", dev (l != "" ? " " l : ""), v + 0
                    }'
                ;;
            SunOS)
                # SPARC (and some x86 servers) keep sensors in the PICL tree; else
                # fmtopo's facility nodes, which need root
                v="$(prtpicl -v -c temperature-sensor | awk '
                    function flush() {
                        if (n != "" && t != "") print n (l != "" && !index(n, l) ? " " l : "") "|" t "|" c
                        n = l = t = c = ""
                    }
                    /\(temperature-sensor,/ { flush(); n = $1; next }
                    $1 == ":Temperature" { t = $2 }
                    $1 == ":HighShutdownThreshold" { c = $2 }
                    $1 == ":Label" { l = $0; sub(/^[ \t]*:Label[ \t]+/, "", l) }
                    END { flush() }')"
                if [[ -n "$v" ]]
                then
                    echo "$v"
                elif (( EUID == 0 )) && [[ -x /usr/lib/fm/fmd/fmtopo ]]
                then
                    /usr/lib/fm/fmd/fmtopo -V '*sensor=*' | awk '
                        function flush() { if (n != "" && temp && r != "") print n "|" r "|"; n = r = ""; temp = 0 }
                        /^[a-z]+:\/\// {
                            flush(); n = $0
                            sub(/^[a-z]+:\/\/[^\/]*\//, "", n); sub(/^motherboard=0\//, "", n); sub(/\?sensor=/, " ", n)
                            next
                        }
                        $1 == "type" && /TEMPERATURE/ { temp = 1 }
                        $1 == "reading" { r = $3 }
                        END { flush() }'
                fi
                ;;
            Haiku)
                # ACPI zones (Kelvin) and the Intel PCH sensor print a report when read
                for f in /dev/power/*thermal*/*
                do
                    [[ -r "$f" ]] || continue
                    awk -v n="${f#/dev/power/}" '
                        /Temperature:/ {
                            v = $0; sub(/^[^:]*: */, "", v); x = v + 0
                            if (v ~ /K/) x -= 273.15
                            if (/Current/) t = x; else if (/Critical/) c = x
                        }
                        END { if (t != "") print n "|" t "|" c }' "$f"
                done
                ;;
            CYGWIN*|MINGW*|MSYS*)
                powershell.exe -NoProfile -NonInteractive -EncodedCommand "$ps" | tr -d '\r'
                ;;
        esac

        command -v nvidia-smi >/dev/null 2>&1 \
            && nvidia-smi --query-gpu=index,name,temperature.gpu --format=csv,noheader,nounits \
            | awk -F', *' '{ sub(/\r$/, ""); print "gpu" $1 " " $2 "|" $3 "|" }'

        # Server BMCs (x86, SPARC ILOM): "CPU1 Temp | 30h | ok | 3.1 | 45 degrees C"
        for f in /dev/ipmi0 /dev/ipmi/0 /dev/ipmidev/0 /dev/bmc
        do
            [[ -e "$f" ]] || continue
            (( EUID == 0 )) && command -v ipmitool >/dev/null 2>&1 \
                && ipmitool sdr type Temperature | awk -F' *[|] *' '$5 ~ /degrees C/ { printf "bmc %s|%s|\n", $1, $5 + 0 }'
            break
        done

        # Drives. Linux already has them in hwmon. -n standby won't spin up a sleeping disk
        if [[ "$sys" != Linux ]] && command -v smartctl >/dev/null 2>&1
        then
            smartctl --scan | while read -r d _ v _
            do
                smartctl -A -n standby -d "$v" "$d" | awk -v d="${d##*/}" '
                    /^Temperature:/ { printf "%s|%s|\n", d, $2 + 0; exit }
                    /^Current Drive Temperature:/ { printf "%s|%s|\n", d, $4 + 0; exit }
                    $2 == "Temperature_Celsius" || $2 == "Airflow_Temperature_Cel" { printf "%s|%s|\n", d, $10 + 0; exit }'
            done
        fi
    } 2>/dev/null | awk -F'|' -v unit="$unit" -v deg="$deg" '
        function h(c) { return unit == "F" ? c * 9 / 5 + 32 : c }
        function bar(p,  n, i, s) {
            n = int(p / 5 + 0.5)
            s = "\033[" (p >= 90 ? 31 : p >= 70 ? 33 : 32) "m"
            for (i = 1; i <= 20; i++) s = s (i <= n ? "#" : i == n + 1 ? "\033[2m." : ".")
            return "[" s "\033[0m]"
        }
        $2 !~ /^[ \t]*-?[0-9]/ { next }
        {
            t = $2 + 0
            # Absent or broken sensors read 0, -128, 127 or 255
            if (t == 0 || t <= -50 || t >= 125) next
            c = $3 + 0
            name[++n] = $1; temp[n] = t; crit[n] = (c > 20 && c < 200) ? c : 0
            if (length($1) > w) w = length($1)
        }
        END {
            if (!n) exit 1
            if (w > 32) w = 32
            # Pad the number, not the unit: some awks count ° as two bytes
            printf "  \033[2m%-" w "s %" (deg != "" ? 8 : 7) "s  %-22s %s\033[0m\n", "", "now", "", "crit"
            for (i = 1; i <= n; i++) {
                l = length(name[i]) > 32 ? substr(name[i], 1, 29) "..." : name[i]
                # The bar runs to crit, or 100C when the sensor has none
                p = temp[i] * 100 / (crit[i] ? crit[i] : 100)
                printf "  %-" w "s %6.1f%s  %s %s\n", l, h(temp[i]), deg unit, bar(p),
                    crit[i] ? sprintf("%.0f%s", h(crit[i]), deg unit) : ""
            }
        }'
    then
        echo "  no temperature sensors found${hint:+: $hint}"
    fi

    case "$sys" in
        Darwin)
            # The only thermal state Apple Silicon reports without root or extra tools
            v="$(notifyutil -g com.apple.system.thermalpressurelevel 2>/dev/null)"
            nlbl=Pressure
            case "${v##* }" in
                0) note=nominal ;;
                1) note=moderate ;;
                2) note=heavy ;;
                3) note=trapping ;;
                4) note=sleeping ;;
            esac
            ;;
        Linux)
            # Raspberry Pi: low 4 bits are the state now, the same bits << 16 since boot
            v="$(vcgencmd get_throttled 2>/dev/null)"
            v="${v#throttled=}"
            if [[ "$v" == 0x* ]]
            then
                nlbl=Throttle
                note="$v"
                (( v )) || note="none"
                for b in 0 16
                do
                    s=""
                    for i in 0 1 2 3
                    do
                        (( v >> (b + i) & 1 )) && s+="${s:+, }${flags[i]}"
                    done
                    n=now
                    (( b )) && n="since boot"
                    [[ -n "$s" ]] && note+="; $n: $s"
                done
            fi
            ;;
    esac
    [[ -n "$note" ]] && printf '  %s%-8s%s %s\n' "$lbl" "$nlbl" "$rst" "$note"

    mkbanner "================================" '=' yellow

    return 0
}

##################################################
if uname -os 2>/dev/null |grep -q Cygwin
then
    alias pbcopy='cat > /dev/clipboard'
    alias pbpaste='cat /dev/clipboard'
    alias open='cygstart'

    ##
    function cyglistpkgs()
    {
        cygcheck -c | awk 'NR>2 {print $1}'
    }

    ##
    function patchchoco()
    {
        mkbanner "patchchoco" '#' yellow
        choco upgrade all --ignore-dependencies -y
    }

    ##
    function cyginstall()
    {
        if ! cd /tmp/
        then
            echo "FAIL: no /tmp/"
            return 1
        fi
        mkbanner "Cygwin Package Install" '.' yellow
        if [[ ! -f /tmp/setup-x86_64.exe ]]
        then
            wget https://cygwin.com/setup-x86_64.exe
        fi
        chmod 700 /tmp/setup-x86_64.exe
        /tmp/setup-x86_64.exe -q -P "$@"
        cd - || return
    }

    ##
    function patchwinvs()
    {
        mkbanner "patchwinvs" '#' yellow
        local extdir obsolete ext
        extdir="/cygdrive/c/users/$(whoami)/.vscode/extensions"
        obsolete="$extdir/.obsolete"

        if ps -W |grep -qi Code.exe >/dev/null 2>&1
        then
            echo "FAIL: must exit VS Code first"
            return 1
        fi

        # Update extensions
        mkbanner "VS Code Extension Update" '.' yellow
        /cygdrive/c/'Program Files'/'Microsoft VS Code'/bin/code \
            --update-extensions || return 1

        # Remove obsolete extensions
        if [[ -f "$obsolete" ]]
        then
            jq -r 'to_entries[] | select(.value == true) | .key' "$obsolete" |
            while IFS= read -r ext
            do
                case "$ext" in
                    ""|.|..|*/*) continue ;;
                esac

                if [[ -d "$extdir/$ext" && ! -L "$extdir/$ext" ]]
                then
                    echo "Removing obsolete extension: $ext"
                    rm -rf -- "${extdir:?}/${ext:?}" >/dev/null 2>&1
                fi
            done
        fi
    }

    ##
    function patchmssigs()
    {
        mkbanner "patchmssigs" '#' yellow
        mkbanner "Microsoft Defender Signature Update" '.' yellow
        /cygdrive/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe -NoProfile -Command "Get-MpComputerStatus | Select-Object AntivirusSignatureVersion, AntivirusSignatureLastUpdated"
        /cygdrive/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe -NoProfile -Command "Update-MpSignature"
        /cygdrive/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe -NoProfile -Command "Get-MpComputerStatus | Select-Object AntivirusSignatureVersion, AntivirusSignatureLastUpdated"
    }

    ##
    # Run PowerShell code from a temporary .ps1 file instead of the command line.
    # Defender treats a long -Command line that downloads something as a
    # ClickFix attack (Trojan:Win32/ClickFix.STB) and stops powershell.exe
    # starting, which bash reports as "Permission denied". mktemp -d makes the
    # folder readable only by you; it's removed afterwards.
    function winpsfile()
    {
        local dir rc
        dir="$(mktemp -d /tmp/winpsfile.XXXXXX)" || return 1
        printf '%s\n' "$1" > "$dir/run.ps1"
        /cygdrive/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w "$dir/run.ps1")"
        rc=$?
        rm -rf "$dir"
        return "$rc"
    }
    ##
    function mywinprocsigs()
    {
        mkbanner "mywinprocsigs" '#' yellow
        mkbanner "Processes W/O Valid Authenticode Signature" '.' yellow
        # List running programs without a valid Authenticode signature.
        # Run as Administrator, or other users' and system process paths are hidden.
        # shellcheck disable=SC2016
        /cygdrive/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe -NoProfile -Command '
            Get-Process | Where-Object Path | ForEach-Object Path | Sort-Object -Unique |
            ForEach-Object {
                $s = Get-AuthenticodeSignature -LiteralPath $_
                if ($s.Status -ne "Valid") { "{0,-14} {1}" -f $s.Status, $_ }
            }'

        mkbanner "Windows Programs Renamed or Outside Their Usual Folders" '.' yellow
        # LOLBAS (lolbas-project.github.io) lists Windows programs attackers misuse,
        # such as certutil and mshta. A copy of one is still validly signed by
        # Microsoft, so the check above passes it. Alerts on a running one that was
        # renamed, or that runs from outside its usual folders.
        # shellcheck disable=SC2016
        winpsfile '
            $ErrorActionPreference = "SilentlyContinue"
            $c = @{ found = 0 }
            try {
                [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
                # Windows PowerShell redraws its progress bar for every chunk, which slows downloads
                $ProgressPreference = "SilentlyContinue"
                $list = (Invoke-WebRequest -UseBasicParsing -TimeoutSec 120 -ErrorAction Stop -Uri https://lolbas-project.github.io/api/lolbas.json).Content | ConvertFrom-Json
            } catch {
                "NOTE=`"Not checked: LOLBAS list not downloaded ($($_.Exception.Message))`""
                return
            }
            # Usual folders as wildcards: <version>, <username> and version-numbered
            # folders (Defender Platform\4.18.x-0) can be anything, and so can the drive
            $where = @{}
            foreach ($e in $list) {
                $n = "$($e.Name)".ToLower()
                if (-not $where.ContainsKey($n)) { $where[$n] = @() }
                foreach ($f in @($e.Full_Path)) {
                    $p = "$($f.Path)"
                    if ($p -notmatch "^[A-Za-z]:\\") { continue }
                    $p = ($p -replace "<[^>]*>", "*") -replace "\\\d+(\.\d+)+[^\\]*\\", "\*\"
                    $where[$n] += "?" + $p.Substring(1)
                }
            }
            # LOLBAS does not list every place Windows and Office keep these programs,
            # so folders only an administrator can write to are accepted too
            $trusted = "$env:SystemRoot\System32\*", "$env:SystemRoot\SysWOW64\*", "$env:SystemRoot\WinSxS\*",
                "$env:SystemRoot\Microsoft.NET\*", "$env:SystemRoot\SystemApps\*", "$env:ProgramFiles\*", "${env:ProgramFiles(x86)}\*"
            $writable = "\\(Temp|Tasks|Tracing|Debug|spool)\\"

            Get-Process | Where-Object Path | ForEach-Object Path | Sort-Object -Unique |
            ForEach-Object {
                $p = $_
                $leaf = (Split-Path -Leaf $p).ToLower()
                # The name it was built with; Windows programs give e.g. CertUtil.exe.MUI
                $orig = "$((Get-Item -LiteralPath $p).VersionInfo.OriginalFilename)".Trim().ToLower() -replace "\.mui$", ""
                if ($where.ContainsKey($orig)) { $name = $orig } elseif ($where.ContainsKey($leaf)) { $name = $leaf } else { return }
                # Same-named programs from other publishers (e.g. Discord Update.exe) are not the LOLBAS one
                $s = Get-AuthenticodeSignature -LiteralPath $p
                if ($s.Status -ne "Valid" -or $s.SignerCertificate.GetNameInfo("SimpleName", $false) -notlike "Microsoft*") { return }
                if ($name -ne $leaf) {
                    "ALERT=`"Renamed Windows program=$p is $name`""; $c.found++
                    return
                }
                if ($where[$name] | Where-Object { $p -like $_ }) { return }
                if ((Split-Path -Parent $p) -eq $env:SystemRoot) { return }
                if (($trusted | Where-Object { $p -like $_ }) -and $p -notmatch $writable) { return }
                "ALERT=`"Windows program=$name running from $p, outside its usual folders`""; $c.found++
            }

            if ($c.found) {
                "Found $($c.found) renamed or relocated Windows programs"
            } else {
                "No renamed or relocated Windows programs running ($($where.Count) LOLBAS programs checked)"
            }' | tr -d '\r'
    }

    ##
    # Startup entries that run LOLBAS programs (lolbas-project.github.io): Windows
    # programs attackers misuse, such as mshta, rundll32 and certutil. Malware that
    # survives a reboot has to start from somewhere, so this looks at scheduled tasks,
    # Run keys, Startup folders, services, Winlogon and WMI subscriptions. It also
    # checks every shortcut on Desktops, in Start menus and pinned to the taskbar,
    # since .lnk malware disguises itself as a document or hijacks a shortcut.
    #   ALERT: the command shows a sign of misuse (a URL, javascript:, a scriptlet,
    #     encoded PowerShell, a temp or public folder...), or Winlogon or WMI is set
    #     to run something it normally does not, or a shortcut pads its arguments
    #     out of sight or runs a program from a temp or public folder.
    #   NOTE: a LOLBAS program started by a Run key, Startup folder, WMI
    #     subscription, a scheduled task outside \Microsoft\ or a shortcut with
    #     arguments, for review. Windows' own tasks and services use these programs
    #     all the time, so they are only alerted on.
    function winstartupcheck()
    {
        mkbanner "winstartupcheck" '#' yellow
        mkbanner "Startup Entries Running LOLBAS Programs" '.' yellow
        if ! id -G | grep -qw 544
        then
            echo "FAIL: run Cygwin as Administrator"
            return 1
        fi
        # shellcheck disable=SC2016
        winpsfile '
            $ErrorActionPreference = "SilentlyContinue"
            $c = @{ found = 0; noted = 0 }
            function Alert([string]$m) { "ALERT=`"$m`""; $c.found++ }
            function Note([string]$m) { "NOTE=`"$m`""; $c.noted++ }

            $names = @{}
            try {
                [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
                # Windows PowerShell redraws its progress bar for every chunk, which slows downloads
                $ProgressPreference = "SilentlyContinue"
                $list = (Invoke-WebRequest -UseBasicParsing -TimeoutSec 120 -ErrorAction Stop -Uri https://lolbas-project.github.io/api/lolbas.json).Content | ConvertFrom-Json
                foreach ($e in $list) { $names["$($e.Name)".ToLower()] = 1 }
                # LOLBAS leaves out PowerShell, the most common of all
                foreach ($n in "powershell.exe", "pwsh.exe") { $names[$n] = 1 }
            } catch {
                Note "LOLBAS list not downloaded ($($_.Exception.Message)), so only Winlogon and WMI are checked"
            }

            # Signs of misuse in a command line
            $signs = [ordered]@{
                "a URL" = "(?i)\b(https?|ftps?)://"
                "a network share" = "\\\\\w[\w.-]*\\"
                "script in a URL" = "(?i)\b(javascript|vbscript):"
                "a scriptlet or HTML application" = "(?i)\bscrobj\b|\.(sct|hta)\b"
                "certutil download or decode options" = "(?i)[-/](urlcache|verifyctl|decodehex|decode|encode)\b"
                "encoded or downloaded PowerShell" = "(?i)\s[-/](e|ec|en|enc\w*)\s|frombase64string|downloadstring|downloadfile|invoke-expression|\biex\b|net\.webclient"
                "a temporary or public folder" = "(?i)\\(users\\public|appdata\\local\\temp|windows\\temp)\\|%te?mp%"
                "a memory dump" = "(?i)minidump"
                "a BITS transfer" = "(?i)[-/](transfer|addfile)\b"
            }

            # LOLBAS programs a command runs: any word naming one (C:\...\certutil.exe,
            # mshta.exe), or a bare name (rundll32) that starts the command or follows
            # cmd /c, /k or start
            function Hits([string]$cmd) {
                $found = @{}
                $words = @($cmd -split ("[\s`",;" + [char]39 + "]+") | Where-Object { $_ })
                for ($i = 0; $i -lt $words.Count; $i++) {
                    $w = ($words[$i] -split "[\\/]")[-1].ToLower()
                    if ($names.ContainsKey($w)) {
                        $found[$w] = 1
                    } elseif (($i -eq 0 -or $words[$i - 1] -in "/c", "/k", "start") -and $names.ContainsKey("$w.exe")) {
                        $found["$w.exe"] = 1
                    }
                }
                @($found.Keys | Sort-Object)
            }

            # $quiet: only alert, never note (Windows tasks and services)
            function Check([string]$src, [string]$cmd, [bool]$quiet) {
                $cmd = [Environment]::ExpandEnvironmentVariables($cmd).Trim()
                if (-not $cmd) { return }
                $bins = Hits $cmd
                if (-not $bins) { return }
                $why = @($signs.Keys | Where-Object { $cmd -match $signs[$_] })
                if ($why) {
                    Alert "$src runs $($bins -join "+") with $($why -join ", "): $cmd"
                } elseif (-not $quiet) {
                    Note "$src runs $($bins -join "+"): $cmd"
                }
            }

            # Scheduled tasks
            foreach ($t in Get-ScheduledTask) {
                foreach ($a in @($t.Actions)) {
                    if ($a.Execute) { Check "Task $($t.TaskPath)$($t.TaskName)" "$($a.Execute) $($a.Arguments)" ($t.TaskPath -like "\Microsoft\*") }
                }
            }

            # Run keys, for the machine and every loaded user
            $keys = @()
            $roots = @("HKLM:\Software", "HKLM:\Software\WOW6432Node") +
                @(Get-ChildItem Registry::HKEY_USERS | Where-Object { $_.PSChildName -notlike "*_Classes" } | ForEach-Object { "Registry::$($_.Name)\Software" })
            foreach ($r in $roots) {
                $keys += "$r\Microsoft\Windows\CurrentVersion\Run", "$r\Microsoft\Windows\CurrentVersion\RunOnce", "$r\Microsoft\Windows\CurrentVersion\Policies\Explorer\Run"
            }
            foreach ($k in $keys) {
                $item = Get-Item -LiteralPath $k
                if (-not $item) { continue }
                foreach ($v in $item.GetValueNames()) {
                    if ($v) { Check "Run key $k\$v" "$($item.GetValue($v))" $false }
                }
            }

            # Startup folders: shortcuts are checked like commands; anything else is noted
            $sh = New-Object -ComObject WScript.Shell
            $dirs = @("$env:ProgramData\Microsoft\Windows\Start Menu\Programs\StartUp") +
                @(Get-ChildItem "$env:SystemDrive\Users" -Directory | ForEach-Object { "$($_.FullName)\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\Startup" })
            foreach ($d in $dirs) {
                foreach ($f in Get-ChildItem -LiteralPath $d -File -Force) {
                    if ($f.Name -eq "desktop.ini") { continue }
                    if ($f.Extension -eq ".lnk") {
                        $l = $sh.CreateShortcut($f.FullName)
                        Check "Startup shortcut $($f.FullName)" "`"$($l.TargetPath)`" $($l.Arguments)" $false
                    } else {
                        Note "Startup folder file $($f.FullName)"
                    }
                }
            }

            # Every other shortcut: Desktops (including OneDrive), Start menus and
            # taskbar pins. Malware arrives as a shortcut disguised as a document, or
            # edits an existing shortcut to run itself first. A shortcut that runs a
            # LOLBAS program with no arguments (Command Prompt, PowerShell) is normal,
            # so only alerts.
            $places = @("$env:PUBLIC\Desktop", "$env:ProgramData\Microsoft\Windows\Start Menu\Programs") +
                @(Get-ChildItem "$env:SystemDrive\Users" -Directory | ForEach-Object {
                    "$($_.FullName)\Desktop"
                    "$($_.FullName)\AppData\Roaming\Microsoft\Windows\Start Menu\Programs"
                    "$($_.FullName)\AppData\Roaming\Microsoft\Internet Explorer\Quick Launch"
                    Get-ChildItem -LiteralPath $_.FullName -Directory -Filter "OneDrive*" | ForEach-Object { "$($_.FullName)\Desktop" }
                })
            $shortcuts = 0
            # Sorted unique: the Public Desktop is also C:\Users\Public\Desktop
            foreach ($f in Get-ChildItem -LiteralPath $places -Recurse -File -Force -Filter *.lnk | Sort-Object FullName -Unique) {
                # Startup folders were checked above
                if ($f.DirectoryName -match "\\Start Menu\\Programs\\Startup$") { continue }
                $l = $sh.CreateShortcut($f.FullName)
                if (-not $l) { continue }
                $shortcuts++
                $target = [Environment]::ExpandEnvironmentVariables($l.TargetPath)
                $sargs = "$($l.Arguments)"
                if ($sargs -match "\s{20,}|[\r\n]") {
                    # Padding pushes the real command out of sight in the Properties dialog
                    Alert "Shortcut $($f.FullName) hides its arguments behind padding: `"$target`" $($sargs -replace "\s+", " ")"
                } elseif ($target -match $signs["a temporary or public folder"]) {
                    Alert "Shortcut $($f.FullName) runs a program in a temporary or public folder: `"$target`" $sargs"
                } else {
                    Check "Shortcut $($f.FullName)" "`"$target`" $sargs" (-not $sargs.Trim())
                }
            }

            # Services
            foreach ($s in Get-CimInstance Win32_Service) {
                if ($s.PathName) { Check "Service $($s.Name)" $s.PathName $true }
            }

            # Winlogon starts the shell and Userinit at every logon
            $wl = Get-ItemProperty -Path "HKLM:\Software\Microsoft\Windows NT\CurrentVersion\Winlogon"
            if ($wl.Shell -and $wl.Shell -notmatch "^\s*explorer\.exe\s*$") { Alert "Winlogon Shell is $($wl.Shell), not explorer.exe" }
            if ($wl.Userinit -and $wl.Userinit -notmatch "^\s*([a-z]:\\windows\\system32\\)?userinit\.exe\s*,?\s*$") {
                Alert "Winlogon Userinit is $($wl.Userinit), not userinit.exe"
            }

            # WMI subscriptions run a command or script whenever an event fires
            foreach ($w in Get-CimInstance -Namespace root\subscription -ClassName CommandLineEventConsumer) {
                $cmd = "$($w.ExecutablePath) $($w.CommandLineTemplate)"
                if (Hits $cmd) { Check "WMI subscription $($w.Name)" $cmd $false } else { Note "WMI subscription $($w.Name) runs: $cmd" }
            }
            foreach ($w in Get-CimInstance -Namespace root\subscription -ClassName ActiveScriptEventConsumer) {
                Alert "WMI subscription $($w.Name) runs a $($w.ScriptingEngine) script"
            }

            if ($c.found) {
                "Found $($c.found) startup entries or shortcuts with signs of misuse, and $($c.noted) to review ($shortcuts shortcuts checked)"
            } elseif ($c.noted) {
                "No startup entries or shortcuts show signs of misuse; $($c.noted) listed above to review ($shortcuts shortcuts checked)"
            } else {
                "No startup entries or shortcuts run LOLBAS programs ($shortcuts shortcuts checked)"
            }' | tr -d '\r'
    }

    ##
    function winmodcheck()
    {
        mkbanner "winmodcheck" '#' yellow
        mkbanner "Windows Driver Signature Check" '.' yellow
        # Like modpkgcheck, but Windows drivers come with signatures, not packages.
        # Alerts on loaded drivers without a valid signature, on settings that let
        # unsigned or blocklisted drivers load, and on drivers in the loldrivers.io
        # list of known vulnerable or malicious drivers (a ~35 MB download; if it
        # fails, the rest of the check still runs). Drivers signed by someone other
        # than Windows itself are listed for review.
        if ! id -G | grep -qw 544
        then
            echo "FAIL: run Cygwin as Administrator"
            return 1
        fi
        # shellcheck disable=SC2016
        winpsfile '
            $ErrorActionPreference = "SilentlyContinue"
            $script:found = 0
            $script:third = 0
            function Alert([string]$m) { "ALERT=`"$m`""; $script:found++ }
            function Note([string]$m) { "NOTE=`"$m`"" }
            # Kernel paths look like \SystemRoot\..., \??\C:\..., \Windows\..., or System32\...
            function Norm([string]$p) {
                $p = $p.Trim([char]34)
                if ($p -match "^\\SystemRoot\\") { return $env:SystemRoot + $p.Substring(11) }
                if ($p.StartsWith("\??\")) { return $p.Substring(4) }
                if ($p -match "^\\") { return $env:SystemDrive + $p }
                if ($p -notmatch "^[A-Za-z]:\\") { return $env:SystemRoot + "\" + $p }
                return $p
            }

            # Settings that let unsigned or blocklisted drivers load
            $bcd = bcdedit /enum "{current}" 2>$null
            if ($LASTEXITCODE -ne 0) {
                Note "Boot options not checked: bcdedit failed"
            } else {
                foreach ($o in "testsigning", "nointegritychecks", "debug") {
                    if ($bcd -match "^$o\s+Yes") { Alert "Boot option $o is on" }
                }
            }
            try {
                if (-not (Confirm-SecureBootUEFI -ErrorAction Stop)) { Alert "Secure Boot is off" }
            } catch {
                Note "Secure Boot not checked: $($_.Exception.Message)"
            }
            $dg = Get-CimInstance -Namespace root\Microsoft\Windows\DeviceGuard -ClassName Win32_DeviceGuard
            if ($dg -and $dg.SecurityServicesRunning -notcontains 2) {
                if ($dg.SecurityServicesConfigured -contains 2) {
                    Alert "Memory Integrity (HVCI) is configured but not running"
                } else {
                    Note "Memory Integrity (HVCI) is off"
                }
            }
            $bl = (Get-ItemProperty -Path HKLM:\SYSTEM\CurrentControlSet\Control\CI\Config).VulnerableDriverBlocklistEnable
            if ($bl -eq 0) { Alert "Microsoft vulnerable driver blocklist is off" }

            # Every loaded kernel image (including ntoskrnl.exe and hal.dll), plus running driver services
            $paths = @{}
            try {
                Add-Type -Namespace WinModCheck -Name Psapi -MemberDefinition "
                    [DllImport(`"psapi.dll`")] public static extern bool EnumDeviceDrivers(IntPtr[] bases, int cb, out int needed);
                    [DllImport(`"psapi.dll`", CharSet = CharSet.Unicode)] public static extern int GetDeviceDriverFileNameW(IntPtr b, System.Text.StringBuilder name, int size);"
                $need = 0
                [void][WinModCheck.Psapi]::EnumDeviceDrivers($null, 0, [ref]$need)
                $bases = New-Object IntPtr[] ($need / [IntPtr]::Size)
                if ([WinModCheck.Psapi]::EnumDeviceDrivers($bases, $need, [ref]$need)) {
                    foreach ($b in $bases) {
                        $sb = New-Object System.Text.StringBuilder 1024
                        if ([WinModCheck.Psapi]::GetDeviceDriverFileNameW($b, $sb, 1024) -gt 0) { $paths[(Norm $sb.ToString())] = 1 }
                    }
                }
            } catch {}
            if ($paths.Count -eq 0) { Note "EnumDeviceDrivers gave no names, so only driver services are checked" }
            Get-CimInstance Win32_SystemDriver | Where-Object { $_.State -eq "Running" -and $_.PathName } |
                ForEach-Object { $paths[(Norm $_.PathName)] = 1 }

            # SHA-256 of every sample in the loldrivers.io list
            $lol = @{}
            try {
                [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
                # Windows PowerShell redraws its progress bar for every chunk, which
                # makes a download this size many times slower
                $ProgressPreference = "SilentlyContinue"
                $json = (Invoke-WebRequest -UseBasicParsing -TimeoutSec 300 -ErrorAction Stop -Uri https://www.loldrivers.io/api/drivers.json).Content
                foreach ($m in [regex]::Matches($json, "`"SHA256`"\s*:\s*`"([0-9A-Fa-f]{64})`"")) { $lol[$m.Groups[1].Value] = 1 }
            } catch {}
            if ($lol.Count -eq 0) {
                Note "Known vulnerable drivers not checked: loldrivers.io list not downloaded"
            } else {
                Note "Checking against $($lol.Count) loldrivers.io hashes"
            }

            foreach ($p in ($paths.Keys | Sort-Object)) {
                # Crash dump and hibernation copies of storage drivers (dump_x.sys,
                # hiber_x.sys) only exist in memory, so check the driver they copy
                if ((Split-Path -Leaf $p) -match "^(dump|hiber)_(.+)$") {
                    $orig = (Split-Path -Parent $p) + "\" + $Matches[2]
                    if ($paths.ContainsKey($orig)) { continue }
                    if (Test-Path -LiteralPath $orig) { $p = $orig }
                }
                if (-not (Test-Path -LiteralPath $p)) { Alert "No file for driver=$p"; continue }
                if ($lol.Count -and $lol.ContainsKey((Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash)) {
                    Alert "Known vulnerable driver=$p (loldrivers.io)"
                }
                $s = Get-AuthenticodeSignature -LiteralPath $p
                if ($s.Status -ne "Valid") { Alert "Bad signature for driver=$p status=$($s.Status)"; continue }
                # Third-party drivers are often signed by Microsoft too, as its Hardware Compatibility Publisher
                $signer = $s.SignerCertificate.GetNameInfo("SimpleName", $false)
                if ($signer -in "Microsoft Windows", "Microsoft Windows Publisher", "Microsoft Corporation") { continue }
                $script:third++
                Note "Third-party driver=$p signer=$signer company=$("$((Get-Item -LiteralPath $p).VersionInfo.CompanyName)".Trim())"
            }

            if ($script:found) {
                "Found $($script:found) driver problems"
            } elseif ($script:third) {
                "No driver problems found, and $($script:third) third-party drivers are validly signed"
            } else {
                "No driver problems found, and every loaded driver is signed by Windows"
            }' | tr -d '\r'
    }

    ##
    function patchwinget()
    {
        mkbanner "patchwinget" '#' yellow
        if ! command -v winget >/dev/null 2>&1
        then
            echo "SKIPPING winget.  Install App Installer from the Microsoft Store"
            return 1
        fi
        mkbanner "winget upgrade --all" '.' yellow
        winget upgrade --all --include-unknown --accept-source-agreements \
            --accept-package-agreements --disable-interactivity
    }

    ##
    function mywinpatchall()
    {
        mkbanner "mywinpatchall" '#' yellow
        if ! id -G | grep -qw 544
        then
            echo "FAIL: run Cygwin as Administrator"
            return 1
        fi
        local cygwinlog="/var/log/setup.log.full"
        patchmssigs 2>&1 |tee /tmp/patchmssigs.log
        patchchoco 2>&1 |tee /tmp/patchchoco.log
        patchwinvs 2>&1 |tee /tmp/patchwinvs.log
        patchmsstore 2>&1 |tee /tmp/patchmsstore.log
        patchwinget 2>&1 |tee /tmp/patchwinget.log
        patchmods 2>&1 |tee /tmp/patchmods.log
        mywinmsert 2>&1 |tee /tmp/mywinmsert.log
        mywineek 2>&1 |tee /tmp/mywineek.log
        mywinvscan 2>&1 |tee /tmp/mywinvscan.log
        mywinclam 2>&1 |tee /tmp/mywinclam.log
        windiskclean 2>&1 |tee /tmp/windiskclean.log
        winhealthcheck 2>&1 |tee /tmp/winhealthcheck.log
        windiskcheck 2>&1 |tee /tmp/windiskcheck.log
        windiskdefrag 2>&1 |tee /tmp/windiskdefrag.log
        mywinprocsigs 2>&1 |tee /tmp/mywinprocsigs.log
        winstartupcheck 2>&1 |tee /tmp/winstartupcheck.log
        winmodcheck 2>&1 |tee /tmp/winmodcheck.log
        # Last: replacing a DLL this shell has loaded (cygwin1.dll, cygintl-8.dll,
        # cygreadline7.dll, ...) makes setup kill this terminal, and anything
        # still to run here would be skipped. Setup carries on and finishes;
        # its log is $cygwinlog.
        patchcygwin 2>&1 |tee /tmp/patchcygwin.log
        if find "$cygwinlog" -mmin -7200 >/dev/null 2>&1
        then
            mkbanner "Cygwin $cygwinlog" '#' yellow
            cat "$cygwinlog"
        fi
    }

    ##
    function windiskclean()
    {
        mkbanner "windiskclean" '#' yellow
        local vc='HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches'
        # shellcheck disable=SC2016 # $_ is powershell, not shell
        local ps="Get-ChildItem $vc"' | Where-Object PSChildName -ne DownloadsFolder | ForEach-Object { New-ItemProperty -Path $_.PSPath -Name StateFlags0001 -Value 2 -PropertyType DWord -Force | Out-Null }'
        ps+="; New-ItemProperty -Path $vc\\DownloadsFolder -Name StateFlags0001 -Value 0 -PropertyType DWord -Force -ErrorAction SilentlyContinue | Out-Null"
        ps+='; Start-Process cleanmgr.exe -ArgumentList /sagerun:1 -Wait'
        powershell.exe -NoProfile -Command \
        "Start-Process powershell.exe -Verb RunAs -Wait -WindowStyle Hidden -ArgumentList '-NoProfile -Command $ps'" \
            && echo "Disk Cleanup finished"
    }

    ##
    # In quiet mode, setup kills every process that has a file it's replacing loaded,
    # ending with TerminateProcess(-1), which the terminal shows as exit code
    # 4294967295. cygwin1.dll is loaded in every Cygwin process, and bash also loads
    # cygintl-8.dll, cygreadline7.dll, cygiconv-2.dll and cygncursesw-10.dll, so an
    # update to any of them closes this terminal. That's why mywinpatchall runs this
    # last. Setup is a Windows program, so it isn't killed with the shell and
    # finishes the update; /var/log/setup.log.full has what it did.
    # --delete-orphans uninstalls packages Cygwin no longer ships (e.g. python36),
    # since setup otherwise keeps them forever without updates.
    function patchcygwin()
    {
        mkbanner "patchcygwin" '#' yellow
        local setup=/tmp/setup-x86_64.exe rc
        rm -f "$setup"
        if ! wget -O "$setup" https://cygwin.com/setup-x86_64.exe
        then
            echo "FAIL: could not download setup-x86_64.exe"
            return 1
        fi
        chmod 700 "$setup"
        "$setup" -q --upgrade-also --delete-orphans
        rc=$?
        if (( rc != 0 ))
        then
            echo "FAIL: Cygwin setup exited with $rc. Log: /var/log/setup.log.full"
            return "$rc"
        fi
    }

    ##
    function patchmsstore()
    {
        mkbanner "patchmsstore" '#' yellow
        if command -v winget >/dev/null 2>&1
        then
            mkbanner "winget upgrade --source msstore" '.' yellow
            winget upgrade --source msstore --accept-source-agreements
            mkbanner "winget upgrade --all --source msstore" '.' yellow
            winget upgrade --all --include-unknown --source msstore \
                --accept-source-agreements --accept-package-agreements \
                --disable-interactivity
        else
            echo "SKIPPING winget.  Install App Installer from the Microsoft Store"
        fi
        if id -G | grep -qw 544
        then
            mkbanner "Store update scan" '.' yellow
            powershell.exe -NoProfile -Command \
                'Get-CimInstance -Namespace root/cimv2/mdm/dmmap -ClassName MDM_EnterpriseModernAppManagement_AppManagement01 | Invoke-CimMethod -MethodName UpdateScanMethod | Out-Null' \
                && echo "Store update scan started.  Updates install in the background"
        else
            echo "SKIPPING Store update scan.  Run Cygwin as Administrator"
        fi
    }

    ##
    # Checks the Windows component store and system files, and reports what to run
    # next. Output is captured, so nothing shows until each step finishes; sfc
    # writes UTF-16 when piped, hence the NUL stripping. Summary matching is English-only.
    function winhealthcheck()
    {
        mkbanner "winhealthcheck" '#' yellow
        local c out rc tmp
        local -a notes
        local -a cmds=(
            "dism.exe /Online /Cleanup-Image /ScanHealth"
            "sfc.exe /scannow"
            "dism.exe /Online /Cleanup-Image /AnalyzeComponentStore"
        )
        if ! id -G | grep -qw 544
        then
            echo "FAIL: run Cygwin as Administrator"
            return 1
        fi
        tmp="$(mktemp)" || return 1
        for c in "${cmds[@]}"
        do
            mkbanner "$c" '.' yellow
            echo "Running; this can take 10-30 minutes..."
            # shellcheck disable=SC2086 # split the command into its arguments
            $c >"$tmp" 2>&1
            rc=$?
            # Drop the progress bars and "N% complete" lines that \r redraws
            out="$(tr -d '\000' <"$tmp" | tr '\r' '\n' \
                | grep -avE '^[[:space:]]*$|^[[:space:]]*\[[= ]*[0-9.]+%[= ]*\][[:space:]]*$|[0-9]+% complete\.?[[:space:]]*$')"
            echo "$out"
            (( rc != 0 )) && notes+=("$c exited $rc")
            case "$out" in
                *"component store is repairable"*)
                    notes+=("Component store is corrupt but repairable: run DISM /Online /Cleanup-Image /RestoreHealth, then sfc /scannow") ;;
                *"component store is not repairable"*)
                    notes+=("Component store is NOT repairable: an in-place Windows repair install is needed") ;;
                *"unable to fix some of them"*)
                    notes+=("sfc could not fix some files: run DISM /Online /Cleanup-Image /RestoreHealth, then sfc /scannow again; details in C:\\Windows\\Logs\\CBS\\CBS.log") ;;
                *"successfully repaired them"*)
                    notes+=("sfc found and repaired corrupt files; details in C:\\Windows\\Logs\\CBS\\CBS.log") ;;
                *"could not perform the requested operation"*)
                    notes+=("sfc could not run; try again after a reboot") ;;
                *"Cleanup Recommended : Yes"*)
                    notes+=("Component store cleanup recommended: run DISM /Online /Cleanup-Image /StartComponentCleanup") ;;
            esac
        done
        rm -f "$tmp"
        mkbanner "Windows health summary" '.' yellow
        if (( ${#notes[@]} == 0 ))
        then
            echo "No problems found"
        else
            printf '%s\n' "${notes[@]}"
        fi
    }

    ##
    # Online NTFS check of C: (chkdsk /scan): finds problems while Windows runs and
    # queues fixes it can't make online. Exit codes, per Microsoft's chkdsk docs:
    # 0 none found, 1 found and fixed, 2 cleanup done or needed, 3 not fixed
    function windiskcheck()
    {
        local rc
        mkbanner "windiskcheck" '#' yellow
        if ! id -G | grep -qw 544
        then
            echo "FAIL: run Cygwin as Administrator"
            return 1
        fi
        chkdsk.exe c: /scan
        rc=$?
        case "$rc" in
            0) echo "chkdsk: no problems found on C:" ;;
            1) echo "chkdsk: problems found on C: and fixed" ;;
            2) echo "chkdsk: only housekeeping on C: (cleanup done, or left for a /f run)" ;;
            *) echo "FAIL: chkdsk exited $rc: C: could not be checked, or problems were not fixed."
               echo "      Run chkdsk c: /spotfix and answer Y to fix them at the next restart" ;;
        esac
        return "$rc"
    }

    ##
    function windiskdefrag()
    {
        mkbanner "windiskdefrag" '#' yellow
        if id -G | grep -qw 544
        then
            defrag.exe /C /O /U /V
        else
            mkbanner "Disk Defragmentation" '.' yellow
            powershell.exe -NoProfile -Command \
                "Start-Process powershell.exe -Verb RunAs -Wait -ArgumentList '-NoProfile -Command defrag.exe /C /O /U /V; pause'"
        fi
    }

    ##
    function wincleanit()
    {
        if ! id -G | grep -qw 544
        then
            echo "FAIL: run Cygwin as Administrator"
            return 1
        fi
        mkbanner "Chocolatey Packages" '#' yellow
        patchchoco
        mkbanner "MS Store Packages" '#' yellow
        patchmsstore
        mkbanner "Disk Cleanup" '#' yellow
        windiskclean
        windiskcheck
        mkbanner "Disk Defragmentation" '#' yellow
        windiskdefrag
        if ! command -v sdelete >/dev/null 2>&1
        then
            echo "SKIPPING sdelete.  Install it with: choco install sdelete"
        elif [[ "$(powershell.exe -NoProfile -Command '(Get-PhysicalDisk | Where-Object DeviceId -eq (Get-Partition -DriveLetter C).DiskNumber).MediaType' | tr -d '\r')" == "SSD" ]]
        then
            echo "SKIPPING sdelete.  C: is an SSD"
        else
            mkbanner "sdelete" '#' yellow
            sdelete -accepteula -z c:
        fi
    }

    ##
    # Microsoft Safety Scanner, a second opinion that doesn't depend on Defender's
    # installation. It uses the same engine and signatures, packaged separately, so
    # it still works if malware has disabled or damaged Defender. It expires 10 days
    # after download, so a fresh copy is downloaded every run (a few hundred MB), its
    # Microsoft signature checked before it runs, and deleted afterwards. Detect only
    # (/N): it reports, and Defender or you remove. A full scan on Sundays (can take
    # hours), otherwise a quick scan (minutes). msert.exe scans in its own process,
    # so unlike Defender it can run at below-normal priority. mywinpatchall runs it
    # before mywinvscan so the two scans don't compete. Results come from this run's
    # part of %SystemRoot%\debug\msert.log, which Safety Scanner adds to each run.
    function mywinmsert()
    {
        mkbanner "mywinmsert" '#' yellow
        if ! id -G | grep -qw 544
        then
            echo "FAIL: run Cygwin as Administrator"
            return 1
        fi
        # shellcheck disable=SC2016
        winpsfile '
            $full = (Get-Date).DayOfWeek -eq "Sunday"
            $url = if ([Environment]::Is64BitOperatingSystem) { "https://go.microsoft.com/fwlink/?LinkId=212732" } else { "https://go.microsoft.com/fwlink/?LinkId=212733" }
            $dir = Join-Path $env:TEMP "msert-$PID"
            $exe = Join-Path $dir "msert.exe"
            $log = Join-Path $env:SystemRoot "debug\msert.log"
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
            try {
                "Downloading Microsoft Safety Scanner"
                try {
                    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
                    # Windows PowerShell redraws its progress bar for every chunk, which slows downloads
                    $ProgressPreference = "SilentlyContinue"
                    Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $exe -TimeoutSec 900 -ErrorAction Stop
                } catch {
                    "FAIL: Safety Scanner download: $($_.Exception.Message)"
                    return
                }
                $sig = Get-AuthenticodeSignature -LiteralPath $exe
                $signer = if ($sig.SignerCertificate) { $sig.SignerCertificate.Subject } else { "no signer" }
                if ($sig.Status -ne "Valid" -or $signer -notmatch "O=Microsoft Corporation") {
                    "FAIL: the Safety Scanner download is not validly signed by Microsoft ($($sig.Status), $signer); not run"
                    return
                }

                # Safety Scanner adds to its log each run; this run is what is new
                $before = [string](Get-Content -LiteralPath $log -Raw -ErrorAction SilentlyContinue)
                $opts = @("/Q", "/N")
                if ($full) { $opts += "/F" }
                "Running a $(if ($full) { "full scan (Sunday; this can take hours)" } else { "quick scan" }), detect only: msert.exe $($opts -join " ")"
                try {
                    $p = Start-Process -FilePath $exe -ArgumentList $opts -WindowStyle Hidden -PassThru -ErrorAction Stop
                } catch {
                    "FAIL: could not start the Safety Scanner: $($_.Exception.Message)"
                    return
                }
                try { $p.PriorityClass = "BelowNormal" } catch { Write-Verbose "priority unchanged" }
                $p.WaitForExit()

                $after = [string](Get-Content -LiteralPath $log -Raw -ErrorAction SilentlyContinue)
                $run = if ($before -and $after.StartsWith($before)) { $after.Substring($before.Length) } else { $after }
                $lines = @($run.Trim() -split "`r?`n")
                $lines | ForEach-Object { "  $_" }
                # Results Summary lists each threat as "Found <name>, not removed.";
                # the scan results above it as "Threat Detected: <name>..."
                $found = @($lines | Where-Object { $_ -match "^\s*Found\s" })
                if (-not $found) { $found = @($lines | Where-Object { $_ -match "^\s*Threat Detected" }) }
                if ($found) {
                    "FAIL: Safety Scanner found $($found.Count) threat(s), not removed (detect only); run a Defender scan or remove them: $(($found | ForEach-Object { $_.Trim() }) -join "; ")"
                } elseif ($run -match "No infection found") {
                    "Safety Scanner: no infection found"
                } else {
                    "FAIL: Safety Scanner results unclear (exit code $($p.ExitCode)); see $log"
                }
            } finally {
                Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
            }' | tr -d '\r'
    }

    ##
    # Emsisoft Emergency Kit's command-line scanner, a2cmd.exe. A different engine
    # from Defender's (Bitdefender's plus Emsisoft's own), so unlike the Safety
    # Scanner it's an independent second opinion. Runs only if C:\EEK exists (the
    # kit is portable: extract it there). Updates its signatures, then scans detect
    # only (no /quarantine or /delete): /full on Saturdays (can take hours), /quick
    # otherwise. Output goes to /tmp/mywineek.scan.log, which opens in Notepad if
    # anything is found.
    # This runs as administrator, but a folder made at the root of C: can be
    # changed by the user who made it, so a2cmd.exe must be validly signed by
    # Emsisoft, checked before the update and again after it.
    # a2cmd's exit codes and summary wording are checked conservatively: a
    # detection line, a non-zero "found" count or a non-zero exit code is a
    # failure, and so is output with no summary at all.
    function mywineek()
    {
        mkbanner "mywineek" '#' yellow
        local eek=/cygdrive/c/EEK a2cmd="" scan=/quick log=/tmp/mywineek.scan.log rc count detected
        local ps=/cygdrive/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe sigcheck
        if [[ ! -d "$eek" ]]
        then
            printf '%s\n' 'SKIPPING: C:\EEK not found (Emsisoft Emergency Kit is not installed)'
            return 0
        fi
        if ! id -G | grep -qw 544
        then
            echo "FAIL: run Cygwin as Administrator"
            return 1
        fi
        for a2cmd in "$eek"/bin64/a2cmd.exe "$eek"/bin32/a2cmd.exe
        do
            [[ -f "$a2cmd" ]] && break
        done
        if [[ ! -f "$a2cmd" ]]
        then
            printf '%s\n' 'FAIL: a2cmd.exe not found in C:\EEK\bin64 or C:\EEK\bin32'
            return 1
        fi
        # Exit 0 only if a2cmd.exe is validly signed by Emsisoft
        sigcheck="\$s = Get-AuthenticodeSignature -LiteralPath '$(cygpath -w "$a2cmd")'; if (\$s.Status -eq 'Valid' -and \$s.SignerCertificate -and \$s.SignerCertificate.Subject -match 'Emsisoft') { exit 0 } else { exit 1 }"
        if ! "$ps" -NoProfile -Command "$sigcheck"
        then
            echo "FAIL: $(cygpath -w "$a2cmd") isn't validly signed by Emsisoft; not run"
            return 1
        fi

        mkbanner "a2cmd /update" '.' yellow
        "$a2cmd" /update 2>&1 | tr -d '\r'
        rc=${PIPESTATUS[0]}
        (( rc == 0 )) || echo "WARN: a2cmd /update exited $rc; scanning with the signatures it has"
        if ! "$ps" -NoProfile -Command "$sigcheck"
        then
            echo "FAIL: $(cygpath -w "$a2cmd") isn't validly signed by Emsisoft after the update; not run"
            return 1
        fi

        # date +%u: 1 is Monday, 6 Saturday
        if [[ "$(date +%u)" == 6 ]]
        then
            scan=' /f=C: /pup /archive /ntfs '
            mkbanner "a2cmd $scan (Saturday; this can take hours)" '.' yellow
        else
            scan=' /memory /traces /malware /pup /archive /ntfs '
            mkbanner "a2cmd $scan" '.' yellow
        fi
        "$a2cmd" "$scan" 2>&1 | tr -d '\r' | tee "$log"
        rc=${PIPESTATUS[0]}

        detected="$(grep -iE '(^|[^[:alnum:]_])detected:' "$log")"
        count="$(grep -iE '^[[:space:]]*found[[:space:]]*:?[[:space:]]*[0-9]+[[:space:]]*$' "$log" | tail -1 | grep -oE '[0-9]+')"
        if [[ -n "$detected" ]] || (( ${count:-0} > 0 || rc != 0 ))
        then
            echo "FAIL: Emsisoft found malware or failed (exit code $rc; nothing removed, detect only; see $log):"
            if [[ -n "$detected" ]]
            then
                echo "  ${detected//$'\n'/$'\n'  }"
            elif (( ${count:-0} > 0 ))
            then
                echo "  $count found"
            else
                echo "  no detections listed"
            fi
            # Found something: open the log in Notepad (cygstart doesn't wait)
            if [[ -n "$detected" ]] || (( ${count:-0} > 0 ))
            then
                cygstart notepad.exe "$(cygpath -w "$log")"
            fi
            return 1
        elif [[ "$count" == 0 ]]
        then
            echo "Emsisoft Emergency Kit: no malware found"
        else
            echo "FAIL: Emsisoft results unclear: no summary in the output (exit code $rc); see $log"
            return 1
        fi
    }

    ##
    # Starts a full Microsoft Defender scan limited to 50% CPU and returns. The scan
    # runs in a hidden PowerShell started by Windows, not Cygwin, so it keeps going
    # after Cygwin exits; it can take hours. Its output and MpCmdRun's exit code
    # (0 clean or remediated, 2 needs attention) go to /tmp/mywinvscan.scan.log.
    # MsMpEng.exe does the scanning and its priority can't be lowered, so the CPU
    # limit is set in Defender's preferences. MpCmdRun.exe isn't on PATH, and the
    # current one is in a versioned Platform dir.
    function mywinvscan()
    {
        mkbanner "mywinvscan" '#' yellow
        local cpu=50 mpcmd log=/tmp/mywinvscan.scan.log wmpcmd wlog script
        local ps=/cygdrive/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe
        local -a opts=(-Scan -ScanType 2)
        if ! id -G | grep -qw 544
        then
            echo "FAIL: run Cygwin as Administrator"
            return 1
        fi
        mpcmd="$(printf '%s\n' "/cygdrive/c/ProgramData/Microsoft/Windows Defender/Platform/"*/MpCmdRun.exe | sort -V | tail -1)"
        [[ -x "$mpcmd" ]] || mpcmd="/cygdrive/c/Program Files/Windows Defender/MpCmdRun.exe"
        if [[ ! -x "$mpcmd" ]]
        then
            echo "FAIL: MpCmdRun.exe not found"
            return 1
        fi

        # By default Defender throttles only scheduled scans. These preferences
        # persist, so scheduled scans get the same limit afterwards.
        echo "Limiting Defender scans to ${cpu}% CPU"
        "$ps" -NoProfile -Command "Set-MpPreference -ScanAvgCPULoadFactor $cpu -ThrottleForScheduledScanOnly \$false -ErrorAction Stop; Get-MpPreference | Format-List ScanAvgCPULoadFactor, ThrottleForScheduledScanOnly" \
            | tr -d '\r' \
            || echo "WARN: could not set the Defender CPU limit; the scan will not be throttled"
        # Ask this scan to follow that limit, on platforms whose MpCmdRun lists the switch
        "$mpcmd" -h 2>&1 | grep -qi CpuThrottling && opts+=(-CpuThrottling)

        # The detached PowerShell runs MpCmdRun, logs its output, then appends the
        # exit code. base64 so there is no quoting to survive Windows command-line parsing
        wmpcmd="$(cygpath -w "$mpcmd")"
        wlog="$(cygpath -w "$log")"
        script="& '$wmpcmd' ${opts[*]} 2>&1 | Out-File -Encoding ascii -FilePath '$wlog'
Add-Content -Encoding ascii -Path '$wlog' -Value \"MpCmdRun exit code: \$LASTEXITCODE (0 = clean or remediated)\""
        script="$(printf '%s' "$script" | iconv -f UTF-8 -t UTF-16LE | base64 | tr -d '\n')"
        rm -f "$log"
        echo "Starting $mpcmd ${opts[*]}"
        if ! "$ps" -NoProfile -Command "Start-Process -WindowStyle Hidden -FilePath powershell.exe -ArgumentList '-NoProfile','-NonInteractive','-EncodedCommand','$script'"
        then
            echo "FAIL: could not start the Defender scan"
            return 1
        fi
        echo "Defender full scan started in the background. When it finishes, the exit code is"
        echo "at the end of $log; non-zero means check Windows Security > Protection history."
        echo "Cancel it with: \"$mpcmd\" -Scan -Cancel"
    }

    ##
    function mywinclam()
    {
        mkbanner "mywinclam" '#' yellow
        if ! id -G | grep -qw 544
        then
            echo "FAIL: run Cygwin as Administrator"
            return 1
        fi
        local clamdir conf data wdata db winhome t
        local -a targets paths
        clamdir="$(printf '%s\n' /cygdrive/c/ProgramData/chocolatey/lib/clamav/tools/clamav-*.win.x64 | sort -V | tail -1)"
        if [[ ! -x "$clamdir/freshclam.exe" || ! -x "$clamdir/clamscan.exe" ]]
        then
            echo "FAIL: NO CLAMAV: RUN choco install -y clamav"
            return 1
        fi
        conf="$clamdir/freshclam.conf"
        # Database and logs live outside the versioned choco dir so upgrades keep them
        data=/cygdrive/c/ProgramData/clamav
        mkdir -p "$data/database" "$data/log" || return 1
        wdata="$(cygpath -w "$data")"
        if [[ ! -s "$conf" ]]
        then
            cat >"$conf" <<EOF
DatabaseDirectory $wdata\database
CVDCertsDirectory $(cygpath -w "$clamdir")\certs
UpdateLogFile     $wdata\log\freshclam.log
LogTime           yes
LogVerbose        yes
LogRotate         yes
DatabaseMirror    database.clamav.net
MaxAttempts       5
CompressLocalDatabase no
EOF
        fi
        # clamscan doesn't read freshclam.conf, so pass it the same database
        db="$(awk '$1 == "DatabaseDirectory" { sub(/^[ \t]*DatabaseDirectory[ \t]+/, ""); sub(/[ \t\r]+$/, ""); print }' "$conf")"

        winhome="/cygdrive/c/users/$(whoami)"
        targets=(
            ${VIRTUAL_ENV:+"$VIRTUAL_ENV"}
            "$winhome"/Downloads
            "$winhome"/Documents
            "$winhome"/.vscode
            "$winhome"/AppData/Roaming/Mozilla/Firefox/Profiles/*/extensions
            "${HOME}"/.cpan
            "${HOME}"/.local
            "${HOME}"/.npm
        )
        # clamscan.exe is a Windows program, so it needs Windows paths
        for t in "${targets[@]}"
        do
            [[ -e "$t" ]] && paths+=("$(cygpath -w "$t")")
        done
        if (( ${#paths[@]} == 0 ))
        then
            echo "FAIL: nothing to scan"
            return 1
        fi

        rm -f "$wdata\\log\\clamscan.log" >/dev/null 2>&1
        nice "$clamdir/freshclam.exe" --config-file="$(cygpath -w "$conf")" --show-progress -v >/dev/null 2>&1

        # Show a running clock while clamscan works. It writes to /dev/tty so
        # it stays out of the log when the output is piped to tee.
        local start=$SECONDS timer_pid="" oldtrap elapsed
        if ( : >/dev/tty ) 2>/dev/null
        then
            # The 2>/dev/null hides bash's "[1] PID" job notice
            {
                while :
                do
                    elapsed=$(( SECONDS - start ))
                    printf '\r\033[Kclamscan running: %02d:%02d:%02d' \
                        $(( elapsed / 3600 )) $(( elapsed % 3600 / 60 )) $(( elapsed % 60 ))
                    sleep 1
                done >/dev/tty &
            } 2>/dev/null
            timer_pid=$!
        fi
        # Ctrl+C stops clamscan but still falls through to stop the clock
        oldtrap="$(trap -p INT)"
        trap ':' INT

        nice "$clamdir/clamscan.exe" -r -i \
            ${db:+--database="$db"} \
            --detect-pua=no \
            --fail-if-cvd-older-than=7 \
            --exclude-dir='[\\/]OneDrive' \
            --max-filesize=500M --max-scansize=1000M --max-dir-recursion=30 \
            --log="$wdata\\log\\clamscan.log" \
            "${paths[@]}" >/dev/null 2>&1

        if [[ -n "$timer_pid" ]]
        then
            # The 2>/dev/null hides bash's "Terminated" job notice
            { kill "$timer_pid" && wait "$timer_pid"; } 2>/dev/null
            printf '\r\033[K' >/dev/tty
        fi
        if [[ -n "$oldtrap" ]]
        then
            eval "$oldtrap"
        else
            trap - INT
        fi
        elapsed=$(( SECONDS - start ))
        printf 'clamscan took %02d:%02d:%02d\n' \
            $(( elapsed / 3600 )) $(( elapsed % 3600 / 60 )) $(( elapsed % 60 ))
        mkbanner "CLAM SCAN LOG" '-' yellow
        cat "$wdata\\log\\clamscan.log"
    }

    ##
    function pswin() {
        tasklist.exe /FO TABLE
    }

    ##
    function smem() {
        tasklist.exe /FO TABLE /NH | sort -k5 -n -r
    }

    ##
    function free() {
        powershell.exe -NoProfile -Command "Get-CimInstance Win32_OperatingSystem | Select-Object @{Name='TotalGB'; Expression={'{0:N2}' -f (\$_.TotalVisibleMemorySize / 1MB)}}, @{Name='FreeGB'; Expression={'{0:N2}' -f (\$_.FreePhysicalMemory / 1MB)}}"
    }

fi

##################################################
# FreeBSD, OpenBSD, NetBSD aliases and functions
##################################################
if uname -s 2>/dev/null|grep -q BSD
then
    ##
    # Like the Mac free(), in GiB: top's memory line has no total (FreeBSD's).
    # Cache is inactive pages, available is free + inactive, and used is the
    # rest (active, wired, laundry, buffers).
    unalias free 2>/dev/null
    function free()
    {
        local total pages swap
        # NetBSD's 64-bit total is hw.physmem64; FreeBSD's and OpenBSD's is
        # hw.physmem. OpenBSD's sysctl exits 0 on unknown names, so test the
        # output, not the status
        total="$(sysctl -n hw.physmem64 2>/dev/null)"
        [[ -n "$total" ]] || total="$(sysctl -n hw.physmem 2>/dev/null)"
        # "bytes-per-page free-pages inactive-pages"
        if [[ "$(uname -s)" == FreeBSD ]]
        then
            pages="$(sysctl -n hw.pagesize vm.stats.vm.v_free_count vm.stats.vm.v_inactive_count 2>/dev/null |
                awk '{ v[NR] = $1 } END { print v[1], v[2], v[3] }')"
        else
            pages="$(vmstat -s 2>/dev/null | awk '
                /bytes per page/ { ps = $1 } /pages free$/ { f = $1 } /pages inactive$/ { i = $1 }
                END { print ps, f, i }')"
        fi
        # FreeBSD prints "Total: 2097152 0", OpenBSD and NetBSD print
        # "total: 2097152 1K-blocks allocated, 0 used, 2097152 available"
        swap="$(swapctl -sk 2>/dev/null | awk '
            tolower($1) == "total:" { u = ($3 ~ /^[0-9]+$/) ? $3 : $5; print $2, u }')"
        if [[ -z "$total" ]]
        then
            echo "FAIL: can't read the memory size from sysctl"
            return 1
        fi

        awk -v total="$total" -v pages="$pages" -v swap="$swap" 'BEGIN {
            gb = 1024 ^ 3
            split(pages, p, " "); split(swap, s, " ")
            fr = p[2] * p[1]; cache = p[3] * p[1]; avail = fr + cache
            used = total - avail; if (used < 0) used = 0
            st = s[1] * 1024; su = s[2] * 1024
            printf "%-6s %11s %11s %11s %11s %11s\n", "", "total", "used", "free", "cache", "available"
            printf "%-6s %10.2fG %10.2fG %10.2fG %10.2fG %10.2fG\n", "Mem:", \
                total/gb, used/gb, fr/gb, cache/gb, avail/gb
            printf "%-6s %10.2fG %10.2fG %10.2fG\n", "Swap:", st/gb, su/gb, (st - su)/gb
        }'
    }

    ##
    # Functions, not aliases, so mynixpatchall can call them
    function patchfreebsd()
    {
        mkbanner "patchfreebsd" '#' yellow
        local -a asroot=(sudo)
        (( EUID == 0 )) && asroot=()
        "${asroot[@]}" pkg update
        echo -e "y\ny\n" |"${asroot[@]}" pkg upgrade
    }

    ##
    function patchopenbsd()
    {
        mkbanner "patchopenbsd" '#' yellow
        local -a asroot=(sudo)
        (( EUID == 0 )) && asroot=()
        "${asroot[@]}" syspatch
        "${asroot[@]}" fw_update
        "${asroot[@]}" pkg_add -u
    }

    ##
    function freebsdmodpkgcheck()
    {
        # Like modpkgcheck, list loaded kernel files (the kernel and its modules)
        # that aren't from a package or the base system, or that changed since
        # they were installed. Checked like myfreebsdprocsigs: packages (and
        # pkgbase systems) with pkg check, other base files with freebsd-update IDS,
        # which only works on releases kept up to date with freebsd-update, not
        # custom kernels.
        mkbanner "freebsdmodpkgcheck" '#' yellow
        local kerndir path module pkg text ids idsrun="" havepkg=""
        local found=0 modified=0
        local -a asroot=(sudo) paths
        local -A verify

        if [[ "$(uname -s 2>/dev/null)" != FreeBSD ]]
        then
            echo "FAIL: freebsdmodpkgcheck is for FreeBSD"
            return 1
        fi
        (( EUID == 0 )) && asroot=()
        # pkg -N checks for pkg without the bootstrap's install prompt
        pkg -N >/dev/null 2>&1 && havepkg=1

        # The directory the running kernel booted from, e.g. /boot/kernel
        kerndir="$(sysctl -n kern.bootfile 2>/dev/null)"
        kerndir="${kerndir%/*}"
        [[ -n "$kerndir" ]] || kerndir=/boot/kernel

        # kldstat -v ends each file's line with its path in parentheses
        mapfile -t paths < <(kldstat -v 2>/dev/null |
            awk '$1 ~ /^[0-9]+$/ && $NF ~ /^\(\/.*\)$/ { print substr($NF, 2, length($NF) - 2) }' |sort -u)
        if (( ${#paths[@]} == 0 ))
        then
            echo "FAIL: kldstat -v listed no files"
            return 1
        fi

        for path in "${paths[@]}"
        do
            module="${path##*/}"
            if [[ ! -e "$path" ]]
            then
                echo "ALERT=\"No file for module=$module filename=$path\""
                found=$((found+1))
                continue
            fi
            pkg=""
            [[ -n "$havepkg" ]] && pkg="$(pkg which -q "$path" 2>/dev/null)"
            if [[ -n "$pkg" ]]
            then
                [[ -z "${verify[$pkg]+set}" ]] \
                    && verify[$pkg]="$("${asroot[@]}" pkg check -s "$pkg" 2>&1)"
                text="${verify[$pkg]}"
            else
                if [[ "$path" != "$kerndir"/* ]]
                then
                    echo "ALERT=\"No package for module=$module filename=$path\""
                    found=$((found+1))
                    continue
                fi
                pkg=base
                if [[ -z "$idsrun" ]]
                then
                    idsrun=1
                    if ! ids="$("${asroot[@]}" freebsd-update --not-running-from-cron IDS 2>/dev/null)"
                    then
                        echo "NOTE: base modules not checked: freebsd-update IDS failed"
                        ids=""
                    fi
                fi
                text="$ids"
            fi
            if _myprocsigs_listed "$text" "$path"
            then
                echo "ALERT=\"Modified module=$module filename=$path package=$pkg\""
                modified=$((modified+1))
            fi
        done
        (( found > 0 )) && echo "Found $found modules without packages"
        (( modified > 0 )) && echo "Found $modified modules modified since install"
        if (( found == 0 && modified == 0 ))
        then
            echo "All kernel modules have packages and match them"
        fi
    }

    ##
    function myfreebsdprocsigs()
    {
        # Like mylinuxprocsigs, list running programs that are
        #   DELETED   gone from disk, or its path can't be found
        #   UNOWNED   not from a package or the base system
        #   MODIFIED  changed since it was installed
        # Packages (and pkgbase systems) are checked with pkg check. Other base
        # programs are checked with freebsd-update IDS, which is slow and only works
        # on releases kept up to date with freebsd-update. Jails are skipped.
        mkbanner "myfreebsdprocsigs" '#' yellow
        local pid jid flags comm exe pkg text ids idsrun=""
        local -a asroot=(sudo) pids exes
        local -A verify

        if [[ "$(uname -s 2>/dev/null)" != FreeBSD ]]
        then
            echo "FAIL: myfreebsdprocsigs is for FreeBSD"
            return 1
        fi
        (( EUID == 0 )) && asroot=()

        # Host processes only (jail 0), skipping kernel processes (P_SYSTEM flag)
        while read -r pid jid flags
        do
            (( jid == 0 && ! (0x$flags & 0x200) )) && pids+=("$pid")
        done < <(ps -axo pid=,jid=,flags=)
        mapfile -t exes < <("${asroot[@]}" procstat -h -b "${pids[@]}" 2>/dev/null |
            while read -r pid comm _ exe
            do
                if [[ "$exe" == /* && -e "$exe" ]]
                then
                    echo "$exe"
                else
                    echo "(pid $pid: $comm)"
                fi
            done | sort -u)

        for exe in "${exes[@]}"
        do
            if [[ "$exe" != /* ]]
            then
                printf '%-9s %s\n' DELETED "$exe"
                continue
            fi
            pkg="$(pkg which -q "$exe" 2>/dev/null)"
            if [[ -n "$pkg" ]]
            then
                [[ -z "${verify[$pkg]+set}" ]] \
                    && verify[$pkg]="$("${asroot[@]}" pkg check -s "$pkg" 2>&1)"
                text="${verify[$pkg]}"
            else
                case "$exe" in
                    /bin/*|/sbin/*|/libexec/*|/rescue/*|/usr/bin/*|/usr/sbin/*|/usr/libexec/*|/usr/lib/*) ;;
                    *)
                        printf '%-9s %s\n' UNOWNED "$exe"
                        continue
                        ;;
                esac
                pkg=base
                if [[ -z "$idsrun" ]]
                then
                    idsrun=1
                    if ! ids="$("${asroot[@]}" freebsd-update --not-running-from-cron IDS 2>/dev/null)"
                    then
                        echo "NOTE: base programs not checked: freebsd-update IDS failed"
                        ids=""
                    fi
                fi
                text="$ids"
            fi
            _myprocsigs_listed "$text" "$exe" && printf '%-9s %s (%s)\n' MODIFIED "$exe" "$pkg"
        done
    }

    ##
    function myopenbsdprocsigs()
    {
        # Like mylinuxprocsigs, list running programs that are
        #   DELETED   gone from disk
        #   UNOWNED   not from a package or the base system
        #   MODIFIED  differs from the SHA-256 its package recorded
        # OpenBSD doesn't reveal a running program's path, so each one is found by
        # its inode (from fstat). Base programs have no recorded checksums, so they
        # are only checked for being in a base directory.
        mkbanner "myopenbsdprocsigs" '#' yellow
        local mount ino cmd pid dev exe pkg want have
        local -a asroot=(sudo)
        local -a dirs=(/bin /sbin /usr/bin /usr/sbin /usr/libexec /usr/X11R6/bin
                       /usr/local/bin /usr/local/sbin /usr/local/libexec)
        local -A where devof seen

        if [[ "$(uname -s 2>/dev/null)" != OpenBSD ]]
        then
            echo "FAIL: myopenbsdprocsigs is for OpenBSD"
            return 1
        fi
        (( EUID == 0 )) && asroot=()

        # device:inode -> path for every file in the usual program directories
        while read -r dev ino exe
        do
            [[ -z "${where[$dev:$ino]+set}" ]] && where[$dev:$ino]="$exe"
        done < <(find "${dirs[@]}" -type f -exec stat -f '%d %i %N' {} + 2>/dev/null)

        while read -r mount ino cmd pid
        do
            [[ -n "${seen[$mount:$ino]+set}" ]] && continue
            seen[$mount:$ino]=1
            [[ -z "${devof[$mount]+set}" ]] && devof[$mount]="$(stat -f %d "$mount")"
            exe="${where[${devof[$mount]}:$ino]}"
            [[ -z "$exe" ]] \
                && exe="$("${asroot[@]}" find "$mount" -xdev -type f -inum "$ino" 2>/dev/null |head -n1)"
            if [[ -z "$exe" ]]
            then
                printf '%-9s %s\n' DELETED "(pid $pid: $cmd)"
                continue
            fi

            pkg="$(pkg_info -E "$exe" 2>/dev/null |head -n1)"
            pkg="${pkg##*: }"
            if [[ -z "$pkg" ]]
            then
                case "$exe" in
                    /usr/local/*) ;;
                    /bin/*|/sbin/*|/usr/bin/*|/usr/sbin/*|/usr/libexec/*|/usr/X11R6/*) continue ;;
                esac
                printf '%-9s %s\n' UNOWNED "$exe"
                continue
            fi

            # Find this file's @sha line in the package's packing list
            want="$(awk -v f="$exe" '
                $1 == "@cwd" { cwd = $2; sub(/\/+$/, "", cwd); next }
                /^@(bin|file|lib|so|shlib|static-lib|man|info) / { cur = cwd "/" substr($0, index($0, " ") + 1); next }
                !/^@/ { cur = cwd "/" $0; next }
                $1 == "@sha" && cur == f { print $2; exit }' "/var/db/pkg/$pkg/+CONTENTS" 2>/dev/null)"
            [[ -z "$want" ]] && continue
            have="$("${asroot[@]}" sha256 -qb "$exe" 2>/dev/null)"
            [[ "$have" != "$want" ]] && printf '%-9s %s (%s)\n' MODIFIED "$exe" "$pkg"
        done < <("${asroot[@]}" fstat 2>/dev/null |awk '$4 == "text" {print $5, $6, $2, $3}')
    }

    ##
    function mynetbsdprocsigs()
    {
        # Like mylinuxprocsigs, list running programs that are
        #   DELETED   gone from disk, or its path can't be found
        #   UNOWNED   not from a pkgsrc package or the base system
        #   MODIFIED  changed since its pkgsrc package installed it
        # Uses /proc, which must be mounted. pkgsrc programs are checked with
        # pkg_admin check. Base programs have no recorded checksums, so they are
        # only checked for being in a base directory.
        mkbanner "mynetbsdprocsigs" '#' yellow
        local exe pkg
        local -a asroot=(sudo) exes
        local -A verify

        if [[ "$(uname -s 2>/dev/null)" != NetBSD ]]
        then
            echo "FAIL: mynetbsdprocsigs is for NetBSD"
            return 1
        fi
        if [[ ! -d /proc/1 ]]
        then
            echo "FAIL: /proc isn't mounted: run sudo mount_procfs procfs /proc"
            return 1
        fi
        (( EUID == 0 )) && asroot=()

        # One path per running program, skipping pid 0 (the kernel)
        # shellcheck disable=SC2016
        mapfile -t exes < <("${asroot[@]}" sh -c '
            for d in /proc/[1-9]*
            do
                [ -d "$d" ] || continue
                readlink "$d/exe" 2>/dev/null || echo "(pid ${d#/proc/}: $(cat "$d/cmdline" 2>/dev/null |tr "\0" " "))"
            done' | sort -u)

        for exe in "${exes[@]}"
        do
            if [[ "$exe" != /* || ! -e "$exe" ]]
            then
                printf '%-9s %s\n' DELETED "$exe"
                continue
            fi
            pkg="$(pkg_info -Fe "$exe" 2>/dev/null |head -n1)"
            if [[ -z "$pkg" ]]
            then
                case "$exe" in
                    /bin/*|/sbin/*|/libexec/*|/rescue/*|/usr/bin/*|/usr/sbin/*|/usr/libexec/*|/usr/games/*|/usr/X11R7/*) ;;
                    *) printf '%-9s %s\n' UNOWNED "$exe" ;;
                esac
                continue
            fi
            [[ -z "${verify[$pkg]+set}" ]] \
                && verify[$pkg]="$("${asroot[@]}" pkg_admin check "$pkg" 2>&1)"
            _myprocsigs_listed "${verify[$pkg]}" "$exe" && printf '%-9s %s (%s)\n' MODIFIED "$exe" "$pkg"
        done
    }
fi

##################################################
# SunOS/Illumos-specific aliases and functions
##################################################
if uname -os 2>/dev/null|grep -qiE 'sunos|illumos'
then
    alias free="top -d 2 |grep -E '^Memory:'|head -1"

    ##
    # pkg update exits 4 when there's nothing to update. An update to the OS
    # itself goes into a new boot environment, which is only used after a reboot.
    function patchopenindiana()
    {
        mkbanner "patchopenindiana" '#' yellow
        local rc be
        local -a asroot=(sudo)
        (( EUID == 0 )) && asroot=()
        "${asroot[@]}" pkg update
        rc=$?
        case $rc in
            0) ;;
            4) echo "No updates available" ;;
            *)
                echo "FAIL: pkg update exited with $rc"
                return "$rc"
                ;;
        esac
        # beadm flags: N = active now, R = active on reboot
        be="$(beadm list -H 2>/dev/null |awk -F';' '$3 ~ /R/ && $3 !~ /N/ { print $1 }')"
        if [[ -n "$be" ]]
        then
            echo "REBOOT to switch to the updated boot environment $be"
        fi
    }

    ##
    function openindianamodpkgcheck()
    {
        # Like modpkgcheck, list loaded kernel modules that weren't installed by
        # any IPS package, or that changed since (pkg verify), followed by pkg
        # verify's reasons. modinfo doesn't say which file a module came from, so
        # every file with its name in the module path is checked.
        mkbanner "openindianamodpkgcheck" '#' yellow
        local plat arch module f pkg verify why
        local found=0 modified=0
        local -a asroot=(sudo) modules pkgs
        local -A cands owner

        if ! uname -os 2>/dev/null |grep -qiE 'sunos|illumos'
        then
            echo "FAIL: openindianamodpkgcheck is for OpenIndiana"
            return 1
        fi
        if [[ "$(zonename 2>/dev/null || echo global)" != global ]]
        then
            echo "FAIL: openindianamodpkgcheck needs the global zone"
            return 1
        fi
        (( EUID == 0 )) && asroot=()
        plat="$(uname -i 2>/dev/null)"
        arch="$(isainfo -k 2>/dev/null)"
        [[ -n "$arch" ]] || arch=amd64

        # Module names (column 6), once each, since modinfo can list one more than once
        mapfile -t modules < <(modinfo 2>/dev/null |awk 'NR > 1 && NF >= 6 { print $6 }' |sort -u)
        if (( ${#modules[@]} == 0 ))
        then
            echo "FAIL: modinfo listed no modules"
            return 1
        fi

        # Every module file for this kernel's ISA, e.g. /kernel/drv/amd64/e1000g
        for f in /platform/"$plat"/kernel/{,*/}"$arch"/* /kernel/{,*/}"$arch"/* /usr/kernel/{,*/}"$arch"/*
        do
            [[ -f "$f" ]] && cands[${f##*/}]+="$f"$'\n'
        done

        # Owning package of each file, from one pass over all installed files
        while IFS=$'\t' read -r f pkg
        do
            owner[$f]="$pkg"
        done < <(pkg contents -H -o path,pkg.name -t file,hardlink 2>/dev/null |
            awk 'NR == FNR { want[$0] = 1; next } ("/" $1) in want { print "/" $1 "\t" $2 }' \
                <(printf '%s' "${cands[@]}") -)

        # Verify every owning package in one run, since pkg verify's planning alone takes minutes
        mapfile -t pkgs < <(printf '%s\n' "${owner[@]}" |sort -u)
        (( ${#pkgs[@]} )) && verify="$("${asroot[@]}" pkg verify "${pkgs[@]}" 2>&1)"

        for module in "${modules[@]}"
        do
            # krtld is linked into unix
            [[ "$module" == krtld ]] && continue
            if [[ -z "${cands[$module]}" ]]
            then
                echo "ALERT=\"No file for module=$module\""
                found=$((found+1))
                continue
            fi
            while IFS= read -r f
            do
                [[ -n "$f" ]] || continue
                pkg="${owner[$f]}"
                if [[ -z "$pkg" ]]
                then
                    echo "ALERT=\"No package for module=$module filename=$f\""
                    found=$((found+1))
                    continue
                fi
                # The ERROR lines under this file's "file:" (or "hardlink:") line
                why="$(awk -v rel="${f#/}" '
                    { line = $0; sub(/^[ \t]+/, "", line) }
                    line ~ /^pkg:\/\// || line ~ /^[a-z]+: / { hit = (line == "file: " rel || line == "hardlink: " rel); next }
                    hit && line ~ /^ERROR: / { print "          " substr(line, 8) }' <<<"$verify")"
                if [[ -n "$why" ]]
                then
                    echo "ALERT=\"Modified module=$module filename=$f package=$pkg\""
                    printf '%s\n' "$why"
                    modified=$((modified+1))
                fi
            done <<<"${cands[$module]}"
        done
        (( found > 0 )) && echo "Found $found modules without packages"
        (( modified > 0 )) && echo "Found $modified modules modified since install"
        if (( found == 0 && modified == 0 ))
        then
            echo "All kernel modules have packages and match them"
        fi
    }

    ##
    function myopenindianaprocsigs()
    {
        # Like mylinuxprocsigs, list running programs that are
        #   DELETED   gone from disk, or its path can't be found
        #   UNOWNED   not installed by any IPS package
        #   MODIFIED  changed since its package installed it (pkg verify)
        # The whole OS is IPS packages, so base programs are checked too, and
        # MODIFIED lines are followed by pkg verify's reasons (Hash, Mode, ...).
        # Processes in other zones are skipped.
        mkbanner "myopenindianaprocsigs" '#' yellow
        local zone pid class exe pkg verify why
        local -a asroot=(sudo) pids exes pkgs
        local -A owner

        if ! uname -os 2>/dev/null |grep -qiE 'sunos|illumos'
        then
            echo "FAIL: myopenindianaprocsigs is for OpenIndiana"
            return 1
        fi
        (( EUID == 0 )) && asroot=()

        # This zone's processes, skipping kernel ones (class SYS)
        zone="$(zonename 2>/dev/null || echo global)"
        while read -r pid class
        do
            [[ "$class" != SYS ]] && pids+=("$pid")
        done < <(ps -z "$zone" -o pid=,class=)
        # shellcheck disable=SC2016
        mapfile -t exes < <("${asroot[@]}" sh -c '
            for p in "$@"
            do
                [ -d "/proc/$p" ] || continue
                if t=$(ls -l "/proc/$p/path/a.out" 2>/dev/null)
                then
                    echo "${t#* -> }"
                else
                    echo "(pid $p: $(ps -o comm= -p "$p"))"
                fi
            done' sh "${pids[@]}" | sort -u)

        # Owning package of each program, from one pass over all installed files
        while IFS=$'\t' read -r exe pkg
        do
            owner[$exe]="$pkg"
        done < <(pkg contents -H -o path,pkg.name -t file,hardlink 2>/dev/null |
            awk 'NR == FNR { want[$0] = 1; next } ("/" $1) in want { print "/" $1 "\t" $2 }' \
                <(printf '%s\n' "${exes[@]}") -)

        # Verify every owning package in one run, since pkg verify's planning alone takes minutes
        mapfile -t pkgs < <(printf '%s\n' "${owner[@]}" |sort -u)
        (( ${#pkgs[@]} )) && verify="$("${asroot[@]}" pkg verify "${pkgs[@]}" 2>&1)"

        for exe in "${exes[@]}"
        do
            if [[ "$exe" != /* || ! -e "$exe" ]]
            then
                printf '%-9s %s\n' DELETED "$exe"
                continue
            fi
            pkg="${owner[$exe]}"
            if [[ -z "$pkg" ]]
            then
                printf '%-9s %s\n' UNOWNED "$exe"
                continue
            fi
            # The ERROR lines under this program's "file:" (or "hardlink:") line
            why="$(awk -v rel="${exe#/}" '
                { line = $0; sub(/^[ \t]+/, "", line) }
                line ~ /^pkg:\/\// || line ~ /^[a-z]+: / { hit = (line == "file: " rel || line == "hardlink: " rel); next }
                hit && line ~ /^ERROR: / { print "          " substr(line, 8) }' <<<"$verify")"
            if [[ -n "$why" ]]
            then
                printf '%-9s %s (%s)\n' MODIFIED "$exe" "$pkg"
                printf '%s\n' "$why"
            fi
        done
    }

    ##
    function myopenindianacleanupzfs()
    {
        mkbanner "myopenindianacleanupzfs" '#' yellow
        local -a asroot=(sudo)
        local old_be snapshot pool
        (( EUID == 0 )) && asroot=()

        "${asroot[@]}" beadm list -H | awk -F';' '$3 !~ /[NR]/ {print $1}' | while read -r old_be; do
            echo "Removing old boot environment: ${old_be}"
            "${asroot[@]}" beadm destroy -F "${old_be}"
        done
        for snapshot in $("${asroot[@]}" zfs list -H -t snapshot -o name 2>/dev/null)
        do
            # zfs destroy -nv lists snapshots that would be destroyed, one per line
            if "${asroot[@]}" zfs destroy -nv "$snapshot" 2>/dev/null |grep -qv '^would destroy'
            then
                echo "DESTROYING snapshot $snapshot"
                "${asroot[@]}" zfs destroy "$snapshot"
            fi
        done
        "${asroot[@]}" zpool list -H -o name |while read -r pool
        do
            "${asroot[@]}" zpool trim "$pool"
            "${asroot[@]}" zpool scrub "$pool"
        done
        "${asroot[@]}" zpool status -v
    }

    ##
    function myopenindianapatchall()
    {
        myopenindianacleanupzfs 2>&1 |tee /tmp/myopenindianacleanupzfs.log
        patchpkgin 2>&1 |tee /tmp/patchpkgin.log
        patchmods
        myunixclam 2>&1 |tee /tmp/myunixclam.log
        patchopenindiana 2>&1 |tee /tmp/patchopenindiana.log
        myopenindianaprocsigs 2>&1 |tee /tmp/myopenindianaprocsigs.log
        openindianamodpkgcheck 2>&1 |tee /tmp/openindianamodpkgcheck.log
    }

fi

##################################################
# macOS-specific aliases and functions
##################################################
if uname -s 2>/dev/null|grep -q Darwin
then

    alias micreset='tccutil reset Microphone'

    [[ -e /opt/local/bin/sudo ]] && alias s='/opt/local/bin/sudo'

    IFS=$'\n'
    for i in /Applications/*.app/Contents/MacOS
    do
        export PATH="${PATH}:${i}"
    done
    IFS=$' \t\n'
    command -v MacVim >/dev/null 2>&1 && alias gvim=MacVim

    ##
    function patchmac()
    {
        mkbanner "patchmac" '#' yellow
        if command -v mas >/dev/null 2>&1
        then
            mas outdated
            mas upgrade
        else
            echo "FAIL: SKIPPING mas.  Install mas with homebrew"
        fi
        softwareupdate --list
        softwareupdate --install --all --agree-to-license
    }

    ##
    function patchmacports()
    {
        mkbanner "patchmacports" '#' yellow
        xcode-select --install
        xcodebuild -checkFirstLaunchStatus \
            || /opt/local/bin/sudo xcodebuild -license accept \
            || sudo xcodebuild -license accept
        xcodebuild -runFirstLaunch -checkForNewerComponents
        echo y|sudo port selfupdate
        echo y|sudo port -cu upgrade outdated
        echo y|sudo port uninstall inactive
        echo y|sudo port reclaim
        echo y|sudo port clean --all -f all >/dev/null 2>&1 &
        # shellcheck disable=SC2024 # the list file should be owned by me, not root
        echo y|sudo port list installed > ~/port-list-installed 2>/dev/null &
        echo y|sudo port diagnose
        sudo chmod -R go+rX /opt/local/{Library,bin,sbin,lib,libexec,share,include}
    }

    ##
    function patchmacfirefox() 
        {
        mkbanner "patchmacfirefox" '#' yellow
        local was_running=0
        local outdated

        # Verify Firefox is managed by Homebrew
        if ! brew list --cask firefox &>/dev/null; then
            echo "Firefox is not managed by Homebrew"
            return 1
        fi

        # Refresh Homebrew metadata
        echo "Checking for Firefox updates..."
        if ! brew update
        then
            echo "Failed to update Homebrew. Please check your Homebrew installation."
            return 1
        fi
    
        # Check for updates without modifying Firefox
        outdated=$(brew outdated --cask --greedy --quiet firefox) || return 1

        if [[ -z "$outdated" ]]; then
            echo "Firefox is already up to date."
            return 0
        fi

        echo "Firefox update available."

        # Remember whether Firefox is running
        if pgrep -x firefox >/dev/null; then
            was_running=1

            echo "Closing Firefox..."
            osascript -e 'tell application "Firefox" to quit' || return 1

            # Wait for Firefox to exit (maximum 30 seconds)
            local count=0
            while pgrep -x firefox >/dev/null; do
                sleep 1
                ((count += 1))

                if ((count >= 30)); then
                    echo "Firefox did not exit. Aborting."
                    return 1
                fi
            done
        fi

        # Upgrade Firefox
        echo "Upgrading Firefox..."
        if ! brew upgrade --cask --greedy firefox; then
            echo "Firefox upgrade failed."
            return 1
        fi

        # Restart only if previously running
        if ((was_running)); then
            echo "Restarting Firefox..."
            open -a Firefox
        fi

        echo "Firefox update complete."
    }

    ##
    function patchhomebrew()
    {
        mkbanner "patchhomebrew" '#' yellow
        xcode-select --install
        xcodebuild -checkFirstLaunchStatus \
            || /opt/local/bin/sudo xcodebuild -license accept \
            || sudo xcodebuild -license accept
        xcodebuild -runFirstLaunch -checkForNewerComponents
        chmod -R u+w "$(brew --prefix)"
        brew update
        brew upgrade -y
        brew cleanup
        brew doctor
        chmod -R u+w "$(brew --prefix)"
        if [[ -d ~/Library/Caches/Homebrew ]]
        then
            echo 'Deleting ~/Library/Caches/Homebrew'
            rm -rf ~/Library/Caches/Homebrew >/dev/null 2>&1
        fi
    }

    ##
    function patchmacvs()
    {
        mkbanner "patchmacvs" '#' yellow
        local extdir="$HOME/.vscode/extensions"
        local obsolete="$extdir/.obsolete"
        local isrunning=0

        if pgrep -x "Code" >/dev/null 2>&1
        then
            isrunning=1
        fi

        # Update extensions
        /Applications/Visual\ Studio\ Code.app/Contents/Resources/app/bin/code \
            --update-extensions || return 1

        # Gracefully quit VS Code
        osascript -e 'tell application "Visual Studio Code" to quit' || return 1

        # Wait for VS Code to exit
        while pgrep -x "Code" >/dev/null
        do
            sleep 1
        done

        # Remove obsolete extensions
        if [[ -f "$obsolete" ]]
        then
            jq -r 'to_entries[] | select(.value == true) | .key' "$obsolete" |
            while IFS= read -r ext
            do
                case "$ext" in
                    ""|.|..|*/*) continue ;;
                esac

                if [[ -d "$extdir/$ext" && ! -L "$extdir/$ext" ]]
                then
                    echo "Removing obsolete extension: $ext"
                    rm -rf -- "${extdir:?}/${ext:?}" >/dev/null 2>&1
                fi
            done
        fi

        # Restart VS Code
        [[ "$isrunning" == 1 ]] && open -a "Visual Studio Code"
    }

    ##
    function mymacprocsigs()
    {
        mkbanner "mymacprocsigs" '#' yellow
        if ! command -v osqueryi >/dev/null 2>&1
        then
            echo "FAIL: SKIPPING mymacprocsigs.  Install osquery with homebrew"
            return 1
        fi
        osqueryi --list "SELECT DISTINCT p.path FROM processes AS p JOIN signature AS s ON p.path = s.path WHERE s.signed = 0 ORDER BY p.path;"
    }

    ##
    # Startup entries that run LOOBins programs (loobins.io), shells, interpreters or
    # curl: what macOS malware uses to come back after a reboot. Looks at launchd
    # jobs (/Library/LaunchAgents, /Library/LaunchDaemons and each user's
    # LaunchAgents), cron tables and the login and logout hooks. Apple's own jobs are
    # on the sealed system volume, so they aren't listed.
    #   ALERT: the command shows a sign of misuse (a URL, piping into a shell, an
    #     inline script, base64 decoding, removing quarantine...), or its program is
    #     in a temporary or shared folder.
    #   NOTE: a job that runs one of those programs, for review; and any hook.
    # Login items added in System Settings aren't covered (sfltool dumpbtm lists them).
    function macstartupcheck()
    {
        mkbanner "macstartupcheck" '#' yellow
        mkbanner "Startup Entries Running LOOBins Programs" '.' yellow
        local tmp f prog args cmd k v alerts notes
        local -a asroot=(sudo)
        (( EUID == 0 )) && asroot=()
        if (( ${#asroot[@]} )) && ! sudo -v
        then
            echo "NOTE=\"Not running as root: other users' LaunchAgents, cron tables and hooks are skipped\""
            asroot=()
        fi
        tmp="$(mktemp -d)" || return 1

        # LOOBins leaves out the shells, interpreters and downloaders macOS malware uses most
        printf '%s\n' sh bash zsh dash ksh csh tcsh python python3 perl ruby php node \
            curl wget nc ncat openssl base64 >"$tmp/names"
        if ! curl -fsSL --max-time 120 -o "$tmp/loobins.json" https://www.loobins.io/loobins.json \
        || ! jq -er '.[].name' "$tmp/loobins.json" >>"$tmp/names" 2>/dev/null
        then
            echo "NOTE=\"LOOBins list not downloaded, so only shells, interpreters and downloaders are looked for\""
        fi

        # One "source<TAB>command" line per entry
        : >"$tmp/entries"
        # launchd: Program, or else ProgramArguments; with both, ProgramArguments[0] is
        # only the name the program sees
        while IFS= read -r f
        do
            prog="$("${asroot[@]}" plutil -extract Program raw -o - "$f" 2>/dev/null)"
            args="$("${asroot[@]}" plutil -extract ProgramArguments json -o - "$f" 2>/dev/null)"
            if [[ -n "$prog" ]]
            then
                cmd="$prog $(jq -r '.[1:] | map(tostring) | join(" ")' <<<"${args:-[]}" 2>/dev/null)"
            else
                cmd="$(jq -r 'map(tostring) | join(" ")' <<<"${args:-[]}" 2>/dev/null)"
            fi
            cmd="${cmd//[$'\t\n']/ }"
            [[ -n "${cmd// /}" ]] && printf 'launchd job %s\t%s\n' "$f" "$cmd" >>"$tmp/entries"
        done < <("${asroot[@]}" find /Library/LaunchAgents /Library/LaunchDaemons \
            /Users/*/Library/LaunchAgents /var/root/Library/LaunchAgents \
            -maxdepth 1 -name '*.plist' 2>/dev/null)
        # cron: the command follows the schedule (5 fields, or one like @reboot) and,
        # in /etc/crontab, the user
        # shellcheck disable=SC2016 # $1 is for sh -c, the rest is awk
        "${asroot[@]}" sh -c 'awk "$1" /etc/crontab /usr/lib/cron/tabs/* 2>/dev/null' sh '
            /^[ \t]*(#|$)/ || /^[ \t]*[A-Za-z_][A-Za-z0-9_]*[ \t]*=/ { next }
            {
                skip = ($1 ~ /^@/) ? 1 : 5
                if (FILENAME == "/etc/crontab") skip++
                cmd = $0
                for (i = 0; i < skip; i++) sub(/^[ \t]*[^ \t]+[ \t]+/, "", cmd)
                gsub(/\t/, " ", cmd)
                print "cron " FILENAME "\t" cmd
            }' >>"$tmp/entries"
        # Without root, at least your own crontab
        if (( EUID != 0 && ${#asroot[@]} == 0 ))
        then
            crontab -l 2>/dev/null | awk '
                /^[ \t]*(#|$)/ || /^[ \t]*[A-Za-z_][A-Za-z0-9_]*[ \t]*=/ { next }
                {
                    cmd = $0; skip = ($1 ~ /^@/) ? 1 : 5
                    for (i = 0; i < skip; i++) sub(/^[ \t]*[^ \t]+[ \t]+/, "", cmd)
                    gsub(/\t/, " ", cmd)
                    print "cron (your crontab)\t" cmd
                }' >>"$tmp/entries"
        fi
        # Login and logout hooks (deprecated, so rarely used by anything legitimate)
        for k in LoginHook LogoutHook
        do
            v="$("${asroot[@]}" defaults read /var/root/Library/Preferences/com.apple.loginwindow "$k" 2>/dev/null)"
            [[ -n "$v" ]] && printf 'Hook %s\t%s\n' "$k" "${v//[$'\t\n']/ }" >>"$tmp/entries"
        done

        # A program counts where a command starts: the first word, after ; | & ( or
        # a backquote, after -c, or after env, exec, nohup, sudo and the like. An
        # absolute path in a bin folder counts anywhere.
        awk -F'\t' -v q="'" '
            FILENAME == ARGV[1] { names[$1] = 1; next }
            {
                src = $1; cmd = $2; low = tolower(cmd)
                s = cmd; gsub(/[;|&()`]/, " ; ", s); gsub("[\"" q "$]", " ", s)
                n = split(s, w, /[ \t]+/)
                hits = ""; first = ""; pos = 1
                for (i = 1; i <= n; i++) {
                    t = w[i]
                    if (t == "") continue
                    if (first == "") first = t
                    if (t == ";") { pos = 1; continue }
                    b = t; sub(/.*\//, "", b); v = b; sub(/[0-9.]+$/, "", v)
                    if ((pos || t ~ /^\/(usr\/(local\/)?)?s?bin\/|^\/usr\/libexec\/|^\/opt\/(homebrew|local)\/bin\//) \
                        && ((b in names) || (v in names)) && index("+" hits "+", "+" b "+") == 0)
                        hits = hits (hits == "" ? "" : "+") b
                    pos = (b ~ /^(env|exec|nohup|sudo|time|xargs|nice|caffeinate)$/ || t == "-c" || (pos && t ~ /=/))
                }
                why = ""
                if (low ~ /(https?|ftps?):\/\//) why = why ", a URL"
                if (low ~ /\| *((ba|z|da|k)?sh|python[0-9.]*|perl|ruby|php|node|osascript)( |$)/) why = why ", piping into a shell or interpreter"
                if (low ~ /osascript( +-l +[a-z]+)? +-e|(python[0-9.]*|perl|ruby|php|node) +-[cer]( |$)/) why = why ", an inline script"
                if (low ~ /base64[^;|]* (-d|--decode)/) why = why ", base64 decoding"
                if (low ~ /xattr[^;|]*com\.apple\.quarantine|xattr +-c|spctl +--(master|global)-disable/) why = why ", removing quarantine or Gatekeeper"
                if (low ~ /\/dev\/tcp\/|mkfifo|(^|[ \/])(nc|ncat|netcat) [^;|]*-[a-z]*[el]/) why = why ", a reverse shell or listener"
                if (low ~ /security +(dump-keychain|find-generic-password|find-internet-password)/) why = why ", reading the keychain"
                if (low ~ /tccutil +reset|csrutil +disable/) why = why ", changing privacy or SIP protection"
                if (low ~ /dscl [^;|]*-(create|append|passwd)|sysadminctl [^;|]*-adduser|dseditgroup [^;|]*-o +edit/) why = why ", changing users or groups"
                tmpdir = "^\\/(private\\/)?(tmp|var\\/tmp|var\\/folders)\\/|^\\/users\\/shared\\/"
                if (low ~ /(^|[ =])\/(private\/)?(tmp|var\/tmp|var\/folders)\/|\/users\/shared\//) why = why ", a temporary or shared folder"
                sub(/^, /, "", why)
                if (tolower(first) ~ tmpdir)
                    print "ALERT=\"" src " runs " first " from a temporary or shared folder: " cmd "\""
                else if (hits != "" && why != "")
                    print "ALERT=\"" src " runs " hits " with " why ": " cmd "\""
                else if (hits != "")
                    print "NOTE=\"" src " runs " hits ": " cmd "\""
                else if (src ~ /^Hook /)
                    print "NOTE=\"" src " runs: " cmd "\""
            }' "$tmp/names" "$tmp/entries" >"$tmp/out"

        cat "$tmp/out"
        alerts="$(grep -c '^ALERT=' "$tmp/out")"
        notes="$(grep -c '^NOTE=' "$tmp/out")"
        rm -rf -- "$tmp" >/dev/null 2>&1
        if (( alerts ))
        then
            echo "Found $alerts startup entries with signs of misuse, and $notes to review"
        elif (( notes ))
        then
            echo "No startup entries show signs of misuse; $notes listed above to review"
        else
            echo "No startup entries run LOOBins programs, shells or interpreters"
        fi
    }

    ##
    function macmodcheck()
    {
        # Like modpkgcheck, but macOS kexts come from signed kernel collections,
        # not packages. Apple's are in the boot and system collections on the
        # sealed system volume, so they're covered while SIP and Authenticated
        # Root are on (their bundles on disk are unsigned stubs). Third-party
        # kexts can only load from the auxiliary collection, and are checked
        # with codesign. System extensions run outside the kernel, but are
        # listed for review.
        mkbanner "macmodcheck" '#' yellow
        local text id path k team found=0 thirdparty=0
        local -a ids

        if ! command -v kmutil >/dev/null 2>&1
        then
            echo "FAIL: macmodcheck needs kmutil (macOS 11 or later)"
            return 1
        fi

        text="$(csrutil status 2>/dev/null)"
        text="${text%%$'\n'*}"
        if [[ "$text" != *"status: enabled." ]]
        then
            echo "ALERT=\"SIP is not fully enabled: ${text#*status: }\""
            found=$((found+1))
        fi
        if text="$(csrutil authenticated-root status 2>/dev/null)" \
        && [[ "$text" != *"status: enabled" ]]
        then
            echo "ALERT=\"Authenticated Root is not enabled: ${text#*status: }\""
            found=$((found+1))
        fi

        # Bundle id of each kext in the auxiliary collection: the field before "(version)"
        mapfile -t ids < <(kmutil showloaded --list-only --collection aux 2>/dev/null |
            awk '{ for (i = 2; i <= NF; i++) if ($i ~ /^\(.*\)$/) { print $(i-1); break } }' |sort -u)

        for id in "${ids[@]}"
        do
            # kextfind misses kexts inside apps, but their staged copies are found
            path="$(kextfind -b "$id" 2>/dev/null |head -n1)"
            if [[ -z "$path" ]]
            then
                while IFS= read -r k
                do
                    if [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' \
                        "$k/Contents/Info.plist" 2>/dev/null)" == "$id" ]]
                    then
                        path="$k"
                        break
                    fi
                done < <(find /Library/StagedExtensions -name '*.kext' -prune 2>/dev/null)
            fi
            if [[ -z "$path" ]]
            then
                echo "ALERT=\"No bundle found for kext=$id\""
                found=$((found+1))
                continue
            fi
            thirdparty=$((thirdparty+1))
            # Not --strict, which also fails on harmless extended attributes
            if ! codesign --verify --deep "$path" >/dev/null 2>&1
            then
                echo "ALERT=\"Bad signature for kext=$id path=$path\""
                found=$((found+1))
                continue
            fi
            team="$(codesign -dv "$path" 2>&1 |awk -F= '$1 == "TeamIdentifier" { print $2 }')"
            if [[ -z "$team" || "$team" == "not set" ]]
            then
                echo "ALERT=\"Ad-hoc signed kext=$id path=$path\""
                found=$((found+1))
                continue
            fi
            echo "NOTE=\"Third-party kext=$id team=$team path=$path\""
        done

        systemextensionsctl list 2>/dev/null |awk -F'\t' '
            NF >= 6 && $3 != "teamID" {
                id = $4; sub(/ \(.*/, "", id); state = $6; gsub(/[][]/, "", state)
                printf "NOTE=\"System extension=%s team=%s state=%s\"\n", id, $3, state
            }'

        (( found > 0 )) && echo "Found $found kernel problems"
        if (( found == 0 && thirdparty == 0 ))
        then
            echo "SIP and Authenticated Root on, and no third-party kexts loaded"
        elif (( found == 0 ))
        then
            echo "SIP and Authenticated Root on, and $thirdparty third-party kexts are validly signed"
        fi
    }

    ##
    function mymacpatchall()
    {
        patchmacfirefox 2>&1 |tee /tmp/patchmacfirefox.log
        patchmac 2>&1 |tee /tmp/patchmac.log
        patchmacvs 2>&1 |tee /tmp/patchmacvs.log
        patchhomebrew 2>&1 |tee /tmp/patchhomebrew.log
        patchmacports 2>&1 |tee /tmp/patchmacports.log
        patchpkgin 2>&1 |tee /tmp/patchpkgin.log
        patchmods
        myhbrewclam 2>&1 |tee /tmp/myhbrewclam.log
        mymacprocsigs 2>&1 |tee /tmp/mymacprocsigs.log
        macstartupcheck 2>&1 |tee /tmp/macstartupcheck.log
        macmodcheck 2>&1 |tee /tmp/macmodcheck.log
    }

    ##
    function myhbrewclam()
    {
        mkbanner "myhbrewclam" '#' yellow
        if ! brew list clamav >/dev/null 2>&1
        then
            echo "FAIL: NO CLAMAV: RUN brew install -y clamav"
            return 1
        fi
        local prefix t
        local -a targets paths
        prefix="$(brew --prefix)"
        if [[ ! -s "$prefix/etc/clamav/freshclam.conf" ]]
        then
            cat >"$prefix/etc/clamav/freshclam.conf" <<EOF
DatabaseDirectory $prefix/var/lib/clamav
CVDCertsDirectory $prefix/etc/clamav/certs
UpdateLogFile     $prefix/var/log/freshclam.log
LogTime           yes
LogVerbose        yes
LogRotate         yes
DatabaseMirror    database.clamav.net
MaxAttempts       5
CompressLocalDatabase no
EOF
        fi
        nice "$prefix/bin/freshclam" --show-progress -v >/dev/null 2>&1

        targets=(
            ${VIRTUAL_ENV:+"$VIRTUAL_ENV"}
            "${HOME}"/Downloads
            "${HOME}"/Documents
            "${HOME}"/.cpan
            "${HOME}"/.local
            "${HOME}"/.npm
            "${HOME}"/.vscode
            "${HOME}"/Library/'Application Support'/Firefox/Profiles/*/extensions
        )
        for t in "${targets[@]}"
        do
            [[ -e "$t" ]] && paths+=("$t")
        done
        if (( ${#paths[@]} == 0 ))
        then
            echo "FAIL: nothing to scan"
            return 1
        fi

        rm -f "$prefix/var/log/clamscan.log" >/dev/null 2>&1

        # Show a running clock while clamscan works. It writes to /dev/tty so
        # it stays out of the log when the output is piped to tee.
        local start=$SECONDS timer_pid="" oldtrap elapsed
        if ( : >/dev/tty ) 2>/dev/null
        then
            # The 2>/dev/null hides bash's "[1] PID" job notice
            {
                while :
                do
                    elapsed=$(( SECONDS - start ))
                    printf '\r\033[Kclamscan running: %02d:%02d:%02d' \
                        $(( elapsed / 3600 )) $(( elapsed % 3600 / 60 )) $(( elapsed % 60 ))
                    sleep 1
                done >/dev/tty &
            } 2>/dev/null
            timer_pid=$!
        fi
        # Ctrl+C stops clamscan but still falls through to stop the clock
        oldtrap="$(trap -p INT)"
        trap ':' INT

        nice "$prefix/bin/clamscan" -r -i \
            --detect-pua=no \
            --fail-if-cvd-older-than=7 \
            --exclude-dir="^$HOME/Library/(CloudStorage|Mobile Documents|Caches)" \
            --max-filesize=500M --max-scansize=1000M --max-dir-recursion=30 \
            --log="$prefix/var/log/clamscan.log" \
            "${paths[@]}" >/dev/null 2>&1

        if [[ -n "$timer_pid" ]]
        then
            # The 2>/dev/null hides bash's "Terminated" job notice
            { kill "$timer_pid" && wait "$timer_pid"; } 2>/dev/null
            printf '\r\033[K' >/dev/tty
        fi
        if [[ -n "$oldtrap" ]]
        then
            eval "$oldtrap"
        else
            trap - INT
        fi
        elapsed=$(( SECONDS - start ))
        printf 'clamscan took %02d:%02d:%02d\n' \
            $(( elapsed / 3600 )) $(( elapsed % 3600 / 60 )) $(( elapsed % 60 ))
        mkbanner "CLAM SCAN LOG" '-' yellow
        cat "$prefix/var/log/clamscan.log"
    }

    ##
    function free()
    {
        local total_bytes swap
        total_bytes=$(sysctl -n hw.memsize) || return 1
        swap=$(sysctl -n vm.swapusage)

        vm_stat | awk -v total="$total_bytes" -v swap="$swap" '
        NR == 1 {
            # Use the page size vm_stat reports so it always matches its counts
            match($0, /page size of [0-9]+/)
            ps = substr($0, RSTART + 13, RLENGTH - 13)
            next
        }
        {
            split($0, kv, ":")
            val = kv[2]; gsub(/[^0-9]/, "", val)
            p[kv[1]] = val
        }
        END {
            gb = 1024 ^ 3
            free_b = p["Pages free"] * ps
            wired  = p["Pages wired down"] * ps
            comp   = p["Pages occupied by compressor"] * ps
            app    = (p["Anonymous pages"] - p["Pages purgeable"]) * ps
            cache  = (p["File-backed pages"] + p["Pages purgeable"]) * ps
            used   = app + wired + comp
            avail  = free_b + cache

            # vm.swapusage looks like: total = 2048.00M  used = 1024.00M  free = 1024.00M
            n = split(swap, s, " ")
            st = s[3] + 0; su = s[6] + 0; sf = s[9] + 0

            printf "%-6s %11s %11s %11s %11s %11s\n", "", "total", "used", "free", "cache", "available"
            printf "%-6s %10.2fG %10.2fG %10.2fG %10.2fG %10.2fG\n", "Mem:", \
                total/gb, used/gb, free_b/gb, cache/gb, avail/gb
            printf "%-6s %10.2fG %10.2fG %10.2fG\n", "Swap:", st/1024, su/1024, sf/1024
        }'
    }

    ##
    function smem()
    {
        for i in $(ps -axo pid | sort -n | grep -v PID)
        do
            /opt/local/bin/sudo footprint -p "$i" 2>/dev/null \
                | grep 'Footprint:' \
                | grep -v KB \
                | 'grep' -E ' [GM]B' \
                | cut -d':' -f1,3 \
                | cut -d'(' -f1
        done \
        | awk '{
            size = $(NF-1); unit = $NF
            mb = (unit == "GB") ? size * 1024 : size
            printf "%.2f\t%s\n", mb, $0
        }' \
        | sort -n \
        | cut -f2-
        return 0
    }
fi

##################################################
# Non-interactive shells (ssh host cmd, scp, rsync, scripts that source this file)
# only need the environment and functions above
[[ $- == *i* ]] || return

##################################################
[[ -e ~/.bash_local ]] && . ~/.bash_local

##################################################
# Only in interactive terminals, so scp, rsync and "ssh host cmd" stay silent
[[ $- == *i* && -t 1 ]] && mysysinfo

##################################################
true
