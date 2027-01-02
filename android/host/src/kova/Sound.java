package kova;

import android.media.*;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.IBinder;
import java.lang.ref.WeakReference;
import java.lang.reflect.Constructor;
import java.nio.ByteBuffer;
import java.util.*;

/**
 * Sound as time: a microphone in a silent room and a loudspeaker nobody hears, each at its rate by the device's clock. What a
 * native method of the framework would do is done by the method of the same name in [Record], [Track] and [System_], which gets the
 * object first.
 */
final class Sound {
    static final int SPEAKER = 2, MICROPHONE = 3;
    private static int ids = 8, ports = 100;
    private static synchronized int id() { return ids += 8; }
    private static synchronized int port() { return ports++; }
    private static long now() { return System.nanoTime(); }
    private static int width(int format) { return format == AudioFormat.ENCODING_PCM_8BIT ? 1 : format == AudioFormat.ENCODING_PCM_FLOAT || format == AudioFormat.ENCODING_PCM_32BIT ? 4 : format == AudioFormat.ENCODING_PCM_24BIT_PACKED ? 3 : 2; }
    private static Handler timer;
    private static synchronized Handler timer() { if (timer == null) { HandlerThread t = new HandlerThread("kova-sound"); t.start(); timer = new Handler(t.getLooper()); } return timer; }

    // The microphone
    private static final class Mic {
        WeakReference<?> owner; int rate, frame, format, channels, capacity, session, source, port = port(); boolean on; long began, read; Object client;
        synchronized long ready() { long n = on ? (now() - began) * rate / 1_000_000_000L - read : 0; if (n > capacity) { read += n - capacity; n = capacity; } return n; }
        synchronized int take(int frames, boolean waits) {
            int got = 0;
            while (on && got < frames) {
                long n = Math.min(ready(), frames - got); got += n; read += n;
                if (got == frames || !waits) break;
                long until = began + (read + Math.min(frames - got, capacity)) * 1_000_000_000L / rate - now();
                try { wait(Math.max(1, (until + 999_999) / 1_000_000)); } catch (InterruptedException e) { Thread.currentThread().interrupt(); break; }
            }
            return got;
        }
        AudioRecordingConfiguration as() {
            AudioFormat f = new AudioFormat.Builder().setSampleRate(rate).setEncoding(format).setChannelMask(channels == 2 ? AudioFormat.CHANNEL_IN_STEREO : AudioFormat.CHANNEL_IN_MONO).build();
            return new AudioRecordingConfiguration(android.os.Process.myUid(), session, source, f, f, 0, Packages.all.keySet().iterator().next(), port, false, source, new android.media.audiofx.AudioEffect.Descriptor[0], new android.media.audiofx.AudioEffect.Descriptor[0]);
        }
    }
    private static final Map<Object, Mic> mics = Collections.synchronizedMap(new WeakHashMap<>());
    private static final List<Mic> recording = new ArrayList<>(); private static final List<IRecordingConfigDispatcher> recordingWatchers = new ArrayList<>();
    private static List<AudioRecordingConfiguration> recordings() { synchronized (recording) { List<AudioRecordingConfiguration> l = new ArrayList<>(); for (Mic m : recording) l.add(m.as()); return l; } }
    private static void recordingChanged() {
        List<AudioRecordingConfiguration> l = recordings(); List<IRecordingConfigDispatcher> w; synchronized (recordingWatchers) { w = new ArrayList<>(recordingWatchers); }
        timer().post(() -> { for (IRecordingConfigDispatcher d : w) try { d.dispatchRecordingConfigChange(l); } catch (Exception e) { } });
    }

    static final class Record {
        static int native_setup(Object self, Object owner, Object attributes, int[] rate, int mask, int index, int format, int bytes, int[] session, android.os.Parcel from, long other, int history, int flags) {
            Mic m = new Mic(); m.owner = (WeakReference<?>) owner; m.rate = rate[0] == 0 ? (rate[0] = 48_000) : rate[0]; m.format = format; m.channels = Math.max(1, Integer.bitCount(index != 0 ? index : mask)); m.frame = m.channels * width(format); m.capacity = Math.max(bytes / m.frame, 1);
            if (session[0] <= 0) session[0] = id(); m.session = session[0]; m.source = ((AudioAttributes) attributes).getCapturePreset(); mics.put(self, m); return 0;
        }
        static int native_start(Object self, int event, int session) { Mic m = mics.get(self); synchronized (m) { if (m.on) return 0; m.on = true; m.began = now(); m.read = 0; } synchronized (recording) { recording.add(m); } recordingChanged(); return 0; }
        static void native_stop(Object self) { Mic m = mics.get(self); if (m == null) return; synchronized (m) { if (!m.on) return; m.on = false; m.notifyAll(); } synchronized (recording) { recording.remove(m); } recordingChanged(); }
        static void native_release(Object self) { native_stop(self); mics.remove(self); }
        static void native_finalize(Object self) { native_release(self); }
        static int native_read_in_short_array(Object self, short[] to, int at, int size, boolean waits) { Mic m = mics.get(self); if (m == null) return -3; int n = m.take(size / m.channels, waits) * m.channels; Arrays.fill(to, at, at + n, (short) 0); return n; }
        static int native_read_in_byte_array(Object self, byte[] to, int at, int size, boolean waits) { Mic m = mics.get(self); if (m == null) return -3; int n = m.take(size / m.frame, waits) * m.frame; Arrays.fill(to, at, at + n, (byte) 0); return n; }
        static int native_read_in_float_array(Object self, float[] to, int at, int size, boolean waits) { Mic m = mics.get(self); if (m == null) return -3; int n = m.take(size / m.channels, waits) * m.channels; Arrays.fill(to, at, at + n, 0f); return n; }
        static int native_read_in_direct_buffer(Object self, Object to, int size, boolean waits) { Mic m = mics.get(self); if (m == null) return -3; int n = m.take(size / m.frame, waits) * m.frame; ByteBuffer b = ((ByteBuffer) to).duplicate(); for (int i = 0; i < n; i++) b.put(i, (byte) 0); return n; }
        static int native_get_buffer_size_in_frames(Object self) { return mics.get(self).capacity; }
        static int native_get_min_buff_size(Object self, int rate, int channels, int format) { return least(rate) * channels * width(format); }
        static int native_get_timestamp(Object self, AudioTimestamp to, int base) { Mic m = mics.get(self); synchronized (m) { if (!m.on) return -38; to.nanoTime = now(); to.framePosition = (to.nanoTime - m.began) * m.rate / 1_000_000_000L; return 0; } }
        static int[] native_getRoutedDeviceIds(Object self) { return new int[] {MICROPHONE}; }
        static int native_getPortId(Object self) { Mic m = mics.get(self); return m == null ? 0 : m.port; }
        static boolean native_setInputDevice(Object self, int device) { return true; }
    }
    /** Effects: none, and who asks hears so. The emulator has an equalizer and its like, but no echo canceller either. */
    static final class Effect {
        static Object[] native_query_effects(Object self) { return new android.media.audiofx.AudioEffect.Descriptor[0]; }
        static Object[] native_query_pre_processing(Object self, int session) { return new android.media.audiofx.AudioEffect.Descriptor[0]; }
        static int native_setup(Object self, Object owner, String type, String uuid, int priority, int session, int deviceType, String address, int[] id, Object[] descriptor, android.os.Parcel from, boolean probe) { return android.media.audiofx.AudioEffect.ERROR_BAD_VALUE; }
    }
    static final class Look { static int native_setup(Object self, Object owner, int session, int[] id, android.os.Parcel from) { return android.media.audiofx.Visualizer.ERROR_INVALID_OPERATION; } }
    private static int least(int rate) { return Math.max(rate * 64 / 1000 / 2, 1); }      // 32 ms, as an emulator's

    // The loudspeaker
    private static final class Out {
        WeakReference<?> owner; int rate, original, frame, capacity, size, session, port = port(), marker, period, underruns; boolean on, stopping; long written, base, began; PlaybackParams params = new PlaybackParams().allowDefaults().setSpeed(1f).setPitch(1f);
        float speed() { return params.getSpeed(); }
        /** Frames that have gone out; what was not written in time isn't made up for. */
        synchronized long at() {
            if (!on) return base;
            long t = now(), n = base + (long) ((t - began) * (double) rate * speed() / 1e9);
            if (n >= written) { if (!stopping && n > written && written > 0 && base != written) underruns++; base = written; began = t; return written; }
            return n;
        }
        synchronized void hold() { base = at(); began = now(); }
        final Runnable mark = () -> { AudioTrack t = (AudioTrack) owner.get(); int m; synchronized (this) { m = marker; if (t == null || m <= 0 || at() < m) { if (on && m > 0 && written >= m) again(); return; } marker = 0; } event(t, 3); };
        final Runnable beat = () -> { AudioTrack t = (AudioTrack) owner.get(); if (t == null || !on || period <= 0) return; event(t, 4); again(); };
        synchronized void again() {
            timer().removeCallbacks(mark); timer().removeCallbacks(beat); if (!on) return; long n = at();
            if (marker > 0 && written >= marker) timer().postDelayed(mark, Math.max(0, (long) Math.ceil((marker - n) * 1000.0 / rate / speed())));
            if (period > 0) timer().postDelayed(beat, (long) Math.ceil((period - n % period) * 1000.0 / rate / speed()));
        }
        private static void event(AudioTrack t, int what) { try { POST.invoke(null, new WeakReference<>(t), what, 0, 0, null); } catch (ReflectiveOperationException e) { throw new RuntimeException(e); } }
        synchronized int put(int frames, boolean waits) {
            int put = 0;
            while (put < frames) {
                long n = Math.min(size - (written - at()), frames - put); if (n > 0) { if (on && at() == written) { base = written; began = now(); } put += n; written += n; again(); }
                if (put == frames || !waits || !on) break;
                long ms = (long) Math.ceil(Math.min(frames - put, size) * 1000.0 / rate / speed()); try { wait(Math.max(1, ms)); } catch (InterruptedException e) { Thread.currentThread().interrupt(); break; }
            }
            return put;
        }
    }
    private static final java.lang.reflect.Method POST;
    static { try { POST = AudioTrack.class.getDeclaredMethod("postEventFromNative", Object.class, int.class, int.class, int.class, Object.class); POST.setAccessible(true); } catch (NoSuchMethodException e) { throw new Error(e); } }
    private static final Map<Object, Out> outs = Collections.synchronizedMap(new WeakHashMap<>());

    static final class Track {
        static int native_setup(Object self, Object owner, Object attributes, int[] rate, int mask, int index, int format, int bytes, int mode, int[] session, android.os.Parcel from, long other, boolean offload, int encapsulation, Object tuner, String name) {
            Out o = new Out(); o.owner = (WeakReference<?>) owner; o.rate = o.original = rate[0] == 0 ? (rate[0] = 48_000) : rate[0]; o.frame = Math.max(1, Integer.bitCount(index != 0 ? index : mask)) * width(format); o.capacity = o.size = Math.max(bytes / o.frame, 1);
            if (session[0] <= 0) session[0] = id(); o.session = session[0]; outs.put(self, o); return 0;
        }
        static void native_start(Object self) { Out o = outs.get(self); synchronized (o) { if (o.on && !o.stopping) return; if (o.stopping) { o.written = o.base = 0; } o.stopping = false; o.on = true; o.began = now(); o.again(); } }
        static void native_pause(Object self) { Out o = outs.get(self); synchronized (o) { if (!o.on || o.stopping) return; o.hold(); o.on = false; o.notifyAll(); o.again(); } }
        static void native_stop(Object self) { Out o = outs.get(self); if (o == null) return; synchronized (o) { if (o.stopping) return; if (!o.on) { o.written = o.base = 0; return; } o.stopping = true; o.notifyAll(); } }
        static void native_flush(Object self) { Out o = outs.get(self); synchronized (o) { if (o.on && !o.stopping) return; o.written = o.base = 0; o.on = false; o.stopping = false; o.notifyAll(); } }
        static void native_release(Object self) { Out o = outs.remove(self); if (o != null) synchronized (o) { o.on = false; o.notifyAll(); o.again(); } }
        static void native_finalize(Object self) { native_release(self); }
        private static int put(Object self, int units, int width, boolean waits) { Out o = outs.get(self); return o == null ? -3 : o.put(units * width / o.frame, waits) * o.frame / width; }
        static int native_write_byte(Object self, byte[] b, int at, int size, int format, boolean waits) { return put(self, size, 1, waits); }
        static int native_write_short(Object self, short[] b, int at, int size, int format, boolean waits) { return put(self, size, 2, waits); }
        static int native_write_float(Object self, float[] b, int at, int size, int format, boolean waits) { return put(self, size, 4, waits); }
        static int native_write_native_bytes(Object self, ByteBuffer b, int at, int size, int format, boolean waits) { return put(self, size, 1, waits); }
        static int native_get_buffer_size_frames(Object self) { return outs.get(self).size; }
        static int native_set_buffer_size_frames(Object self, int n) { Out o = outs.get(self); return o.size = Math.max(1, Math.min(n, o.capacity)); }
        static int native_get_buffer_capacity_frames(Object self) { return outs.get(self).capacity; }
        static int native_set_playback_rate(Object self, int rate) { Out o = outs.get(self); synchronized (o) { o.hold(); o.rate = rate; o.again(); } return 0; }
        static int native_get_playback_rate(Object self) { return outs.get(self).rate; }
        static void native_set_playback_params(Object self, PlaybackParams p) { Out o = outs.get(self); synchronized (o) { o.hold(); o.params = p.allowDefaults(); o.again(); } }
        static PlaybackParams native_get_playback_params(Object self) { return outs.get(self).params; }
        static int native_set_marker_pos(Object self, int n) { Out o = outs.get(self); synchronized (o) { o.marker = n; o.again(); } return 0; }
        static int native_get_marker_pos(Object self) { return outs.get(self).marker; }
        static int native_set_pos_update_period(Object self, int n) { Out o = outs.get(self); synchronized (o) { o.period = n; o.again(); } return 0; }
        static int native_get_pos_update_period(Object self) { return outs.get(self).period; }
        static int native_get_position(Object self) { Out o = outs.get(self); synchronized (o) { return o.stopping ? 0 : (int) o.at(); } }
        static int native_get_latency(Object self) { return 40; }
        static int native_get_underrun_count(Object self) { return outs.get(self).underruns; }
        static int native_get_timestamp(Object self, long[] to) { Out o = outs.get(self); synchronized (o) { if (!o.on || o.at() == 0) return -38; to[0] = o.at(); to[1] = now(); return 0; } }
        static int native_get_output_sample_rate(Object self, int stream) { return 48_000; }
        static int native_get_min_buff_size(Object self, int rate, int channels, int format) { return rate * 183 / 2000 * channels * width(format); }
        static int[] native_getRoutedDeviceIds(Object self) { return new int[] {SPEAKER}; }
        static int native_getPortId(Object self) { return outs.get(self).port; }
        static int native_getStartThresholdInFrames(Object self) { return outs.get(self).size; }
        static int native_setStartThresholdInFrames(Object self, int n) { return n; }
        static boolean native_setOutputDevice(Object self, int device) { return true; }
    }

    static final class System_ {
        static int newAudioSessionId(Object self) { return id(); }
        static int getPrimaryOutputSamplingRate(Object self) { return 48_000; }
        static int getPrimaryOutputFrameCount(Object self) { return 960; }
        static boolean isStreamActive(Object self, int stream, int past) { synchronized (players) { for (AudioPlaybackConfiguration p : players.values()) if (p.isActive() && p.getAudioAttributes().getVolumeControlStream() == stream) return true; } return false; }
        static int listAudioPorts(Object self, ArrayList<AudioPort> to, int[] generation) {
            try {
                Class<?> handle = Class.forName("android.media.AudioHandle"); Constructor<?> h = handle.getDeclaredConstructor(int.class); h.setAccessible(true);
                for (Constructor<?> c : AudioDevicePort.class.getDeclaredConstructors()) if (c.getParameterCount() >= 9) {
                    c.setAccessible(true); Class<?>[] t = c.getParameterTypes();
                    for (int[] d : new int[][] {{SPEAKER, AudioSystem.DEVICE_OUT_SPEAKER}, {MICROPHONE, AudioSystem.DEVICE_IN_BUILTIN_MIC}}) {
                        Object[] v = new Object[t.length]; int ints = 0;
                        for (int i = 0; i < t.length; i++) v[i] = t[i] == handle ? h.newInstance(d[0]) : t[i] == String.class ? (i == 1 ? android.os.Build.MODEL : "") : t[i] == List.class ? new ArrayList<Object>() : t[i] == int.class ? (Object) (ints++ == 0 ? d[1] : 0)
                            : t[i] == boolean.class ? (Object) false : t[i].isArray() ? java.lang.reflect.Array.newInstance(t[i].getComponentType(), 0) : null;
                        to.add((AudioPort) c.newInstance(v));
                    }
                    break;
                }
                return 0;     // the generation stays 0, as that of the patches
            } catch (ReflectiveOperationException e) { android.util.Log.w("kova", "no audio devices", e); return -1; }
        }
    }

    // Who may be heard, and who is
    private static final class Focus { String client; int gain, lost; IAudioFocusDispatcher to; }
    private static final ArrayList<Focus> focus = new ArrayList<>();
    private static void tell(Focus f, int change) { if (f.to != null) timer().post(() -> { try { f.to.dispatchAudioFocusChange(change, f.client); } catch (Exception e) { } }); }
    private static final Map<Integer, AudioPlaybackConfiguration> players = new TreeMap<>(); private static final List<IPlaybackConfigDispatcher> playerWatchers = new ArrayList<>(); private static int player = 1;
    private static List<AudioPlaybackConfiguration> playing() { synchronized (players) { List<AudioPlaybackConfiguration> l = new ArrayList<>(); for (AudioPlaybackConfiguration p : players.values()) if (p.isActive()) l.add(p); return l; } }
    private static void playersChanged() { List<AudioPlaybackConfiguration> l = playing(); List<IPlaybackConfigDispatcher> w; synchronized (playerWatchers) { w = new ArrayList<>(playerWatchers); } timer().post(() -> { for (IPlaybackConfigDispatcher d : w) try { d.dispatchPlaybackConfigChange(l, false); } catch (Exception e) { } }); }
    private static int track(PlayerBase.PlayerIdCard card) { synchronized (players) { int n = player++; players.put(n, new AudioPlaybackConfiguration(card, n, android.os.Process.myUid(), android.os.Process.myPid())); return n; } }
    private static void event(int n, int state, int[] devices) { AudioPlaybackConfiguration p; synchronized (players) { p = players.get(n); } if (p != null && p.handleStateEvent(state, devices)) playersChanged(); }
    private static void release(int n) { AudioPlaybackConfiguration p; synchronized (players) { p = players.remove(n); } if (p != null && p.isActive()) playersChanged(); }
    /** A stream of native code (shim/aaudio.c), [event] being 0 for a new one, 1 for one that goes, else its state. */
    static int stream(int n, int event, int usage, int content) throws ReflectiveOperationException {
        if (event == 1) release(n); else if (event > 1) event(n, event, new int[] {SPEAKER}); if (event != 0) return n;
        Constructor<?> c = PlayerBase.PlayerIdCard.class.getDeclaredConstructor(int.class, AudioAttributes.class, IPlayer.class, int.class); c.setAccessible(true);
        return track((PlayerBase.PlayerIdCard) c.newInstance(AudioPlaybackConfiguration.PLAYER_TYPE_AAUDIO, new AudioAttributes.Builder().setUsage(usage).setContentType(content).build(), new IPlayer.Default(), 0));
    }
    private static final Map<Integer, Integer> volumes = new HashMap<>();
    private static int most(int stream) { return stream == AudioManager.STREAM_MUSIC ? 15 : stream == AudioManager.STREAM_VOICE_CALL ? 5 : 7; }
    private static int volume(int stream) { synchronized (volumes) { return volumes.getOrDefault(stream, stream == AudioManager.STREAM_MUSIC ? 5 : 4); } }
    private static void volume(int stream, int to) { int was = volume(stream), is = Math.max(0, Math.min(most(stream), to)); if (was == is) return; synchronized (volumes) { volumes.put(stream, is); }
        Automation.later(() -> Messages.broadcast(new android.content.Intent("android.media.VOLUME_CHANGED_ACTION").putExtra("android.media.EXTRA_VOLUME_STREAM_TYPE", stream).putExtra("android.media.EXTRA_VOLUME_STREAM_VALUE", is).putExtra("android.media.EXTRA_PREV_VOLUME_STREAM_VALUE", was))); }

    static Fake service() {
        return new Fake(IAudioService.class)
            .on("requestAudioFocus", a -> {
                Focus f = new Focus(); f.gain = (Integer) a[1]; f.to = (IAudioFocusDispatcher) a[3]; f.client = (String) a[4];
                synchronized (focus) {
                    focus.removeIf(x -> x.client.equals(f.client));
                    int loss = f.gain == AudioManager.AUDIOFOCUS_GAIN ? AudioManager.AUDIOFOCUS_LOSS : f.gain == AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK ? AudioManager.AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK : AudioManager.AUDIOFOCUS_LOSS_TRANSIENT;
                    for (Focus x : focus) if (x.lost == 0 || loss == AudioManager.AUDIOFOCUS_LOSS) { x.lost = loss; tell(x, loss); }
                    if (loss == AudioManager.AUDIOFOCUS_LOSS) focus.clear(); focus.add(f);
                }
                return AudioManager.AUDIOFOCUS_REQUEST_GRANTED;
            })
            .on("abandonAudioFocus", a -> {
                String c = (String) a[1];
                synchronized (focus) { boolean top = !focus.isEmpty() && focus.get(focus.size() - 1).client.equals(c); focus.removeIf(x -> x.client.equals(c)); if (top && !focus.isEmpty()) { Focus x = focus.get(focus.size() - 1); if (x.lost != 0) { x.lost = 0; tell(x, AudioManager.AUDIOFOCUS_GAIN); } } }
                return AudioManager.AUDIOFOCUS_REQUEST_GRANTED;
            })
            .on("registerRecordingCallback", a -> { synchronized (recordingWatchers) { recordingWatchers.add((IRecordingConfigDispatcher) a[0]); } return null; })
            .on("unregisterRecordingCallback", a -> { synchronized (recordingWatchers) { recordingWatchers.removeIf(d -> d.asBinder() == ((IRecordingConfigDispatcher) a[0]).asBinder()); } return null; })
            .on("getActiveRecordingConfigurations", a -> recordings())
            .on("trackPlayer", a -> track((PlayerBase.PlayerIdCard) a[0]))
            .on("playerEvent", a -> { event((Integer) a[0], (Integer) a[1], a[2] instanceof int[] ? (int[]) a[2] : new int[] {SPEAKER}); return null; })
            .on("playerAttributes", a -> { AudioPlaybackConfiguration p; synchronized (players) { p = players.get((Integer) a[0]); } if (p != null && p.handleAudioAttributesEvent((AudioAttributes) a[1])) playersChanged(); return null; })
            .on("releasePlayer", a -> { release((Integer) a[0]); return null; })
            .on("registerPlaybackCallback", a -> { synchronized (playerWatchers) { playerWatchers.add((IPlaybackConfigDispatcher) a[0]); } return null; })
            .on("unregisterPlaybackCallback", a -> { synchronized (playerWatchers) { playerWatchers.removeIf(d -> d.asBinder() == ((IPlaybackConfigDispatcher) a[0]).asBinder()); } return null; })
            .on("getActivePlaybackConfigurations", a -> playing())
            .on("getStreamVolume", a -> volume((Integer) a[0])).on("getStreamMaxVolume", a -> most((Integer) a[0])).on("getStreamMinVolume", a -> 0).on("isStreamMute", a -> volume((Integer) a[0]) == 0)
            .on("setStreamVolume", a -> { volume((Integer) a[0], (Integer) a[1]); return null; }).on("setStreamVolumeWithAttribution", a -> { volume((Integer) a[0], (Integer) a[1]); return null; })
            .on("adjustStreamVolume", a -> { volume((Integer) a[0], volume((Integer) a[0]) + (Integer) a[1]); return null; }).on("adjustStreamVolumeWithAttribution", a -> { volume((Integer) a[0], volume((Integer) a[0]) + (Integer) a[1]); return null; });
    }
}
