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
    tracks[name] = result
    return result
  }

  func play(_ name: String) {
    guard let sound = player(name) else { return }
    sound.currentTime = 0
    sound.volume = name == "spark" ? 0.34 : name == "react" ? 0.3 : 0.48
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
