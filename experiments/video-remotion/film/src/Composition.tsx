import { AbsoluteFill, Interactive, Sequence, Track, useVideoConfig } from "remotion";

const FONT_STACK =
  '"Microsoft YaHei", "PingFang SC", "Noto Sans CJK SC", "Noto Sans SC", sans-serif';

export const DailyObservation: React.FC = () => {
  const { fps } = useVideoConfig();

  return (
    <>
      <Track name="Backgrounds">
        <Sequence
          name="Dark blue background"
          durationInFrames={2 * fps}
          style={{ backgroundColor: "#0b1f4b" }}
        />
        <Sequence
          name="Gold background"
          from={2 * fps}
          durationInFrames={3 * fps}
          style={{ backgroundColor: "#d4a017" }}
        />
      </Track>
      <AbsoluteFill
        style={{
          justifyContent: "center",
          alignItems: "center",
          flexDirection: "column",
          gap: 32,
        }}
      >
        <Interactive.H1
          name="Title"
          style={{
            margin: 0,
            fontFamily: FONT_STACK,
            fontSize: 110,
            fontWeight: 700,
            color: "#ffffff",
            textAlign: "center",
            textShadow: "0 4px 16px rgba(0, 0, 0, 0.35)",
          }}
        >
          每日技术观察 · 第二版
        </Interactive.H1>
        <Interactive.P
          name="Caption"
          from={2 * fps}
          style={{
            margin: 0,
            fontFamily: FONT_STACK,
            fontSize: 52,
            fontWeight: 500,
            color: "#1a1a1a",
            textAlign: "center",
          }}
        >
          第三版：agent 自己渲染
        </Interactive.P>
      </AbsoluteFill>
    </>
  );
};
