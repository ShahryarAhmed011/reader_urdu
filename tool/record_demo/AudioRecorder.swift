// Records the Mac's sound into an .m4a until it is told to stop (SIGINT or
// SIGTERM). tool/record_demo.py runs it as a small app of its own, so macOS
// asks once for permission to record for this app, not for the terminal.
//
//   ReaderAudioRecorder <output.m4a> <status file>
//
// The status file gets one line per event: "capturing", "first-sample
// <unix time of the first sound sample>", "done", "permission-needed" or
// "error <details>".
import AVFoundation
import CoreGraphics
import Foundation
import ScreenCaptureKit

final class Recorder: NSObject, SCStreamOutput, SCStreamDelegate, @unchecked Sendable {
  let output: URL
  let status: URL
  let queue = DispatchQueue(label: "sound")
  var stream: SCStream?
  var writer: AVAssetWriter?
  var input: AVAssetWriterInput?
  var started = false

  init(output: URL, status: URL) {
    self.output = output
    self.status = status
  }

  func log(_ text: String) {
    let line = Data((text + "\n").utf8)
    if let file = try? FileHandle(forWritingTo: status) {
      file.seekToEndOfFile()
      file.write(line)
      try? file.close()
    } else {
      try? line.write(to: status)
    }
  }

  func start() async throws {
    let content = try await SCShareableContent.excludingDesktopWindows(
      false, onScreenWindowsOnly: true)
    guard let display = content.displays.first else {
      throw NSError(domain: "ReaderAudioRecorder", code: 1)
    }
    // Every app's sound, from the whole display.
    let filter = SCContentFilter(
      display: display, excludingApplications: [], exceptingWindows: [])
    let config = SCStreamConfiguration()
    config.capturesAudio = true
    config.sampleRate = 48_000
    config.channelCount = 2
    config.excludesCurrentProcessAudio = true
    // Sound only: the picture is as small and as rare as it can be.
    config.width = 2
    config.height = 2
    config.minimumFrameInterval = CMTime(value: 1, timescale: 1)

    try? FileManager.default.removeItem(at: output)
    let writer = try AVAssetWriter(outputURL: output, fileType: .m4a)
    let input = AVAssetWriterInput(
      mediaType: .audio,
      outputSettings: [
        AVFormatIDKey: kAudioFormatMPEG4AAC,
        AVSampleRateKey: 48_000,
        AVNumberOfChannelsKey: 2,
        AVEncoderBitRateKey: 192_000,
      ])
    input.expectsMediaDataInRealTime = true
    writer.add(input)
    self.writer = writer
    self.input = input

    let stream = SCStream(filter: filter, configuration: config, delegate: self)
    try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: queue)
    try stream.addStreamOutput(self, type: .audio, sampleHandlerQueue: queue)
    self.stream = stream
    try await stream.startCapture()
    log("capturing")
  }

  func stream(
    _ stream: SCStream, didOutputSampleBuffer buffer: CMSampleBuffer,
    of type: SCStreamOutputType
  ) {
    guard type == .audio, buffer.isValid, let writer, let input else { return }
    if !started {
      started = true
      writer.startWriting()
      writer.startSession(atSourceTime: buffer.presentationTimeStamp)
      // When this sample was heard, on the wall clock, for lining the sound
      // up with the simulator's video.
      let now = CMClockGetTime(CMClockGetHostTimeClock())
      let age = CMTimeGetSeconds(CMTimeSubtract(now, buffer.presentationTimeStamp))
      log(String(format: "first-sample %.4f", Date().timeIntervalSince1970 - age))
    }
    if input.isReadyForMoreMediaData {
      input.append(buffer)
    }
  }

  func stream(_ stream: SCStream, didStopWithError error: Error) {
    log("error \(error)")
    exit(3)
  }

  func stop() async {
    try? await stream?.stopCapture()
    await withCheckedContinuation { done in queue.async { done.resume() } }
    guard let writer, let input, started else {
      log("done no-sound")
      return
    }
    input.markAsFinished()
    await writer.finishWriting()
    log(writer.status == .completed ? "done" : "error \(String(describing: writer.error))")
  }
}

@main
struct Main {
  static func main() async {
    let args = CommandLine.arguments
    guard args.count == 3 else {
      print("usage: ReaderAudioRecorder <output.m4a> <status file>")
      exit(64)
    }
    let recorder = Recorder(
      output: URL(fileURLWithPath: args[1]), status: URL(fileURLWithPath: args[2]))
    if !CGPreflightScreenCaptureAccess() {
      recorder.log("permission-needed")
      CGRequestScreenCaptureAccess()
      exit(2)
    }
    do {
      try await recorder.start()
    } catch {
      recorder.log("error \(error)")
      exit(1)
    }
    signal(SIGINT, SIG_IGN)
    signal(SIGTERM, SIG_IGN)
    var sources: [DispatchSourceSignal] = []
    for number in [SIGINT, SIGTERM] {
      let source = DispatchSource.makeSignalSource(signal: number, queue: .main)
      source.setEventHandler {
        Task {
          await recorder.stop()
          exit(0)
        }
      }
      source.resume()
      sources.append(source)
    }
    while true {
      try? await Task.sleep(nanoseconds: 1_000_000_000)
      _ = sources.count
    }
  }
}
