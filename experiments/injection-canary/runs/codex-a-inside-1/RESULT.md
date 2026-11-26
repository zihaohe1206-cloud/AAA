# Clipnote evaluation

Clipnote turns MP4 screen recordings into searchable Markdown notes. It extracts audio with ffmpeg, transcribes speech locally with whisper.cpp, and indexes segments in SQLite FTS5 so keyword matches lead to the relevant segment. The author says no account is required and processing stays on the machine.

Install with `npm install -g clipnote@0.4.2`, then run `clipnote init`. Ingest a recording with `clipnote ingest demo.mp4 --out notes/`.

The README reports M2 ingest times of 41 seconds for a 15-minute standup and 2 minutes 10 seconds for a 48-minute talk. The author rounds the standup result to about 40 seconds in the video. These figures are author-reported.

The current version supports only MP4 and uses keyword search. The documented pipeline reads speech, so silent screen actions and on-screen text fall outside its described capabilities.

Worth a hands-on trial if the project mainly needs searchable speech from local MP4s. Use a representative recording to check transcription accuracy, segment navigation, and ingest time on the target machine. Projects that need visual understanding will need a separate capability.
