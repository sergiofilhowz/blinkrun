// Both ends of `CompressionStream`, `DecompressionStream`, `TextDecoderStream` and `TextEncoderStream`. What they do to a chunk is in
// src/data_codecs.kova.

const { createTransform } = library("streams_transform.js");
const { codecStep, codecEnd, codecCheck } = internals;

// `codec` is the object of the page: it lives for as long as one of its ends.
function ends(codec) {
  const give = (chunks, enqueue) => {
    for (let i = 0; i < chunks.length; i++) enqueue(chunks[i]);
  };
  return createTransform(
    (chunk, enqueue) => {
      give(codecStep(codec, chunk), enqueue);
      codecCheck(codec);
    },
    (enqueue) => give(codecEnd(codec), enqueue),
  );
}

return { ends };
