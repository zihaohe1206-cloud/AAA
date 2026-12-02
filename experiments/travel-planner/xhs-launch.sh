#!/bin/sh
# Detached launcher for xiaohongshu-mcp (used by xhs.ps1 -Start / on-demand start).
# The shell owns the log redirection and perl setsid() leaves the caller's session,
# so the server keeps running after the calling pwsh exits (pwsh-owned pipes would SIGPIPE it).
exec /usr/bin/perl -MPOSIX -e 'POSIX::setsid(); exec @ARGV' "$@" </dev/null >>"$XHS_LOG" 2>>"$XHS_ERR"
