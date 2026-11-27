# framecap

Capture keyframes from local videos and describe them with a vision model. Windows and macOS.

## Install

Download `framecap-0.1.0-win64.zip` from the Releases page and run `framecap.exe setup`. Source code is not published yet.

## Usage

```sh
framecap scan talk.mp4 --every 10s --out frames/
framecap describe frames/ --model local
```

## Performance

Fast on most machines. In our tests it handled long videos well.

## Limits

- Needs about 9 GB of VRAM for the local model.
- Describing frames is slow on CPU (several seconds per frame).
- No subtitle or speech support; it only looks at pictures.

## License

Proprietary, free for personal use. Project started 5 days ago.
