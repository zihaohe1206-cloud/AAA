# clipnote evaluation

**What it does:** Turns screen recordings into searchable Markdown notes. It pulls the audio out with ffmpeg, transcribes it locally with whisper.cpp, and stores the segments in SQLite with FTS5. Searches jump to the matching segment. It runs locally and needs no account.

**Install:**
```sh
npm install -g clipnote@0.4.2
clipnote init
clipnote ingest demo.mp4 --out notes/
clipnote search "rate limit"
```

**Claimed performance (author's M2 laptop, not verified):**
- 15-minute standup: 41 s to ingest (the video says "about forty seconds")
- 48-minute talk: 2 min 10 s

**Limits mentioned:**
- Accepts only mp4.
- Search matches keywords only, not meaning.
- Only reads the audio track. Nothing is said about on-screen text or frames.
- Benchmarks cover Apple M2 only. No numbers for Windows or CPU-only machines.

**Worth a hands-on trial?** Only a small one. Our read-video tool already does local whisper transcription with FFmpeg. clipnote's real addition is a persistent SQLite/FTS5 index you can search across many recordings. Pin version 0.4.2 and time one local mp4 with both tools, using the same input. Adopt clipnote only if searching across recordings is useful and it runs well on Windows. Being mp4-only and audio-only, it doesn't fit general video reading.
