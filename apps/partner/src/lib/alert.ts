/**
 * The New job alert: two short tones and a vibration. The tones are synthesised (no sound file to download), and
 * browsers only allow audio after the partner has touched the page once, so the first tap anywhere unlocks it.
 */

let ctx: AudioContext | null = null;

function audio(): AudioContext | null {
  if (typeof window === "undefined") return null;
  const Ctor = window.AudioContext ?? (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
  if (!Ctor) return null;
  ctx ??= new Ctor();
  return ctx;
}

/** Call once on startup: the first touch resumes the audio context so later alerts can play. */
export function unlockAudioOnFirstTouch(): () => void {
  const unlock = () => {
    void audio()?.resume().catch(() => {});
    window.removeEventListener("pointerdown", unlock);
  };
  window.addEventListener("pointerdown", unlock, { passive: true });
  return () => window.removeEventListener("pointerdown", unlock);
}

function tone(ac: AudioContext, freq: number, start: number, length: number) {
  const osc = ac.createOscillator();
  const gain = ac.createGain();
  osc.type = "sine";
  osc.frequency.value = freq;
  gain.gain.setValueAtTime(0.0001, start);
  gain.gain.exponentialRampToValueAtTime(0.4, start + 0.02);
  gain.gain.exponentialRampToValueAtTime(0.0001, start + length);
  osc.connect(gain).connect(ac.destination);
  osc.start(start);
  osc.stop(start + length + 0.05);
}

export function playNewJobAlert(): void {
  try {
    navigator.vibrate?.([250, 120, 250]);
  } catch {}
  const ac = audio();
  if (!ac || ac.state !== "running") return;
  const now = ac.currentTime;
  tone(ac, 880, now, 0.18);
  tone(ac, 1175, now + 0.22, 0.25);
}
