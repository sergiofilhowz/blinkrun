// Sound from native code (AAudio, and Oboe upon it): what Sound.java is to AudioTrack and AudioRecord. A loudspeaker nobody hears and a microphone in a silent room, each at its
// rate by the device's clock: the app's callback is asked for its sound in time. It stands where Android looks for libaaudio.so, and has all that that has (api 36).
#include <aaudio/AAudio.h>
#include <errno.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

struct AAudioStreamBuilderStruct {
    int rate, channels, burst, capacity, session, usage, content, preset, mode, sharing, policy, spatial, mask, device; aaudio_direction_t direction; aaudio_format_t format; _Bool private_, spatialized;
    AAudioStream_dataCallback data; void *data_with; AAudioStream_errorCallback error; void *error_with;
};
struct AAudioStreamStruct {
    struct AAudioStreamBuilderStruct is; pthread_mutex_t lock; pthread_cond_t changed; pthread_t runs; _Bool running, closing; aaudio_stream_state_t state; int size, late, player, frame;
    int64_t done, since, from;      // frames the app gave or took; when it was started, and how many the device had gone through by then
};
typedef AAudioStream S; typedef AAudioStreamBuilder B;
extern int (*kova_sound)(int player, int event, int usage, int content) __attribute__((weak));       // what Sound.java shows of it: in the shim, where every copy of this library finds it

static int64_t now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1000000000LL + t.tv_nsec; }
static int width(aaudio_format_t f) { return f == AAUDIO_FORMAT_PCM_I16 ? 2 : f == AAUDIO_FORMAT_PCM_I24_PACKED ? 3 : 4; }
/** How far the device is: what it played of what it was given, or has heard. */
static int64_t at(S *s) {
    if (s->state != AAUDIO_STREAM_STATE_STARTED) return s->from;
    int64_t t = now(), n = s->from + (int64_t)((double)(t - s->since) * s->is.rate / 1e9);
    if (s->is.direction == AAUDIO_DIRECTION_OUTPUT && n > s->done) { if (s->done != s->from) s->late++; s->from = s->done; s->since = t; return s->done; }
    return n;
}
static void until(S *s, int64_t ns) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); ns += t.tv_sec * 1000000000LL + t.tv_nsec; t.tv_sec = ns / 1000000000; t.tv_nsec = ns % 1000000000; pthread_cond_timedwait(&s->changed, &s->lock, &t); }
static void become(S *s, aaudio_stream_state_t state) { if (state != AAUDIO_STREAM_STATE_STARTED) s->from = at(s); s->state = state; s->since = now(); pthread_cond_broadcast(&s->changed); }
static void tell(S *s, int event) { if (s->is.direction == AAUDIO_DIRECTION_OUTPUT && &kova_sound && kova_sound) s->player = kova_sound(s->player, event, s->is.usage, s->is.content); }

/** Asks the app for the next of its sound, a burst at a time, as long as it goes on. */
static void *run(void *with) {
    S *s = with; pthread_setname_np(pthread_self(), "AAudio"); void *buffer = calloc(s->is.burst, s->frame); pthread_mutex_lock(&s->lock);
    while (!s->closing) {
        if (s->state != AAUDIO_STREAM_STATE_STARTED) { pthread_cond_wait(&s->changed, &s->lock); continue; }
        int64_t ahead = s->is.direction == AAUDIO_DIRECTION_OUTPUT ? s->done + s->is.burst - s->size - at(s) : s->done + s->is.burst - at(s);
        if (ahead > 0) { until(s, ahead * 1000000000LL / s->is.rate + 1000); continue; }
        pthread_mutex_unlock(&s->lock); int goes = s->is.data(s, s->is.data_with, buffer, s->is.burst); pthread_mutex_lock(&s->lock);
        s->done += s->is.burst; if (s->is.direction == AAUDIO_DIRECTION_INPUT) memset(buffer, 0, (size_t)s->is.burst * s->frame);
        if (goes != AAUDIO_CALLBACK_RESULT_CONTINUE && s->state == AAUDIO_STREAM_STATE_STARTED) { become(s, AAUDIO_STREAM_STATE_STOPPED); pthread_mutex_unlock(&s->lock); tell(s, 4); pthread_mutex_lock(&s->lock); }
    }
    pthread_mutex_unlock(&s->lock); free(buffer); return 0;
}

aaudio_result_t AAudio_createStreamBuilder(B **to) { B *b = calloc(1, sizeof *b); b->usage = AAUDIO_USAGE_MEDIA; b->content = AAUDIO_CONTENT_TYPE_MUSIC; b->preset = AAUDIO_INPUT_PRESET_VOICE_RECOGNITION; b->mode = AAUDIO_PERFORMANCE_MODE_NONE; b->sharing = AAUDIO_SHARING_MODE_SHARED; b->session = AAUDIO_SESSION_ID_NONE; b->policy = AAUDIO_ALLOW_CAPTURE_BY_ALL; b->spatial = AAUDIO_SPATIALIZATION_BEHAVIOR_AUTO; *to = b; return 0; }
aaudio_result_t AAudioStreamBuilder_delete(B *b) { free(b); return 0; }
aaudio_result_t AAudioStreamBuilder_openStream(B *b, S **to) {
    S *s = calloc(1, sizeof *s); s->is = *b; struct AAudioStreamBuilderStruct *i = &s->is;
    if (!i->rate) i->rate = 48000; if (!i->channels) i->channels = i->mask ? __builtin_popcount(i->mask) : i->direction == AAUDIO_DIRECTION_INPUT ? 1 : 2;
    if (i->format != AAUDIO_FORMAT_PCM_I16 && i->format != AAUDIO_FORMAT_PCM_I24_PACKED && i->format != AAUDIO_FORMAT_PCM_I32) { if (i->format != AAUDIO_FORMAT_UNSPECIFIED && i->format != AAUDIO_FORMAT_PCM_FLOAT) { free(s); return AAUDIO_ERROR_INVALID_FORMAT; } i->format = AAUDIO_FORMAT_PCM_FLOAT; }
    if (i->rate < 8000 || i->rate > 1000000 || i->channels < 1 || i->channels > 24) { free(s); return AAUDIO_ERROR_OUT_OF_RANGE; }
    if (!i->burst) i->burst = i->rate / 50; if (i->capacity < 2 * i->burst) i->capacity = 4 * i->burst; if (i->session == AAUDIO_SESSION_ID_ALLOCATE) i->session = 4001; i->device = i->direction == AAUDIO_DIRECTION_INPUT ? 3 : 2;
    i->mode = AAUDIO_PERFORMANCE_MODE_NONE; i->sharing = AAUDIO_SHARING_MODE_SHARED; s->frame = i->channels * width(i->format); s->size = 2 * i->burst; s->state = AAUDIO_STREAM_STATE_OPEN;
    pthread_mutex_init(&s->lock, 0); pthread_condattr_t c; pthread_condattr_init(&c); pthread_condattr_setclock(&c, CLOCK_MONOTONIC); pthread_cond_init(&s->changed, &c);
    tell(s, 0); if (i->data) s->running = !pthread_create(&s->runs, 0, run, s);
    *to = s; return 0;
}
static aaudio_result_t go(S *s, aaudio_stream_state_t state, int event) {
    pthread_mutex_lock(&s->lock); if (s->closing) { pthread_mutex_unlock(&s->lock); return AAUDIO_ERROR_INVALID_STATE; }
    _Bool was = s->state == AAUDIO_STREAM_STATE_STARTED; if (s->state != state) become(s, state); if (state == AAUDIO_STREAM_STATE_FLUSHED) s->done = s->from;
    if (s->is.direction == AAUDIO_DIRECTION_INPUT && state == AAUDIO_STREAM_STATE_STARTED && !was) s->done = s->from;
    pthread_mutex_unlock(&s->lock); if (was != (state == AAUDIO_STREAM_STATE_STARTED)) tell(s, event); return 0;
}
aaudio_result_t AAudioStream_requestStart(S *s) { return go(s, AAUDIO_STREAM_STATE_STARTED, 2); }
aaudio_result_t AAudioStream_requestPause(S *s) { return s->is.direction == AAUDIO_DIRECTION_INPUT ? AAUDIO_ERROR_UNIMPLEMENTED : go(s, AAUDIO_STREAM_STATE_PAUSED, 3); }
aaudio_result_t AAudioStream_requestStop(S *s) { return go(s, AAUDIO_STREAM_STATE_STOPPED, 4); }
aaudio_result_t AAudioStream_requestFlush(S *s) { return s->is.direction == AAUDIO_DIRECTION_INPUT ? AAUDIO_ERROR_UNIMPLEMENTED : s->state == AAUDIO_STREAM_STATE_STARTED ? AAUDIO_ERROR_INVALID_STATE : go(s, AAUDIO_STREAM_STATE_FLUSHED, 4); }
aaudio_result_t AAudioStream_release(S *s) {
    pthread_mutex_lock(&s->lock); _Bool first = !s->closing; if (first) { become(s, AAUDIO_STREAM_STATE_CLOSING); s->closing = 1; } pthread_mutex_unlock(&s->lock);
    if (first) { if (s->running) { if (pthread_equal(s->runs, pthread_self())) pthread_detach(s->runs); else pthread_join(s->runs, 0); } tell(s, 1); } return 0;
}
aaudio_result_t AAudioStream_close(S *s) { AAudioStream_release(s); pthread_cond_destroy(&s->changed); pthread_mutex_destroy(&s->lock); free(s); return 0; }
aaudio_result_t AAudioStream_waitForStateChange(S *s, aaudio_stream_state_t is, aaudio_stream_state_t *next, int64_t ns) {
    int64_t end = now() + ns; pthread_mutex_lock(&s->lock); while (s->state == is && now() < end) until(s, end - now()); aaudio_stream_state_t n = s->state; pthread_mutex_unlock(&s->lock); if (next) *next = n; return n == is && ns > 0 ? AAUDIO_ERROR_TIMEOUT : 0;
}
/** Without a callback: as many of [n] frames as there is room for, or sound, by then. */
static aaudio_result_t move(S *s, void *to, int n, int64_t ns) {
    int64_t end = now() + ns; int did = 0; _Bool out = s->is.direction == AAUDIO_DIRECTION_OUTPUT; if (s->is.data) return AAUDIO_ERROR_INVALID_STATE; pthread_mutex_lock(&s->lock);
    for (;;) {
        int64_t can = out ? s->size - (s->done - at(s)) : at(s) - s->done; if (!out && can > s->is.capacity) { s->done += can - s->is.capacity; can = s->is.capacity; s->late++; } if (can > n - did) can = n - did;
        if (can > 0) { if (out && s->state == AAUDIO_STREAM_STATE_STARTED && at(s) == s->done) { s->from = s->done; s->since = now(); } s->done += can; did += (int)can; }
        int64_t left = end - now(); if (did == n || left <= 0 || s->closing) break;
        int64_t next = s->state == AAUDIO_STREAM_STATE_STARTED ? (n - did < s->is.burst ? n - did : s->is.burst) * 1000000000LL / s->is.rate + 1000 : left; until(s, next < left ? next : left);
    }
    pthread_mutex_unlock(&s->lock); if (!out) memset(to, 0, (size_t)did * s->frame); return did;
}
aaudio_result_t AAudioStream_read(S *s, void *to, int32_t n, int64_t ns) { return s->is.direction == AAUDIO_DIRECTION_INPUT ? move(s, to, n, ns) : AAUDIO_ERROR_INVALID_STATE; }
aaudio_result_t AAudioStream_write(S *s, const void *from, int32_t n, int64_t ns) { return s->is.direction == AAUDIO_DIRECTION_OUTPUT ? move(s, 0, n, ns) : AAUDIO_ERROR_INVALID_STATE; }
static int64_t passed(S *s) { pthread_mutex_lock(&s->lock); int64_t n = at(s); pthread_mutex_unlock(&s->lock); return n; }
int64_t AAudioStream_getFramesWritten(S *s) { return s->is.direction == AAUDIO_DIRECTION_OUTPUT ? s->done : passed(s); }
int64_t AAudioStream_getFramesRead(S *s) { return s->is.direction == AAUDIO_DIRECTION_OUTPUT ? passed(s) : s->done; }
aaudio_result_t AAudioStream_getTimestamp(S *s, clockid_t c, int64_t *frame, int64_t *when) { if (s->state != AAUDIO_STREAM_STATE_STARTED) return AAUDIO_ERROR_INVALID_STATE; *frame = passed(s); struct timespec t; clock_gettime(c, &t); *when = t.tv_sec * 1000000000LL + t.tv_nsec; return 0; }
aaudio_result_t AAudioStream_setBufferSizeInFrames(S *s, int32_t n) { pthread_mutex_lock(&s->lock); s->size = n < s->is.burst ? s->is.burst : n > s->is.capacity ? s->is.capacity : n; n = s->size; pthread_mutex_unlock(&s->lock); return n; }

#define SET(name, type, field) void AAudioStreamBuilder_##name(B *b, type v) { b->field = v; }
SET(setSampleRate, int32_t, rate) SET(setChannelCount, int32_t, channels) SET(setSamplesPerFrame, int32_t, channels) SET(setFormat, aaudio_format_t, format) SET(setDirection, aaudio_direction_t, direction) SET(setBufferCapacityInFrames, int32_t, capacity)
SET(setFramesPerDataCallback, int32_t, burst) SET(setUsage, aaudio_usage_t, usage) SET(setContentType, aaudio_content_type_t, content) SET(setInputPreset, aaudio_input_preset_t, preset) SET(setSessionId, aaudio_session_id_t, session) SET(setPerformanceMode, aaudio_performance_mode_t, mode)
SET(setSharingMode, aaudio_sharing_mode_t, sharing) SET(setAllowedCapturePolicy, aaudio_allowed_capture_policy_t, policy) SET(setSpatializationBehavior, aaudio_spatialization_behavior_t, spatial) SET(setIsContentSpatialized, _Bool, spatialized) SET(setPrivacySensitive, _Bool, private_)
SET(setChannelMask, aaudio_channel_mask_t, mask) SET(setDeviceId, int32_t, device)
void AAudioStreamBuilder_setDataCallback(B *b, AAudioStream_dataCallback f, void *with) { b->data = f; b->data_with = with; }
void AAudioStreamBuilder_setErrorCallback(B *b, AAudioStream_errorCallback f, void *with) { b->error = f; b->error_with = with; }
void AAudioStreamBuilder_setPresentationEndCallback(B *b, void *f, void *with) { (void)b; (void)f; (void)with; }
void AAudioStreamBuilder_setPackageName(B *b, const char *name) { (void)b; (void)name; }
void AAudioStreamBuilder_setAttributionTag(B *b, const char *tag) { (void)b; (void)tag; }
aaudio_result_t AAudioStreamBuilder_addTag(B *b, const char *tag) { (void)b; (void)tag; return 0; }
void AAudioStreamBuilder_clearTags(B *b) { (void)b; }

#define GET(name, type, field) type AAudioStream_##name(S *s) { return s->field; }
GET(getSampleRate, int32_t, is.rate) GET(getHardwareSampleRate, int32_t, is.rate) GET(getChannelCount, int32_t, is.channels) GET(getSamplesPerFrame, int32_t, is.channels) GET(getHardwareChannelCount, int32_t, is.channels) GET(getFormat, aaudio_format_t, is.format)
GET(getHardwareFormat, aaudio_format_t, is.format) GET(getDirection, aaudio_direction_t, is.direction) GET(getBufferCapacityInFrames, int32_t, is.capacity) GET(getBufferSizeInFrames, int32_t, size) GET(getFramesPerBurst, int32_t, is.burst) GET(getFramesPerDataCallback, int32_t, is.burst)
GET(getUsage, aaudio_usage_t, is.usage) GET(getContentType, aaudio_content_type_t, is.content) GET(getInputPreset, aaudio_input_preset_t, is.preset) GET(getSessionId, aaudio_session_id_t, is.session) GET(getPerformanceMode, aaudio_performance_mode_t, is.mode)
GET(getSharingMode, aaudio_sharing_mode_t, is.sharing) GET(getAllowedCapturePolicy, aaudio_allowed_capture_policy_t, is.policy) GET(getSpatializationBehavior, aaudio_spatialization_behavior_t, is.spatial) GET(isContentSpatialized, _Bool, is.spatialized) GET(isPrivacySensitive, _Bool, is.private_)
GET(getChannelMask, aaudio_channel_mask_t, is.mask) GET(getDeviceId, int32_t, is.device) GET(getState, aaudio_stream_state_t, state) GET(getXRunCount, int32_t, late)
aaudio_result_t AAudioStream_getDeviceIds(S *s, int32_t *ids, int32_t *n) { if (*n < 1) { *n = 1; return AAUDIO_ERROR_OUT_OF_RANGE; } ids[0] = s->is.device; *n = 1; return 0; }
_Bool AAudioStream_isMMapUsed(S *s) { (void)s; return 0; }
int AAudio_getMMapPolicy(void) { return 1; } int AAudio_getPlatformMMapPolicy(int d, int e) { (void)d; (void)e; return 1; } int AAudio_getPlatformMMapExclusivePolicy(int d, int e) { (void)d; (void)e; return 1; } int AAudio_setMMapPolicy(int p) { (void)p; return 0; }      // never
int AAudioStream_setOffloadDelayPadding(S *s, int d, int p) { (void)s; (void)d; (void)p; return AAUDIO_ERROR_UNIMPLEMENTED; } int AAudioStream_getOffloadDelay(S *s) { (void)s; return AAUDIO_ERROR_UNIMPLEMENTED; } int AAudioStream_getOffloadPadding(S *s) { (void)s; return AAUDIO_ERROR_UNIMPLEMENTED; }
int AAudioStream_setOffloadEndOfStream(S *s) { (void)s; return AAUDIO_ERROR_UNIMPLEMENTED; } int AAudioStream_obtainTags(S *s, char **to) { (void)s; *to = 0; return 0; } void AAudioStream_destroyTags(S *s, char *tags) { (void)s; (void)tags; }

const char *AAudio_convertResultToText(aaudio_result_t r) {
    static const struct { int is; const char *name; } all[] = {
#define IS(x) {x, #x}
        IS(AAUDIO_OK), IS(AAUDIO_ERROR_DISCONNECTED), IS(AAUDIO_ERROR_ILLEGAL_ARGUMENT), IS(AAUDIO_ERROR_INTERNAL), IS(AAUDIO_ERROR_INVALID_STATE), IS(AAUDIO_ERROR_INVALID_HANDLE), IS(AAUDIO_ERROR_UNIMPLEMENTED), IS(AAUDIO_ERROR_UNAVAILABLE), IS(AAUDIO_ERROR_NO_FREE_HANDLES),
        IS(AAUDIO_ERROR_NO_MEMORY), IS(AAUDIO_ERROR_NULL), IS(AAUDIO_ERROR_TIMEOUT), IS(AAUDIO_ERROR_WOULD_BLOCK), IS(AAUDIO_ERROR_INVALID_FORMAT), IS(AAUDIO_ERROR_OUT_OF_RANGE), IS(AAUDIO_ERROR_NO_SERVICE), IS(AAUDIO_ERROR_INVALID_RATE)
    };
    for (unsigned i = 0; i < sizeof all / sizeof *all; i++) if (all[i].is == r) return all[i].name; return "Unrecognized AAudio error.";
}
const char *AAudio_convertStreamStateToText(aaudio_stream_state_t s) {
    static const char *const all[] = {"UNINITIALIZED", "UNKNOWN", "OPEN", "STARTING", "STARTED", "PAUSING", "PAUSED", "FLUSHING", "FLUSHED", "STOPPING", "STOPPED", "CLOSING", "CLOSED", "DISCONNECTED"}; static __thread char text[48];
    if (s < 0 || s >= (int)(sizeof all / sizeof *all)) return "Unrecognized AAudio state."; snprintf(text, sizeof text, "AAUDIO_STREAM_STATE_%s", all[s]); return text;
}
