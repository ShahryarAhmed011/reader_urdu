// Joins the simulator's recording (picture, in portrait) and the Mac's sound
// into one landscape video. Run by tool/record_demo.py.
//
//   ReaderMux <video> <sound.m4a> <sound offset seconds> <output.mp4> [start] [end] [--skip-blank]
//
// The offset is where the sound's first sample falls on the video's
// timeline: positive if the sound started after the video. [start] and [end]
// keep only that part of the video, in seconds on its timeline. With
// --skip-blank the video starts at the app's intro, the first frame after
// [start] past the test runner's screen and the app's blank launch screen.
import AVFoundation
import Foundation

@main
struct Mux {
  static func main() async throws {
    let skipBlank = CommandLine.arguments.contains("--skip-blank")
    let args = CommandLine.arguments.filter { !$0.hasPrefix("--") }
    guard (5...7).contains(args.count), let soundOffset = Double(args[3]) else {
      print("usage: ReaderMux <video> <sound.m4a> <offset seconds> <output.mp4> [start] [end]")
      exit(64)
    }
    let video = AVURLAsset(url: URL(fileURLWithPath: args[1]))
    var start = CMTime(
      seconds: args.count >= 6 ? max(0, Double(args[5]) ?? 0) : 0,
      preferredTimescale: 600)
    if skipBlank {
      start = await firstContent(of: video, after: start)
      print(String(format: "Starts at %.2f s", CMTimeGetSeconds(start)))
    }
    // On the trimmed timeline, the sound starts this much later.
    let offset = soundOffset - CMTimeGetSeconds(start)
    let sound = AVURLAsset(url: URL(fileURLWithPath: args[2]))
    let output = URL(fileURLWithPath: args[4])
    try? FileManager.default.removeItem(at: output)

    guard let videoTrack = try await video.loadTracks(withMediaType: .video).first,
      let soundTrack = try await sound.loadTracks(withMediaType: .audio).first
    else {
      print("missing a track")
      exit(1)
    }
    let fullLength = try await video.load(.duration)
    let soundLength = try await sound.load(.duration)
    let size = try await videoTrack.load(.naturalSize)
    let end =
      args.count == 7
      ? CMTimeMinimum(fullLength, CMTime(seconds: Double(args[6]) ?? .infinity, preferredTimescale: 600))
      : fullLength
    let videoLength = CMTimeSubtract(end, start)

    let mix = AVMutableComposition()
    let picture = mix.addMutableTrack(
      withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
    try picture.insertTimeRange(
      CMTimeRange(start: start, duration: videoLength), of: videoTrack, at: .zero)

    // Place the sound so each sample plays when it was heard.
    let audio = mix.addMutableTrack(
      withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
    let shift = CMTime(seconds: abs(offset), preferredTimescale: 48_000)
    let soundStart = offset < 0 ? shift : .zero
    let at = offset < 0 ? CMTime.zero : shift
    let room = CMTimeSubtract(videoLength, at)
    let available = CMTimeSubtract(soundLength, soundStart)
    let length = CMTimeMinimum(room, available)
    if CMTimeCompare(length, .zero) > 0 {
      try audio.insertTimeRange(
        CMTimeRange(start: soundStart, duration: length), of: soundTrack, at: at)
    }

    // The simulator records the phone upright; the app runs on its side.
    // Turn the picture a quarter turn anticlockwise into landscape.
    let turned = CGSize(width: size.height, height: size.width)
    let turn = CGAffineTransform(a: 0, b: -1, c: 1, d: 0, tx: 0, ty: size.width)
    let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: picture)
    layer.setTransform(turn, at: .zero)
    let instruction = AVMutableVideoCompositionInstruction()
    instruction.timeRange = CMTimeRange(start: .zero, duration: videoLength)
    instruction.layerInstructions = [layer]
    let composition = AVMutableVideoComposition()
    composition.renderSize = turned
    composition.frameDuration = CMTime(value: 1, timescale: 60)
    composition.instructions = [instruction]

    guard
      let export = AVAssetExportSession(
        asset: mix, presetName: AVAssetExportPresetHighestQuality)
    else {
      print("cannot export")
      exit(1)
    }
    export.videoComposition = composition
    // The index at the front, so players show the length straight away.
    export.shouldOptimizeForNetworkUse = true
    try await export.export(to: output, as: .mp4)
    print("Wrote \(output.path)")
  }
}

/// The first moment after [from] (within ten seconds) that shows the app's
/// intro: light grey on average. Before it come the test runner's "Test
/// starting..." screen (grey and black) and the app's blank launch screen
/// (near-white paper).
func firstContent(of asset: AVAsset, after from: CMTime) async -> CMTime {
  let frames = AVAssetImageGenerator(asset: asset)
  frames.maximumSize = CGSize(width: 320, height: 320)
  frames.requestedTimeToleranceBefore = .zero
  frames.requestedTimeToleranceAfter = .zero
  func intro(_ t: Double) async -> Bool {
    let at = CMTime(seconds: t, preferredTimescale: 600)
    guard let image = try? await frames.image(at: at).image else { return false }
    return (0.80...0.965).contains(meanBrightness(image))
  }
  let begin = CMTimeGetSeconds(from)
  var t = begin
  while t < begin + 10 {
    // Light grey that stays: the test runner's screen only passes through
    // light grey for a moment as it fades in.
    if await intro(t), await intro(t + 0.1), await intro(t + 0.2), await intro(t + 0.3) {
      return CMTime(seconds: t, preferredTimescale: 600)
    }
    t += 0.05
  }
  return from
}

/// The average brightness of [image], 0 (black) to 1 (white).
func meanBrightness(_ image: CGImage) -> Double {
  let width = image.width, height = image.height
  var pixels = [UInt8](repeating: 0, count: width * height * 4)
  guard
    let context = CGContext(
      data: &pixels, width: width, height: height, bitsPerComponent: 8,
      bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
  else { return 0 }
  context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
  var total = 0
  for i in stride(from: 0, to: pixels.count, by: 4) {
    total += Int(max(pixels[i], pixels[i + 1], pixels[i + 2]))
  }
  return Double(total) / Double(width * height) / 255
}
