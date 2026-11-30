#!/usr/bin/env bash
# Usage: dosubtitles.sh <video> ["prompt"]
#        dosubtitles.sh --retime <video>
# The optional prompt names people, places and jargon in the video so whisper
# spells them right, e.g. "Star Trek: Picard. Riker, Romulan, Starfleet."
# --retime fixes the timing of an existing <video>.ai.srt (see retime_srt)
# without transcribing again; the old file is kept as .ai.srt.orig.
# Models (in ~/.local/share/whisper-models):
#   curl -LO https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-large-v3.bin
#   (or ggml-large-v3-turbo.bin: several times faster, less accurate; used if large-v3 is absent)
#   curl -LO https://huggingface.co/ggml-org/whisper-vad/resolve/main/ggml-silero-v6.2.0.bin

set -x

renice -n 20 $$

export IFS=$'\n'

retime=0
if [[ "$1" == --retime ]]
then
    retime=1
    shift
fi
myvid="$1"
prompt="$2"
models=~/.local/share/whisper-models
# Most accurate first. turbo keeps large-v3's audio encoder but cuts its text
# decoder from 32 layers to 4: several times faster, more errors on hard audio
for model in "$models/ggml-large-v3.bin" "$models/ggml-large-v3-turbo.bin"
do
    [[ -f "$model" ]] && break
done
# Voice activity detection skips music and silence, where large models invent words
vad="$models/ggml-silero-v6.2.0.bin"
# Strip the extension only; a pattern match could hit ".mkv" earlier in the path
mybase="${myvid%.*}"
tmpbase="/Volumes/shared/tmp/dosubtitles.$$"
tmpwav="$tmpbase.wav"

# whisper.cpp's VAD cuts the silence and music out, joins the speech with
# 0.1s of silence between, and maps whisper's times back by stretching that
# 0.1s over the whole gap. A line whisper starts a few hundredths of a second
# early (or where the previous line ended, as it often does) lands anywhere in
# the gap: after a minute of music, up to a minute before it's said. Its end
# can likewise run on into the gap.
# This gets the speech regions (whisper-vad-speech-segments uses the same
# model and defaults as whisper-cli --vad) and moves a start that falls in a
# gap, or in the last half second of speech before a gap of 1s or more when
# the line runs past it (but not in that speech's first 0.25s: a one-word
# line such as "Woman?" really starts there), to 0.25s before the next
# speech. An end that falls in a gap is cut to 1s after the speech before it
# (the same rule as starts, mirrored).
# -ml cuts whisper's lines wherever 84 characters falls, leaving pieces such
# as "make the" or "had to." on screen for a fraction of a second. A piece of
# under 20 characters joins the line it runs into: the one before if it ends
# a sentence, otherwise the one after (no more than 0.5s away either way, in
# whisper's times and in the fixed ones, so a reply after a pause stays apart).
# Then a line shorter than 1s runs to the end of its speech (at most 5s), and
# no line runs past the next one's start. Lines are numbered afresh.
# Usage: retime_srt <wav> <in.srt> <out.srt>
function retime_srt()
{
    local wav="$1" in="$2" out="$3" segs="$tmpbase.vad"
    whisper-vad-speech-segments -np -t 8 -vm "$vad" -f "$wav" > "$segs" 2>/dev/null
    if ! grep -q '^Speech segment' "$segs"
    then
        echo "WARNING: no speech regions from whisper-vad-speech-segments; timing not fixed"
        cp "$in" "$out"
        rm -f "$segs"
        return 1
    fi
    # RS= before the .srt: one record per subtitle (number, times, text lines)
    if ! awk -v lead=0.25 -v tail=0.5 -v longgap=1.0 -v linger=1.0 -v piece=20 -v near=0.5 '
        function secs(x,  a) { split(x, a, /[:,]/); return a[1] * 3600 + a[2] * 60 + a[3] + a[4] / 1000 }
        function stamp(x,  ms) {
            ms = int(x * 1000 + 0.5)
            return sprintf("%02d:%02d:%02d,%03d", int(ms / 3600000), int(ms / 60000) % 60, int(ms / 1000) % 60, ms % 1000)
        }
        # Speech regions, in centiseconds: "Speech segment 0: start = 346.00, end = 531.00"
        FNR == NR {
            if ($0 ~ /^Speech segment/) { split($0, g, /[=,]/); n++; A[n] = g[2] / 100; B[n] = g[4] / 100 }
            next
        }
        # Split here: macOS awk applies a command-line FS only from the second record
        { nl = split($0, L, "\n") }
        L[2] ~ / --> / {
            split(L[2], tt, / --> /)
            s = secs(tt[1]); e = secs(tt[2]); s0 = s; e0 = e
            t = L[3]
            for (f = 4; f <= nl; f++) t = t " " L[f]
            sub(/^ +/, "", t); sub(/ +$/, "", t)
            # i: the first region ending after the start
            for (i = 1; i <= n && B[i] <= s; i++) ;
            if (i <= n && s < A[i]) {
                if (A[i] - lead > s) s = A[i] - lead
            } else if (i < n && B[i] - s < tail && s - A[i] >= lead && A[i + 1] - B[i] >= longgap && e > A[i + 1]) {
                i++
                if (A[i] - lead > s) s = A[i] - lead
            }
            # k: the last region starting before the end
            for (k = n; k >= 1 && A[k] >= e; k--) ;
            if (k >= 1 && e > B[k] + linger) {
                e = B[k] + linger
            } else if (k > 1 && e - A[k] < tail && B[k] - e >= lead && A[k] - B[k - 1] >= longgap && s < B[k - 1]) {
                e = B[k - 1] + linger
            }
            c++; S[c] = s; E[c] = e; T[c] = t; I[c] = i; S0[c] = s0; E0[c] = e0
        }
        END {
            # Join short pieces: OS/OE/OT/OI are the lines written
            m = 0; carry = ""
            for (j = 1; j <= c; j++) {
                t = T[j]; s = S[j]; i = I[j]
                if (carry != "") { t = carry " " t; s = cs; i = ci; carry = "" }
                short = length(T[j]) < piece
                if (short && T[j] ~ /[.?!]$/ && m && S[j] - OE[m] < near && S0[j] - E0[j - 1] < near) {
                    OT[m] = OT[m] " " t
                    if (E[j] > OE[m]) OE[m] = E[j]
                    continue
                }
                if (short && T[j] !~ /[.?!]$/ && j < c && S[j + 1] - E[j] < near && S0[j + 1] - E0[j] < near) {
                    carry = t; cs = s; ci = i
                    continue
                }
                m++; OS[m] = s; OE[m] = E[j]; OT[m] = t; OI[m] = i
            }
            for (j = 1; j <= m; j++) {
                s = OS[j]; i = OI[j]
                if (OE[j] < s + 1) {
                    OE[j] = (i <= n && B[i] < s + 5) ? B[i] + lead : s + 5
                    if (OE[j] < s + 1) OE[j] = s + 1
                }
            }
            # Not past the next line: two at once crowd the screen. Unless
            # both start together, which leaves this one no time at all
            for (j = 1; j < m; j++) if (OE[j] > OS[j + 1] && OS[j + 1] >= OS[j] + 0.2) OE[j] = OS[j + 1]
            for (j = 1; j <= m; j++) printf "%d\n%s --> %s\n%s\n\n", j, stamp(OS[j]), stamp(OE[j]), OT[j]
        }
    ' "$segs" RS= "$in" > "$out" || [[ ! -s "$out" ]]
    then
        echo "WARNING: couldn't fix the timing; keeping whisper's"
        cp "$in" "$out"
        rm -f "$segs"
        return 1
    fi
    rm -f "$segs"
}

# -map 0:a:0: the first audio track, not one ffmpeg ranks higher such as commentary
# 5.1/7.1: dialogue lives in the center channel; a full downmix buries it under music
function extract_audio()
{
    local channels af=()
    channels=$(ffprobe -v error -select_streams a:0 -show_entries stream=channels -of csv=p=0 "$myvid")
    (( channels >= 6 )) && af=(-af "pan=mono|c0=FC")
    ffmpeg -i "$myvid" -map 0:a:0 -vn "${af[@]}" -f wav -ar 16000 -ac 1 -c:a pcm_s16le "$tmpwav"
}

if (( retime ))
then
    if [[ ! -f "${mybase}.ai.srt" ]] || [[ ! -f "$vad" ]]
    then
        echo "FAIL: --retime needs ${mybase}.ai.srt and $vad"
        exit 1
    fi
    # Always from whisper's own output: the .orig, once there is one. whisper
    # starts each text line with a space, and re-timed ones don't, so a file
    # this script made after the fix is left alone.
    if [[ ! -f "${mybase}.ai.srt.orig" ]]
    then
        if ! grep -q '^ ' "${mybase}.ai.srt"
        then
            echo "Already re-timed: ${mybase}.ai.srt"
            exit 0
        fi
        cp "${mybase}.ai.srt" "${mybase}.ai.srt.orig"
    fi
    extract_audio
    retime_srt "$tmpwav" "${mybase}.ai.srt.orig" "$tmpbase.srt" && mv "$tmpbase.srt" "${mybase}.ai.srt"
    rm -f "$tmpwav" "$tmpbase.srt"
    exit 0
fi


# skip if the video already has subtitles, or if a .srt file already exists
#count=$(ffprobe -v error -select_streams s -show_entries stream=index -of csv=p=0 "$myvid" | wc -l | tr -d ' ')
#if [[ $count != 0 ]] \
#|| [[ -f "${mybase}.srt" ]]
#then
#    echo "Already has subtitles: $myvid"
#    exit 0
#fi

if [[ -f "${mybase}.ai.srt" ]]
then
    echo "Already has subtitles: $myvid"
    exit 0
fi

if [[ ! -f "$model" ]]
then
    echo "FAIL: $model not found; see the download commands at the top of $0"
    exit 1
fi

# Leave beam search at its default 5: -bs 8 -bo 8 with --vad starts a line where
# the previous speech ended instead of where it begins, showing it seconds early
opts=(-m "$model" -l en -t 8)
[[ -f "$vad" ]] && opts+=(--vad -vm "$vad")
# Each 30s window is normally primed with the previous window's text, so one bad
# line can repeat for the rest of the file. -mc caps that context in tokens; 0
# drops it, but also drops the prompt. With a prompt, repeat it in every window
# and size -mc to about the prompt alone (English runs 3-4 characters a token).
if [[ -n "$prompt" ]]
then
    opts+=(--prompt "$prompt" --carry-initial-prompt -mc $(( ${#prompt} / 3 + 2 )))
else
    opts+=(-mc 0)
fi
# Lines of at most 84 characters (two 42-character rows), split between words.
# Whisper can otherwise make one subtitle of half a minute of dialogue, shown
# all at once from its first word.
opts+=(-ml 84 -sow)

extract_audio
if ! whisper-cli "${opts[@]}" -f "$tmpwav" -osrt -of "$tmpbase" || [[ ! -s "$tmpbase.srt" ]]
then
    # No .ai.srt, so the next run tries again
    echo "FAIL: whisper-cli made no subtitles for $myvid"
    rm -f "$tmpwav" "$tmpbase.srt"
    exit 1
fi
if [[ -f "$vad" ]]
then
    retime_srt "$tmpwav" "$tmpbase.srt" "${mybase}.ai.srt"
else
    mv "$tmpbase.srt" "${mybase}.ai.srt"
fi

rm -f "$tmpwav" "$tmpbase.srt"
