// Cuts the recording to the store formats and lays the soundtrack under it.
//
// Usage: swift tool/trailer_edit.swift raw.mov sound.wav out-dir
import AVFoundation
import CoreImage

let args = CommandLine.arguments
let video = URL(fileURLWithPath: args[1])
let sound = URL(fileURLWithPath: args[2])
let outDir = URL(fileURLWithPath: args[3])
let context = CIContext()
let fps: Int32 = 30

func check(_ ok: Bool, _ message: String) {
  if !ok { fatalError(message) }
}

/// True for the flat magenta card the demo shows before it starts.
func isSlate(_ image: CIImage) -> Bool {
  var pixel = [UInt8](repeating: 0, count: 4)
  let average = image.applyingFilter(
    "CIAreaAverage", parameters: [kCIInputExtentKey: CIVector(cgRect: image.extent)])
  context.render(
    average, toBitmap: &pixel, rowBytes: 4,
    bounds: CGRect(x: 0, y: 0, width: 1, height: 1), format: .RGBA8,
    colorSpace: CGColorSpaceCreateDeviceRGB())
  return pixel[0] > 200 && pixel[1] < 60 && pixel[2] > 200
}

/// Scales [image] to cover [size] and crops the overflow evenly.
func fill(_ image: CIImage, _ size: CGSize) -> CIImage {
  let scale = max(size.width / image.extent.width, size.height / image.extent.height)
  let scaled = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
  let x = (scaled.extent.width - size.width) / 2
  let y = (scaled.extent.height - size.height) / 2
  return scaled.transformed(by: CGAffineTransform(translationX: -x, y: -y))
    .cropped(to: CGRect(origin: .zero, size: size))
}

/// The portrait game centred over a blurred copy of itself.
func widescreen(_ image: CIImage, _ size: CGSize) -> CIImage {
  let back = fill(image, size).clampedToExtent()
    .applyingGaussianBlur(sigma: 40)
    .applyingFilter("CIColorControls", parameters: [kCIInputBrightnessKey: -0.12])
    .cropped(to: CGRect(origin: .zero, size: size))
  let scale = size.height / image.extent.height
  let front = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
  let x = ((size.width - front.extent.width) / 2).rounded()
  return front.transformed(by: CGAffineTransform(translationX: x, y: 0))
    .composited(over: back)
}

func export(_ name: String, _ size: CGSize, _ compose: (CIImage, CGSize) -> CIImage) async throws {
  let out = outDir.appendingPathComponent(name)
  try? FileManager.default.removeItem(at: out)

  let source = AVURLAsset(url: video)
  let videoReader = try AVAssetReader(asset: source)
  let frames = AVAssetReaderTrackOutput(
    track: try await source.loadTracks(withMediaType: .video)[0],
    outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
  videoReader.add(frames)

  let audio = AVURLAsset(url: sound)
  let length = try await audio.load(.duration)
  let audioReader = try AVAssetReader(asset: audio)
  let samples = AVAssetReaderTrackOutput(
    track: try await audio.loadTracks(withMediaType: .audio)[0],
    outputSettings: [AVFormatIDKey: kAudioFormatLinearPCM])
  audioReader.add(samples)

  let writer = try AVAssetWriter(outputURL: out, fileType: .mp4)
  writer.shouldOptimizeForNetworkUse = true
  let videoIn = AVAssetWriterInput(
    mediaType: .video,
    outputSettings: [
      AVVideoCodecKey: AVVideoCodecType.h264,
      AVVideoWidthKey: size.width,
      AVVideoHeightKey: size.height,
      AVVideoCompressionPropertiesKey: [
        AVVideoAverageBitRateKey: 11_000_000,
        AVVideoProfileLevelKey: AVVideoProfileLevelH264High40,
        AVVideoExpectedSourceFrameRateKey: fps,
      ],
    ])
  let adaptor = AVAssetWriterInputPixelBufferAdaptor(
    assetWriterInput: videoIn,
    sourcePixelBufferAttributes: [
      kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
      kCVPixelBufferWidthKey as String: size.width,
      kCVPixelBufferHeightKey as String: size.height,
    ])
  let audioIn = AVAssetWriterInput(
    mediaType: .audio,
    outputSettings: [
      AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44100,
      AVNumberOfChannelsKey: 2, AVEncoderBitRateKey: 256_000,
    ])
  writer.add(videoIn)
  writer.add(audioIn)
  check(videoReader.startReading() && audioReader.startReading(), "cannot read")
  check(writer.startWriting(), "cannot write: \(String(describing: writer.error))")
  writer.startSession(atSourceTime: .zero)

  let group = DispatchGroup()
  group.enter()
  audioIn.requestMediaDataWhenReady(on: DispatchQueue(label: "audio")) {
    while audioIn.isReadyForMoreMediaData {
      if let buffer = samples.copyNextSampleBuffer() {
        audioIn.append(buffer)
      } else {
        audioIn.markAsFinished()
        group.leave()
        return
      }
    }
  }

  // The recording has an uneven frame rate, so for each output frame take the
  // last source frame shown by then, counting from where the slate ends.
  var current: CIImage?
  var next = frames.copyNextSampleBuffer()
  var start: CMTime?
  var seenSlate = false
  while start == nil, let buffer = next {
    if let pixels = CMSampleBufferGetImageBuffer(buffer) {
      if isSlate(CIImage(cvPixelBuffer: pixels)) {
        seenSlate = true
      } else if seenSlate {
        start = CMSampleBufferGetPresentationTimeStamp(buffer)
        break
      }
    }
    next = frames.copyNextSampleBuffer()
  }
  check(start != nil, "no slate in the recording")

  let total = Int(length.seconds * Double(fps))
  var held: CMSampleBuffer?
  for index in 0..<total {
    let time = CMTime(value: CMTimeValue(index), timescale: fps)
    while let buffer = next,
      CMSampleBufferGetPresentationTimeStamp(buffer) <= start! + time
    {
      if let pixels = CMSampleBufferGetImageBuffer(buffer) {
        held = buffer
        current = CIImage(cvPixelBuffer: pixels)
      }
      next = frames.copyNextSampleBuffer()
    }
    while !videoIn.isReadyForMoreMediaData { try await Task.sleep(nanoseconds: 2_000_000) }
    var target: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &target)
    context.render(compose(current!, size), to: target!)
    check(adaptor.append(target!, withPresentationTime: time), "append failed")
  }
  _ = held
  videoIn.markAsFinished()
  await withCheckedContinuation { done in group.notify(queue: .global()) { done.resume() } }
  await writer.finishWriting()
  check(writer.status == .completed, "failed: \(String(describing: writer.error))")
  print("\(name): \(total) frames, \(length.seconds)s")
}

try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
try await export("app-store-iphone-886x1920.mp4", CGSize(width: 886, height: 1920), fill)
try await export("play-store-youtube-1920x1080.mp4", CGSize(width: 1920, height: 1080), widescreen)
