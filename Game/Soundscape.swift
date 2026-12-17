import AVFoundation

// The audio session can block during activation. Keep it off the display thread.
actor Soundscape {
  private var tracks = [String: AVAudioPlayer]()
  private var configured = false
  /// Bumped by each warning, so only the latest one restores the music.
  private var duck = 0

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

  /// Loads every cue up front, so the first tap, build or crit plays without a file read.
  func preload() {
    let names = (Bundle.main.urls(forResourcesWithExtension: "wav", subdirectory: nil) ?? [])
      .map { $0.deletingPathExtension().lastPathComponent }
    for name in names { _ = player(name) }
  }

  /// Frequent combat cues vary slightly in playback speed and level so repeats don't grate.
  private static let varied: Set<String> = ["spark", "crit", "react"]
  private static let levels: [String: Float] = [
    "spark": 0.34, "react": 0.3, "crit": 0.26, "horn": 0.5, "slam": 0.55, "crack": 0.5, "rumble": 0.6,
  ]
  /// Warnings briefly lower the music so they are heard over a busy fight.
  private static let warnings: Set<String> = ["horn", "rumble", "crack", "error_002"]
  private static let music: Float = 0.26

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
    if Self.warnings.contains(name), let music = tracks["roads"], music.isPlaying {
      music.setVolume(Self.music * 0.35, fadeDuration: 0.08)
      duck += 1
      let token = duck
      Task {
        try? await Task.sleep(for: .seconds(1.4))
        self.restore(token)
      }
    }
  }

  private func restore(_ token: Int) {
    guard token == duck else { return }
    tracks["roads"]?.setVolume(Self.music, fadeDuration: 0.8)
  }

  func soundtrack(_ enabled: Bool) {
    guard enabled, !AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint else {
      tracks["roads"]?.pause()
      return
    }
    guard let music = player("roads"), !music.isPlaying else { return }
    music.numberOfLoops = -1
    music.volume = Self.music
    music.play()
  }
}
