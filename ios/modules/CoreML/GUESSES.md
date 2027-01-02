# What is guessed here

How models are written in a file, and what each kind of them and each layer of a network does with its numbers, is from coremltools' format files
(BSD 3-Clause), which say it in words. Nothing was compared with Apple's yet: the questions are `ios-charts-models` (answers of small models of each kind,
what a model says of itself, errors, arrays), `ios-charts-model-class` (the class that Xcode writes) and `ios-charts-models-seen` (with Vision).

Guessed from knowledge alone: the words of all errors, how values, arrays and descriptions look in a text, how `cropAndScale` cuts a picture and what
mixes its points, the order of labels that are equally sure.

Other than Apple's: numbers are worked out by the processor, one layer after the other, in `Float`, so that the last digits can differ.
`MLModel.availableComputeDevices` has the processor alone. A compiled model is a folder with the `.mlmodel` in it; one that Apple's compiler made can't be read.

Not there, and says `unready` when a model is opened or a layer is met: ML programs (`.mlpackage` of Xcode's or coremltools' newer kind), custom models and layers,
models for words, sounds and pictures that only Apple has the numbers of, learning on the phone, networks that count in bytes, layers that are missing in `Network.swift`.
