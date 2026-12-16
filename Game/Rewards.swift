import SwiftUI

extension Color {
  static let rare = Color(red: 0.38, green: 0.66, blue: 1)
  static let legend = Color(red: 1, green: 0.58, blue: 0.18)
}
extension Rarity {
  var colour: Color { [Color.rare, Color.epic, Color.legend][rawValue] }
  var cue: String { ["rare", "epic", "legendary"][rawValue] }
}

/// Renown toward the next level, as a bar with the level badge.
struct LevelTrack: View {
  let profile: Profile
  var body: some View {
    let level = profile.level
    let floor = Level.thresholds[level - 1]
    let ceiling = level < Level.cap ? Level.thresholds[level] : floor
    let share = level < Level.cap ? Double(profile.renown - floor) / Double(ceiling - floor) : 1
    return VStack(alignment: .leading, spacing: 6) {
      HStack {
        Text("Level \(level)").font(.system(size: 22, weight: .bold, design: .serif))
          .foregroundStyle(Color.gold)
        if level == Level.cap { Text("Elder of the Watch").font(.caption.bold()).foregroundStyle(Color.legend) }
        Spacer()
        Text(level < Level.cap ? "\(profile.renown) / \(ceiling) renown" : "\(profile.renown) renown")
          .font(.caption.monospacedDigit()).foregroundStyle(Color.mist)
      }
      Bar(share: share)
      if level < Level.cap {
        Text("Next • " + Level.unlocks(level + 1).joined(separator: " • "))
          .font(.footnote).foregroundStyle(Color.paper)
      }
    }
    .accessibilityElement(children: .combine)
  }
}

struct Bar: View {
  let share: Double
  var body: some View {
    GeometryReader { g in
      ZStack(alignment: .leading) {
        Capsule().fill(Color.ink)
        Capsule()
          .fill(LinearGradient(colors: [.brass, .gold, .paper], startPoint: .leading, endPoint: .trailing))
          .frame(width: max(8, g.size.width * min(1, max(0, share))))
      }
    }
    .frame(height: 10)
    .accessibilityHidden(true)
    .overlay(Capsule().stroke(Color.brass.opacity(0.7)))
  }
}

/// The end-of-watch haul. Renown fills first, then each find reveals with its rarity's light and cue.
struct HaulView: View {
  @ObservedObject var game: Game
  let haul: Haul
  @State private var filling = false
  @State private var filled = false
  @State private var shown = 0
  @State private var levelled = false
  private var reduce: Bool { game.reducedMotion }

  var body: some View {
    let before = Level.of(haul.before), after = Level.of(haul.after)
    let renown = filled || (filling && before == after) ? haul.after : haul.before
    let level = Level.of(renown)
    let floor = Level.thresholds[level - 1]
    let ceiling = level < Level.cap ? Level.thresholds[level] : floor
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Text("+\(haul.ore) ore  •  +\(haul.after - haul.before) renown").foregroundStyle(Color.gold)
        Spacer()
        Text("Level \(level)").font(.system(size: 17, weight: .bold, design: .serif))
          .foregroundStyle(levelled ? Color.legend : Color.gold)
          .scaleEffect(levelled && !reduce ? 1.15 : 1)
      }.font(.headline)
      Bar(share: level == Level.cap || (filling && !filled && before < after)
        ? 1 : Double(renown - floor) / Double(ceiling - floor))
        .animation(reduce ? nil : .easeOut(duration: 1.1), value: filling)
      if filled && after < Level.cap {
        Text("\(Level.thresholds[after] - haul.after) renown to level \(after + 1) • " + Level.unlocks(after + 1).joined(separator: " • "))
          .font(.footnote).foregroundStyle(Color.mist)
      }
      if levelled {
        VStack(alignment: .leading, spacing: 4) {
          Text(after - before > 1 ? "Levels \(before + 1)–\(after)!" : "Level \(after)!")
            .font(.system(size: 20, weight: .heavy, design: .serif)).foregroundStyle(Color.legend)
          ForEach(haul.notes.filter { $0.hasPrefix("Level") }, id: \.self) { note in
            Text(note.components(separatedBy: " • ").dropFirst().joined(separator: " • "))
              .font(.footnote).foregroundStyle(Color.paper)
          }
        }
        .padding(10).frame(maxWidth: .infinity, alignment: .leading)
        .background(
          LinearGradient(colors: [Color.legend.opacity(0.28), .clear], startPoint: .leading, endPoint: .trailing),
          in: .rect(cornerRadius: 10)
        )
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.legend.opacity(0.7)))
        .transition(reduce ? .identity : .scale(scale: 0.8).combined(with: .opacity))
      }
      ForEach(haul.notes.filter { !$0.hasPrefix("Level") }, id: \.self) { note in
        Label(note, systemImage: "lock.open.fill").font(.footnote.bold()).foregroundStyle(Color.gold)
      }
      ForEach(Array(haul.drops.enumerated()), id: \.offset) { k, drop in
        if k < shown { LootCard(drop: drop, reduce: reduce).transition(reduce ? .identity : .scale(scale: 0.6).combined(with: .opacity)) }
      }
    }
    .task { await reveal(levels: after > before) }
  }

  private func reveal(levels: Bool) async {
    guard !filled else { return }
    if !reduce { try? await Task.sleep(for: .milliseconds(350)) }
    guard !Task.isCancelled else { return }
    filling = true
    if !reduce { try? await Task.sleep(for: .milliseconds(1100)) }
    guard !Task.isCancelled else { return }
    filled = true
    if levels {
      withAnimation(reduce ? nil : .spring(response: 0.4, dampingFraction: 0.6)) { levelled = true }
      game.feedback("levelup", haptic: true)
      if !reduce { try? await Task.sleep(for: .milliseconds(1000)) }
    }
    for drop in haul.drops {
      guard !Task.isCancelled else { return }
      withAnimation(reduce ? nil : .spring(response: 0.45, dampingFraction: 0.65)) { shown += 1 }
      game.feedback(drop.rarity.cue, haptic: true)
      if reduce { continue }
      try? await Task.sleep(for: .milliseconds(drop.rarity == .legendary ? 2200 : 1100))
    }
  }
}

/// A found item. Legendaries pulse with rays of light.
struct LootCard: View {
  let drop: Drop
  let reduce: Bool
  @State private var glow = false
  var body: some View {
    let colour = drop.rarity.colour
    HStack(spacing: 12) {
      ZStack {
        if drop.rarity == .legendary {
          ForEach(0..<8, id: \.self) { k in
            Capsule().fill(colour.opacity(0.5)).frame(width: 3, height: 54)
              .rotationEffect(.degrees(Double(k) * 22.5 + (glow ? 22 : 0)))
          }
        }
        Circle().fill(RadialGradient(colors: [colour.opacity(0.65), .clear], center: .center, startRadius: 2, endRadius: 30))
          .frame(width: 58, height: 58).scaleEffect(glow ? 1.12 : 0.92)
        Image(systemName: drop.symbol).font(.system(size: 24, weight: .bold)).foregroundStyle(.white)
          .shadow(color: colour, radius: 6)
      }.frame(width: 58, height: 58)
      VStack(alignment: .leading, spacing: 3) {
        Text(drop.rarity.name.uppercased()).font(.caption2.weight(.heavy)).tracking(1.5)
          .foregroundStyle(colour)
        Text(drop.name).font(.system(.headline, design: .serif, weight: .bold)).foregroundStyle(colour)
        Text(drop.detail).font(.footnote).foregroundStyle(Color.mist).fixedSize(horizontal: false, vertical: true)
      }
      Spacer(minLength: 0)
    }
    .padding(10)
    .background(
      LinearGradient(colors: [colour.opacity(0.22), Color.ink], startPoint: .leading, endPoint: .trailing),
      in: .rect(cornerRadius: 12)
    )
    .overlay(RoundedRectangle(cornerRadius: 12).stroke(colour, lineWidth: drop.rarity == .rare ? 1 : 2))
    .shadow(color: colour.opacity(glow ? 0.6 : 0.2), radius: glow ? 12 : 4)
    .onChange(of: reduce, initial: true) { _, reduced in
      guard !reduced else { glow = false; return }
      withAnimation(.easeInOut(duration: drop.rarity == .legendary ? 1.2 : 1.8).repeatForever()) { glow = true }
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel("\(drop.rarity.name) find, \(drop.name). \(drop.detail)")
  }
}
