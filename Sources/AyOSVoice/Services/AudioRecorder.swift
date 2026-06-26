@preconcurrency import AVFoundation

final class AudioRecorder {
    enum RecorderError: Error {
        case missingInputFormat
        case cannotCreateTargetFormat
        case cannotCreateConverter
    }

    private let engine = AVAudioEngine()
    private let sampleLock = NSLock()
    private var samples: [Float] = []
    private var converter: AVAudioConverter?
    private var targetFormat: AVAudioFormat?
    private var isRecording = false

    func startRecording() throws {
        guard !isRecording else {
            return
        }

        samples = []
        let inputNode = engine.inputNode
        let inputFormat = inputNode.outputFormat(forBus: 0)
        guard inputFormat.sampleRate > 0, inputFormat.channelCount > 0 else {
            throw RecorderError.missingInputFormat
        }
        guard let targetFormat = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: 16_000,
            channels: 1,
            interleaved: false
        ) else {
            throw RecorderError.cannotCreateTargetFormat
        }
        guard let converter = AVAudioConverter(from: inputFormat, to: targetFormat) else {
            throw RecorderError.cannotCreateConverter
        }

        self.converter = converter
        self.targetFormat = targetFormat

        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1_024, format: inputFormat) { [weak self] buffer, _ in
            self?.appendConvertedSamples(from: buffer)
        }

        engine.prepare()
        try engine.start()
        isRecording = true
    }

    @discardableResult
    func stopRecording() -> [Float] {
        guard isRecording else {
            return []
        }

        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        converter = nil
        targetFormat = nil
        isRecording = false

        sampleLock.lock()
        let recordedSamples = samples
        samples = []
        sampleLock.unlock()
        return recordedSamples
    }

    private func appendConvertedSamples(from buffer: AVAudioPCMBuffer) {
        guard let converter, let targetFormat else {
            return
        }

        let ratio = targetFormat.sampleRate / buffer.format.sampleRate
        let outputCapacity = AVAudioFrameCount(Double(buffer.frameLength) * ratio) + 1
        guard let outputBuffer = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: outputCapacity) else {
            return
        }

        let inputState = ConverterInputState()
        var conversionError: NSError?
        converter.convert(to: outputBuffer, error: &conversionError) { _, outStatus in
            if inputState.didProvideInput {
                outStatus.pointee = .noDataNow
                return nil
            }

            inputState.didProvideInput = true
            outStatus.pointee = .haveData
            return buffer
        }

        guard conversionError == nil,
              let channelData = outputBuffer.floatChannelData?.pointee,
              outputBuffer.frameLength > 0
        else {
            return
        }

        let convertedSamples = Array(UnsafeBufferPointer(start: channelData, count: Int(outputBuffer.frameLength)))
        sampleLock.lock()
        samples.append(contentsOf: convertedSamples)
        sampleLock.unlock()
    }
}

private final class ConverterInputState: @unchecked Sendable {
    var didProvideInput = false
}
