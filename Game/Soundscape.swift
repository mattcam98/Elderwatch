import AVFoundation

// The audio session can block during activation. Keep it off the display thread.
actor Soundscape {
  private var tracks = [String: AVAudioPlayer]()
  private var configured = false

  private func player(_ name: String) -> AVAudioPlayer? {
    if let cached = tracks[name] { return cached }
    if !configured {
      try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
      configured = true
    }
    guard
      let url = Bundle.main.url(forResource: name, withExtension: name == "roads" ? "m4a" : "wav"),
      let result = try? AVAudioPlayer(contentsOf: url)
    else { return nil }
    // Rate must be enabled before the player prepares.
    if Self.varied.contains(name) { result.enableRate = true }
    result.prepareToPlay()
    tracks[name] = result
    return result
  }

  /// Frequent combat cues vary slightly in playback speed and level so repeats don't grate.
  private static let varied: Set<String> = ["spark", "crit", "react"]
  private static let levels: [String: Float] = [
    "spark": 0.34, "react": 0.3, "crit": 0.26, "horn": 0.5, "slam": 0.55,
  ]

  func play(_ name: String) {
    if name == "spark", tracks["crit"]?.isPlaying == true { return }
    if name == "crit", tracks["slam"]?.isPlaying == true { return }
    guard let sound = player(name) else { return }
    sound.currentTime = 0
    let level = Self.levels[name] ?? 0.48
    if Self.varied.contains(name) {
      sound.rate = .random(in: 0.96...1.04)
      sound.volume = level * .random(in: 0.85...1)
    } else {
      sound.volume = level
    }
    sound.play()
  }

  func soundtrack(_ enabled: Bool) {
    guard enabled, !AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint else {
      tracks["roads"]?.pause()
      return
    }
    guard let music = player("roads"), !music.isPlaying else { return }
    music.numberOfLoops = -1
    music.volume = 0.26
    music.play()
  }
}
