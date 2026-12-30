// Every node of Web Audio, with its members and their ranges.
(async () => {
const out = {}
const c = new AudioContext(), o = new OfflineAudioContext(2, 128, 44100)
out.context = [c.state, c.sampleRate, c.currentTime, c.baseLatency, c.outputLatency, c.sinkId, c.onstatechange, c.destination + '', c.listener + '', c.audioWorklet + '', Object.keys(AudioContext.prototype), Object.keys(BaseAudioContext.prototype), Object.keys(OfflineAudioContext.prototype)]
const make = { Gain: 1, Oscillator: 1, Analyser: 1, BiquadFilter: 1, BufferSource: 1, ChannelMerger: 1, ChannelSplitter: 1, ConstantSource: 1, Convolver: 1, Delay: 1, DynamicsCompressor: 1, Panner: 1, StereoPanner: 1, WaveShaper: 1, ScriptProcessor: 1, MediaStreamDestination: 1, IIRFilter: [[1], [1]] }
const look = (n) => {
  const own = {}
  for (let p = Object.getPrototypeOf(n); p !== EventTarget.prototype && p !== Object.prototype; p = Object.getPrototypeOf(p)) for (const k of Object.keys(p)) {
    if (k in own) continue
    let v; try { v = n[k] } catch (e) { v = e.message }
    if (v instanceof AudioParam) v = 'param ' + [v.value, v.defaultValue, v.minValue, v.maxValue, v.automationRate].map(String)
    else if (typeof v === 'function') v = 'f' + v.length
    else if (v && typeof v === 'object') v = v + ''
    own[k] = v
  }
  return own
}
for (const k in make) { try { const n = Array.isArray(make[k]) ? c['create' + k](...make[k]) : c['create' + k](); out[k] = [n + '', Object.getPrototypeOf(Object.getPrototypeOf(n))[Symbol.toStringTag], look(n)] } catch (e) { out[k] = e + '' } }
out.destination = look(c.destination); out.offline_destination = look(o.destination); out.listener = look(c.listener)
out.param = Object.keys(AudioParam.prototype); out.buffer = look(c.createBuffer(2, 100, 8000)); out.wave = Object.keys(PeriodicWave.prototype)
out.lengths = Object.fromEntries(['AudioContext', 'OfflineAudioContext', 'AudioBuffer', 'GainNode', 'PeriodicWave', 'IIRFilterNode', 'AudioWorkletNode', 'MediaElementAudioSourceNode', 'MediaStreamAudioSourceNode', 'OfflineAudioCompletionEvent', 'AudioProcessingEvent', 'ScriptProcessorNode'].map((k) => [k, globalThis[k].length]))
return out
})()
